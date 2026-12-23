import Foundation

/// What one refresh changed.
public struct RefreshSummary: Equatable, Sendable {
    /// New entries.
    public var added = 0
    /// Entries with a new path and the same fingerprint.
    public var moved = 0
    /// Entries whose file has a new fingerprint.
    public var changed = 0
    /// Entries whose file is gone.
    public var removed = 0

    /// Makes a summary.
    public init(added: Int = 0, moved: Int = 0, changed: Int = 0, removed: Int = 0) {
        self.added = added
        self.moved = moved
        self.changed = changed
        self.removed = removed
    }
}

/// One PDF in a category folder, as a refresh finds it.
public struct DiskFile: Equatable, Sendable {
    /// The path below the archive root, such as `Banks/a.pdf`.
    public let path: String
    /// The file.
    public let url: URL
    /// The size in bytes.
    public let size: Int64
    /// The modification date, in seconds since 1970.
    public let modified: Double

    /// Makes a disk file.
    public init(path: String, url: URL, size: Int64, modified: Double) {
        self.path = path
        self.url = url
        self.size = size
        self.modified = modified
    }

    /// Reads the size and the modification date of `url`, or nil when they cannot be read.
    public static func read(path: String, url: URL) -> DiskFile? {
        guard let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey]),
              let size = values.fileSize,
              let modified = values.contentModificationDate?.timeIntervalSince1970 else {
            return nil
        }
        return DiskFile(path: path, url: url, size: Int64(size), modified: modified)
    }
}

/// Brings the entries of one archive up to date with the PDFs on disk. CLERK-005-R02, R04, R05, R22, R23, R24.
public enum IndexRefresh {
    /// The folder names that are never category folders.
    public static let reservedFolderNames = ["Possible Duplicates", "password-protected", "needs-review"]

    /// Refreshes the entries of `profileID` from the PDFs in the category folders of `archiveRoot`.
    /// A folder of `skipping`, such as an ingest folder inside the archive root, is not read.
    /// Returns nil, and changes no entry, when the archive root is not a readable folder.
    public static func refresh(
        _ index: ArchiveIndex,
        profileID: UUID,
        archiveRoot: URL,
        skipping: [URL] = []
    ) throws -> RefreshSummary? {
        guard let onDisk = pdfsOnDisk(archiveRoot: archiveRoot, skipping: skipping) else { return nil }
        
        var known: [String: IndexEntry] = [:]
        for entry in try index.entries(profileID: profileID) {
            known[entry.archivePath] = entry
        }
        
        var summary = RefreshSummary()
        var newFiles: [DiskFile] = []
        
        for (path, url) in onDisk {
            guard let file = DiskFile.read(path: path, url: url) else { continue }
            
            if let entry = known[path] {
                try updateKnown(entry, file, index, &summary)
            } else {
                newFiles.append(file)
            }
        }
        
        var gone = known.filter { onDisk[$0.key] == nil }
        
        for file in newFiles {
            try addOrMove(file, profileID, index, &gone, &summary)
        }
        
        for entry in gone.values {
            try index.remove(profileID: profileID, path: entry.archivePath)
            summary.removed += 1
        }
        
        return summary
    }
    
    private static func updateKnown(_ entry: IndexEntry, _ file: DiskFile, _ index: ArchiveIndex, _ summary: inout RefreshSummary) throws {
        if entry.byteSize == file.size && entry.modifiedAt == file.modified {
            return
        }
        
        guard let fingerprint = PDFFacts.sha256(of: file.url) else { return }
        
        var updated = entry
        updated.byteSize = file.size
        updated.modifiedAt = file.modified
        
        if fingerprint == entry.currentFingerprint {
            try index.upsert(updated)
            return
        } else {
            let facts = PDFFacts.read(file.url)
            updated.currentFingerprint = fingerprint
            updated.pageCount = facts.pageCount
            updated.keywords = facts.keywords
            
            try index.upsert(updated)
            try index.setPageTexts(nil, profileID: entry.profileID, path: entry.archivePath)
            summary.changed += 1
        }
    }
    
