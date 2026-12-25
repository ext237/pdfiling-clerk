import ClerkModel
import Foundation

/// What happens to the source once its filed copy is published and checked. CLERK-004 staged move, CLERK-014-R11.
enum OriginalFile {
    /// The folder of the top ingest folder that keeps originals. CLERK-014-R12.
    static let folderName = "Original Copies"

    /// Removes `source`. With no replacement, the filed copy has the same content, so the source is deleted as before.
    /// A changed PDF's source goes to the Trash, to Original Copies, or is deleted, as `replacement` says.
    /// Returns a note for the log when the Trash was not available.
    @discardableResult
    static func remove(_ source: URL, as replacement: MoveReplacement?) throws -> String? {
        guard let replacement else {
            try FileManager.default.removeItem(at: source)
            return nil
        }
        switch replacement.original {
        case .delete:
            try FileManager.default.removeItem(at: source)
            return nil
        case .keepCopy:
            try keep(source, in: replacement.originalCopies)
            return nil
        case .trash:
            do {
                try FileManager.default.trashItem(at: source, resultingItemURL: nil)
                return nil
            } catch {
                // A volume with no Trash: keep the original instead of deleting it.
                try keep(source, in: replacement.originalCopies)
                return "The volume has no Trash, so the original is in Original Copies."
            }
        }
    }

    /// Moves `source` into `folder` with its name, or with ` (2)` and on when the name is taken.
    private static func keep(_ source: URL, in folder: URL) throws {
        let manager = FileManager.default
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = source.lastPathComponent
        for suffix in 1...FilingName.maxSuffix {
            let target = folder.appendingPathComponent(FilingPipeline.numbered(name, suffix: suffix))
            if !manager.fileExists(atPath: target.path) {
                try manager.moveItem(at: source, to: target)
                return
            }
        }
        throw CocoaError(.fileWriteFileExists)
    }
}
