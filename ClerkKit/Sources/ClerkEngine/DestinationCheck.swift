import Foundation

/// Why a planned destination is refused.
public enum DestinationProblem: Equatable, Sendable {
    /// A file or a link already has the destination path. CLERK-004-R18.
    case exists
    /// The resolved destination is in a folder of another profile. CLERK-004-R33.
    case otherProfile
    /// The resolved destination is not in an allowed folder. CLERK-004-R17.
    case outsideAllowedFolders
}

/// Checks a planned destination before a move. CLERK-004-R17, R18, R33.
public enum DestinationCheck {

    /// The reserved folders of the top ingest folder.
    public static let reservedFolderNames = ["Possible Duplicates", "password-protected", "needs-review"]

    private static func resolved(_ url: URL) -> URL {
        let standardized = url.standardizedFileURL
        var current = standardized
        
        // Walk up the parents until we find an existing path
        while !FileManager.default.fileExists(atPath: current.path) && current.path != "/" {
            current = current.deletingLastPathComponent()
        }
        
        // Resolve symlinks for the existing path
        let resolvedPath = current.resolvingSymlinksInPath()
        
        // Append the remaining components
        let currentComponents = current.pathComponents
        let standardizedComponents = standardized.pathComponents
        let remainingComponents = Array(standardizedComponents.dropFirst(currentComponents.count))
        if !remainingComponents.isEmpty {
            var result = resolvedPath
            for component in remainingComponents {
                result = result.appendingPathComponent(component)
            }
            return result
        }
        
        return resolvedPath
    }
    
    private static func components(_ url: URL) -> [String] {
        return url.pathComponents.map { $0.lowercased() }
    }

    /// Returns why `destination` is refused, or nil when the engine may move a PDF there.
    /// - Parameters:
    ///   - destination: the planned path of the PDF.
    ///   - archiveRoot: the archive root of the profile.
    ///   - ingestFolder: the top ingest folder of the profile.
    ///   - categoryNames: the names of the categories of the profile.
    ///   - otherProfileFolders: the ingest folders and archive roots of the other profiles.
    public static func check(
        _ destination: URL,
        archiveRoot: URL,
        ingestFolder: URL,
        categoryNames: [String],
        otherProfileFolders: [URL]
    ) -> DestinationProblem? {
        let name = destination.lastPathComponent
        
        // Check if filename starts with "." or doesn't have .pdf extension
        if name.hasPrefix(".") || destination.pathExtension.lowercased() != "pdf" {
            return .outsideAllowedFolders
        }
        
        // Check if the file already exists
        var info = stat()
        if lstat(destination.path, &info) == 0 {
            return .exists
        }
        
        // Resolve the folder path
        let folder = resolved(destination.deletingLastPathComponent())
        
        // Check if folder is in another profile
        for other in otherProfileFolders {
            let resolvedOther = resolved(other)
            if folder == resolvedOther || folder.pathComponents.starts(with: resolvedOther.pathComponents) {
                return .otherProfile
            }
        }
        
        // Get parent and folder name
        let parent = folder.deletingLastPathComponent()
        let folderName = folder.lastPathComponent.lowercased()
        
        // Check if it's a valid category folder
        let resolvedArchiveRoot = resolved(archiveRoot)
        if parent == resolvedArchiveRoot && categoryNames.map { $0.lowercased() }.contains(folderName) {
            return nil
        }
        
        // Check if it's a valid reserved folder
        let resolvedIngestFolder = resolved(ingestFolder)
        if parent == resolvedIngestFolder && reservedFolderNames.map { $0.lowercased() }.contains(folderName) {
            return nil
        }
        
        // If we reach here, the destination is not allowed
        return .outsideAllowedFolders
    }
}
