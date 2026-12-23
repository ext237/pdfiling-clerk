import Foundation

/// Finds a PDF that is already in the archive of the same profile. CLERK-005-R17, R18, R19, R20, R21.
public enum DuplicateCheck {
    /// Returns the oldest entry of `profileID` that the PDF with `fingerprint` and `byteSize` duplicates, or nil.
    /// An entry matches when `fingerprint` is its current or its original fingerprint, and its file below
    /// `archiveRoot` still has its current fingerprint. An entry whose file is gone is removed, and an entry
    /// whose file changed is updated; then the check goes on with the next entry.
    public static func match(
        fingerprint: String,
        byteSize: Int64,
        profileID: UUID,
        archiveRoot: URL,
        in index: ArchiveIndex
    ) throws -> IndexEntry? {
        let entries = try index.entries(profileID: profileID, byteSize: byteSize)
        
        for entry in entries {
            // Skip unless fingerprint matches current or original
            guard entry.currentFingerprint == fingerprint || entry.originalFingerprint == fingerprint else {
                continue
            }
            
            let url = archiveRoot.appendingPathComponent(entry.archivePath)
            let onDisk = PDFFacts.sha256(of: url)
            
            if onDisk == entry.currentFingerprint {
                // File matches exactly, return this entry
                return entry
            } else if onDisk == nil {
                // File is gone, remove the entry
                try index.remove(profileID: profileID, path: entry.archivePath)
                continue
            } else {
                // File changed, update the entry
                let fileAttributes = try FileManager.default.attributesOfItem(atPath: url.path)
                let fileSize = fileAttributes[.size] as? Int64 ?? 0
                let modificationDate = fileAttributes[.modificationDate] as? Date ?? Date()
                
                // Since we're in this branch, onDisk is not nil - use guard to safely unwrap
                guard let currentFingerprint = onDisk else {
                    continue // This shouldn't happen but just in case
                }
                
                let updatedEntry = IndexEntry(
                    profileID: entry.profileID,
                    archivePath: entry.archivePath,
                    byteSize: fileSize,
                    modifiedAt: modificationDate.timeIntervalSince1970,
                    currentFingerprint: currentFingerprint,
                    originalFingerprint: entry.originalFingerprint,
                    originalByteSize: entry.originalByteSize,
                    pageCount: entry.pageCount,
                    keywords: entry.keywords,
                    tagsWritten: entry.tagsWritten,
                    filingData: entry.filingData,
                    textRead: entry.textRead
                )
                
                try index.upsert(updatedEntry)
                try index.setPageTexts(nil, profileID: profileID, path: entry.archivePath)
                continue
            }
        }
        
        return nil
    }
}