    private static func addOrMove(_ file: DiskFile, _ profileID: UUID, _ index: ArchiveIndex, _ gone: inout [String: IndexEntry], _ summary: inout RefreshSummary) throws {
        guard let fingerprint = PDFFacts.sha256(of: file.url) else { return }
        
        if let match = gone.first(where: { $0.value.currentFingerprint == fingerprint }) {
            let oldPath = match.key
            let old = match.value
            
            try index.move(profileID: profileID, from: oldPath, to: file.path)
            
            var updated = old
            updated.archivePath = file.path
            updated.byteSize = file.size
            updated.modifiedAt = file.modified
            
            try index.upsert(updated)
            gone[oldPath] = nil
            summary.moved += 1
            return
        } else {
            let facts = PDFFacts.read(file.url)
            try index.upsert(IndexEntry(
                profileID: profileID,
                archivePath: file.path,
                byteSize: file.size,
                modifiedAt: file.modified,
                currentFingerprint: fingerprint,
                originalFingerprint: facts.appData?.originalFingerprint,
                originalByteSize: facts.appData?.originalByteSize,
                pageCount: facts.pageCount,
                keywords: facts.keywords,
                tagsWritten: facts.appData != nil,
                filingData: facts.appData?.filingData
            ))
            summary.added += 1
        }
    }

    /// The PDFs in the category folders of `archiveRoot`: the path below the root, such as `Banks/a.pdf`, and its URL.
    /// Returns nil when the archive root is not a readable folder.
    public static func pdfsOnDisk(archiveRoot: URL, skipping: [URL] = []) -> [String: URL]? {
        // Helper function to normalize URLs
        func normalized(_ url: URL) -> String {
            url.standardizedFileURL.resolvingSymlinksInPath().path
        }
        
        // Helper function to check if a URL is skipped
        func isSkipped(_ url: URL, _ skipped: [String]) -> Bool {
            let path = normalized(url)
            for value in skipped {
                if path == value || path.hasPrefix(value + "/") {
                    return true
                }
            }
            return false
        }
        
        // Helper function to find PDFs in a folder
        func pdfs(in folder: URL, skipped: [String]) -> [String: URL] {
            var result = [String: URL]()
            
            guard let enumerator = FileManager.default.enumerator(atPath: folder.path) else {
                return result
            }
            
            while let relative = enumerator.nextObject() as? String {
                let url = folder.appendingPathComponent(relative)
                
                // Check if it's a folder
                var isFolder: ObjCBool = false
                FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder)
                let isFolderValue = isFolder.boolValue
                
                // Skip hidden files/directories
                let components = relative.split(separator: "/")
                if components.contains(where: { $0.hasPrefix(".") }) {
                    if isFolderValue {
                        enumerator.skipDescendants()
                    }
                    continue
                }
                
                // Check if skipped
                if isSkipped(url, skipped) {
                    if isFolderValue {
                        enumerator.skipDescendants()
                    }
                    continue
                }
                
                // Process PDF files
                if !isFolderValue && (relative as NSString).pathExtension.lowercased() == "pdf" {
                    let key = folder.lastPathComponent + "/" + relative
                    result[key] = url
                }
            }
            
            return result
        }
        
        let skipped = skipping.map(normalized)
        
        guard let items = try? FileManager.default.contentsOfDirectory(at: archiveRoot, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else { return nil }
        
        var allPDFs = [String: URL]()
        
        for item in items {
            // Check if it's a directory
            guard let isDirectory = (try? item.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory,
                  isDirectory,
                  !reservedFolderNames.contains(item.lastPathComponent),
                  !isSkipped(item, skipped) else {
                continue
            }
            
            let folderPDFs = pdfs(in: item, skipped: skipped)
            allPDFs.merge(folderPDFs) { (_, new) in new }
        }
        
        return allPDFs
    }
}
