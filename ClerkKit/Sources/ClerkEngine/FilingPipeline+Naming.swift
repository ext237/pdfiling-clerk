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
            let categoryFolder = findOrCreateCategoryFolder(
                categoryName: categoryName,
                archiveRoot: profile.archiveRoot
            )

            guard let fileName = determineName(for: decision, classification: classification, pdf: pdf, rename: profile.renameFiles, suffix: 1) else {
                throw StagedMoveError.fileStep(reason: "The filename cannot be made.")
            }

            return (folder: categoryFolder, name: fileName)

        case .reserved(let folderName):
            let reservedFolder = Self.reservedFolder(folderName, in: profile.ingestFolder)
            guard let fileName = determineName(for: decision, classification: classification, pdf: pdf, rename: profile.renameFiles, suffix: 1) else {
                throw StagedMoveError.fileStep(reason: "The filename cannot be made.")
            }

            return (folder: reservedFolder, name: fileName)
        }
    }

    /// The reserved folder `name` of `ingest`. An old folder with the old name of the same folder,
    /// such as `needs-review`, gets the new name when no folder has the new name yet.
    static func reservedFolder(_ name: String, in ingest: URL) -> URL {
        let folder = ingest.appendingPathComponent(name)
        let manager = FileManager.default
        if let oldName = FilingRoute.oldFolderNames[name], !manager.fileExists(atPath: folder.path) {
            let oldFolder = ingest.appendingPathComponent(oldName)
            if manager.fileExists(atPath: oldFolder.path) {
                try? manager.moveItem(at: oldFolder, to: folder)
            }
        }
        return folder
    }

    /// Helper to find an existing category folder or create a new one
    func findOrCreateCategoryFolder(categoryName: String, archiveRoot: URL) -> URL {
        let contents = (try? FileManager.default.contentsOfDirectory(atPath: archiveRoot.path)) ?? []

        let matchingDirectory = contents.first { directoryName in
            directoryName.caseInsensitiveCompare(categoryName) == .orderedSame
        }

        if let matchingDirectory {
            return archiveRoot.appendingPathComponent(matchingDirectory)
        } else {
            return archiveRoot.appendingPathComponent(categoryName)
        }
    }

    /// Helper to determine the file name based on decision and suffix
    func determineName(
        for decision: FilingDecision, classification: ClassificationOutcome?, pdf: URL, rename: Bool, suffix: Int
    ) -> String? {
        switch decision.place {
        case .category:
            guard rename else {
                return Self.numbered(pdf.lastPathComponent, suffix: suffix)
            }
            if let classified = classification,
               case .classified(let result, _) = classified {
                return FilingName.make(
                    date: result.datePrecision == .none ? nil : result.documentDate,
                    entity: result.entity,
                    documentType: result.documentType,
                    fallback: pdf.deletingPathExtension().lastPathComponent,
                    suffix: suffix
                )
            }
            return nil

        case .reserved:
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
