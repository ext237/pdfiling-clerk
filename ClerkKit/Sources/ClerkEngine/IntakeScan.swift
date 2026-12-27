import Foundation
import ClerkModel

/// The folders of one enabled profile, for a scan.
public struct ScanProfile: Equatable, Sendable {
    /// The profile.
    public let profileID: UUID
    /// The top ingest folder.
    public let ingestFolder: URL
    /// The archive root. It can be the same folder as `ingestFolder`.
    public let archiveRoot: URL
    /// The file extensions that the scan queues, in lowercase: `pdf`, and the CLERK-015 kinds that are on.
    public let extensions: Set<String>

    /// Makes a scan profile.
    public init(profileID: UUID, ingestFolder: URL, archiveRoot: URL, extensions: Set<String> = ["pdf"]) {
        self.profileID = profileID
        self.ingestFolder = ingestFolder
        self.archiveRoot = archiveRoot
        self.extensions = extensions
    }
}

/// One PDF that waits in the queue.
public struct QueuedPDF: Equatable, Sendable {
    /// The profile that processes the PDF.
    public let profileID: UUID
    /// The PDF.
    public let url: URL
    /// The modification time of the PDF.
    public let modified: Date

    /// Makes a queued PDF.
    public init(profileID: UUID, url: URL, modified: Date) {
        self.profileID = profileID
        self.url = url
        self.modified = modified
    }
}

/// Finds the PDFs to process. CLERK-004-R01, R02, R05, R06, R08, R10, R11, R37.
public enum IntakeScan {

    /// The reserved folders of an ingest folder. A scan never enters them.
    public static let reservedFolderNames = CategoryName.reservedNames

    /// A PDF whose modification time is newer than this many seconds is still being copied.
    public static let settleSeconds: TimeInterval = 3

    /// The lowercased components of the resolved path. Two folders are the same when their keys are equal.
    private static func key(_ url: URL) -> [String] {
        url.resolvingSymlinksInPath().pathComponents.map { $0.lowercased() }
    }

    /// True when `url` is a document that macOS keeps as a folder, such as `.rtfd`, and its kind is on. CLERK-015-R11.
    private static func isPackageDocument(_ url: URL, profile: ScanProfile) -> Bool {
        let extensionLowercased = url.pathExtension.lowercased()
        return ConvertibleKind.packageExtensions.contains(extensionLowercased) && profile.extensions.contains(extensionLowercased)
    }

    /// Returns the PDFs of one profile, in no order. A scan does not enter a folder in `skipFolders`.
    public static func files(of profile: ScanProfile, skipFolders: [URL]) -> [QueuedPDF] {

        // Helper function to process a file entry
        func entry(_ url: URL, profile: ScanProfile) -> QueuedPDF? {
            do {
                let values = try url.resourceValues(
                    forKeys: [.isRegularFileKey, .isDirectoryKey, .isSymbolicLinkKey, .isAliasFileKey, .contentModificationDateKey])
                // A regular file, or a document that macOS keeps as a folder (CLERK-015-R11).
                let isFile = values.isRegularFile == true || (values.isDirectory == true && isPackageDocument(url, profile: profile))

                guard isFile,
                      values.isSymbolicLink != true,
                      values.isAliasFile != true,
                      profile.extensions.contains(url.pathExtension.lowercased()) else {
                    return nil
                }

                return QueuedPDF(profileID: profile.profileID, url: url, modified: values.contentModificationDate ?? .distantPast)
            } catch {
                return nil
            }
        }

        // If ingestFolder and archiveRoot are the same folder
        if key(profile.ingestFolder) == key(profile.archiveRoot) {
            do {
                let contents = try FileManager.default.contentsOfDirectory(at: profile.ingestFolder, includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .isAliasFileKey, .contentModificationDateKey], options: [.skipsHiddenFiles])
                return contents.compactMap { entry($0, profile: profile) }
            } catch {
                return []
            }
        } else {
            // Otherwise use enumerator
            let enumerator = FileManager.default.enumerator(at: profile.ingestFolder, includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .isAliasFileKey, .contentModificationDateKey], options: [.skipsHiddenFiles, .skipsPackageDescendants])

            var result: [QueuedPDF] = []

            while let url = enumerator?.nextObject() as? URL {
                do {
                    let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .isAliasFileKey])

                    // Skip symbolic links
                    if values.isSymbolicLink == true {
                        continue
                    }

                    // Handle directories
                    if values.isDirectory == true {
                        if isPackageDocument(url, profile: profile) {
                            enumerator?.skipDescendants()
                            if let queuedPDF = entry(url, profile: profile) {
                                result.append(queuedPDF)
                            }
                            continue
                        }

                        let urlName = url.lastPathComponent.lowercased()
                        let reservedNames = reservedFolderNames.map { $0.lowercased() }

                        // Check if directory is reserved or should be skipped
                        if reservedNames.contains(urlName) || skipFolders.contains(where: { key($0) == key(url) }) {
                            enumerator?.skipDescendants()
                        }
                        continue
                    }

                    // Process regular files
                    if let queuedPDF = entry(url, profile: profile) {
                        result.append(queuedPDF)
                    }
                } catch {
                    // Skip files that can't be read
                    continue
                }
            }

            return result
        }
    }

    /// Returns the queue of all `profiles`: one entry for each PDF, oldest first.
    /// `skipPaths` holds the paths with a hold or an open issue.
    public static func scan(_ profiles: [ScanProfile], skipPaths: Set<String>, now: Date) -> [QueuedPDF] {
        let entries = deepestEntries(profiles)
        return ready(entries, skipPaths: skipPaths, now: now)
    }

    /// Collects the PDFs of each profile, and keeps one entry for each PDF: the one of the deepest ingest folder.
    private static func deepestEntries(_ profiles: [ScanProfile]) -> [QueuedPDF] {
        struct EntryWithDepth {
            let entry: QueuedPDF
            let depth: Int
        }

        var best: [[String]: EntryWithDepth] = [:]
        for profile in profiles {
            let ingestKey = key(profile.ingestFolder)
            let skipFolders = profiles.map(\.archiveRoot).filter { key($0) != ingestKey }
            let depth = profile.ingestFolder.pathComponents.count
            for entry in files(of: profile, skipFolders: skipFolders) {
                let pdfKey = key(entry.url)
                if let found = best[pdfKey], found.depth >= depth {
                    continue
                }
                best[pdfKey] = EntryWithDepth(entry: entry, depth: depth)
            }
        }
        return best.values.map(\.entry)
    }

    /// Drops the PDFs that are still being copied or that are in `skipPaths`, and sorts the rest, oldest first.
    private static func ready(_ entries: [QueuedPDF], skipPaths: Set<String>, now: Date) -> [QueuedPDF] {
        let skipped = Set(skipPaths.map { key(URL(fileURLWithPath: $0)) })
        return entries
            .filter { now.timeIntervalSince($0.modified) >= settleSeconds }
            .filter { !skipped.contains(key($0.url)) }
            .sorted { left, right in
                left.modified == right.modified ? left.url.path < right.url.path : left.modified < right.modified
            }
    }
}
