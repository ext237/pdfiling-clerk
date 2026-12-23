import ClerkClassify
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation

/// The folder and the filename of a PDF. CLERK-004-R14, R15, R38, R39.
extension FilingPipeline {
    /// Helper to determine folder and name based on the filing decision
    func determineFolderAndName(
        for decision: FilingDecision,
        classification: ClassificationOutcome?,
        profile: PipelineProfile,
        pdf: URL
    ) throws -> (folder: URL, name: String) {
        switch decision.place {
        case .category(let categoryName):
            // Find existing category folder or create new one
            let categoryFolder = findOrCreateCategoryFolder(
                categoryName: categoryName,
                archiveRoot: profile.archiveRoot
            )

            // Get the name for the file - we'll let the move operation handle suffixing
            guard let fileName = determineName(for: decision, classification: classification, pdf: pdf, rename: profile.renameFiles, suffix: 1) else {
                throw StagedMoveError.fileStep(reason: "The filename cannot be made.")
            }

            return (folder: categoryFolder, name: fileName)

        case .reserved(let folderName):
            // Reserved folders are in the ingest folder
            let reservedFolder = profile.ingestFolder.appendingPathComponent(folderName)
            // For reserved folders, we'll let the move operation handle suffixing properly
            guard let fileName = determineName(for: decision, classification: classification, pdf: pdf, rename: profile.renameFiles, suffix: 1) else {
                throw StagedMoveError.fileStep(reason: "The filename cannot be made.")
            }

            return (folder: reservedFolder, name: fileName)
        }
    }

    /// Helper to find an existing category folder or create a new one
    func findOrCreateCategoryFolder(categoryName: String, archiveRoot: URL) -> URL {
        // List all directories in archive root
        let contents = (try? FileManager.default.contentsOfDirectory(atPath: archiveRoot.path)) ?? []

        // Find matching directory (case insensitive)
        let matchingDirectory = contents.first { directoryName in
            directoryName.caseInsensitiveCompare(categoryName) == .orderedSame
        }

        if let matchingDirectory {
            return archiveRoot.appendingPathComponent(matchingDirectory)
        } else {
            // Create new directory with the category name
            return archiveRoot.appendingPathComponent(categoryName)
        }
    }

    /// Helper to determine the file name based on decision and suffix
    func determineName(
        for decision: FilingDecision, classification: ClassificationOutcome?, pdf: URL, rename: Bool, suffix: Int
    ) -> String? {
        switch decision.place {
        case .category:
            // CLERK-004-R38: with Rename files off, the PDF keeps its name.
            guard rename else {
                return Self.numbered(pdf.lastPathComponent, suffix: suffix)
            }
            // For category files, we need to construct the filename from classification data
            if let classified = classification,
               case .classified(let result, _) = classified {
                return FilingName.make(
                    date: result.documentDate ?? "",
                    entity: result.entity ?? "",
                    documentType: result.documentType ?? "",
                    suffix: suffix
                )
            }
            return nil

        case .reserved:
            // For reserved folders, keep the original filename with suffix handling
            return Self.numbered(pdf.lastPathComponent, suffix: suffix)
        }
    }

    /// `name` for the first try, then `name (2).pdf`, `name (3).pdf`, and on.
    static func numbered(_ name: String, suffix: Int) -> String {
        guard suffix > 1 else {
            return name
        }
        return "\((name as NSString).deletingPathExtension) (\(suffix)).pdf"
    }
}

/// Extension to get category name from FilingPlace
extension FilingPlace {
    var categoryName: String? {
        switch self {
        case .category(let name):
            return name
        case .reserved:
            return nil
        }
    }
}
