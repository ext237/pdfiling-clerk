import ClerkClassify
import ClerkModel
import ClerkText
import Foundation

/// The settings and folders of the profile that processes a PDF.
public struct PipelineProfile: Sendable {
    /// The top ingest folder.
    public let ingestFolder: URL
    /// The archive root.
    public let archiveRoot: URL
    /// The categories of the profile.
    public let categories: [FilingCategory]
    /// The ingest folders and archive roots of the other profiles.
    public let otherProfileFolders: [URL]
    /// The OCR page limit.
    public let ocrPageLimit: Int
    /// The number of first pages in the text sample.
    public let firstPages: Int

    /// Makes a pipeline profile.
    public init(
        ingestFolder: URL,
        archiveRoot: URL,
        categories: [FilingCategory],
        otherProfileFolders: [URL],
        ocrPageLimit: Int,
        firstPages: Int
    ) {
        self.ingestFolder = ingestFolder
        self.archiveRoot = archiveRoot
        self.categories = categories
        self.otherProfileFolders = otherProfileFolders
        self.ocrPageLimit = ocrPageLimit
        self.firstPages = firstPages
    }
}

/// What happened to one PDF.
public struct PipelineResult: Equatable, Sendable {
    /// Where the PDF is now.
    public let destination: URL
    /// The place, the outcome and the reason.
    public let decision: FilingDecision
    /// The name of a new category that the profile must add, checked (CLERK-007-R11), or nil.
    public let newCategory: String?

    /// Makes a result.
    public init(destination: URL, decision: FilingDecision, newCategory: String?) {
        self.destination = destination
        self.decision = decision
        self.newCategory = newCategory
    }
}

/// Processes one PDF: text, classification, routing, name, destination check, and the staged move.
/// CLERK-004-R12, R13, R14, R17.
public struct FilingPipeline {
    /// Reads the text of the PDF.
    public let preparation: TextPreparation
    /// Classifies the text sample.
    public let classifier: Classifier
    /// The log of the top ingest folder.
    public let log: FilingLog
    /// The time zone of dates.
    public let timeZone: TimeZone

    /// Makes a pipeline.
    public init(preparation: TextPreparation, classifier: Classifier, log: FilingLog, timeZone: TimeZone = .current) {
        self.preparation = preparation
        self.classifier = classifier
        self.log = log
        self.timeZone = timeZone
    }

    /// Processes the PDF at `pdf` for `profile`, and returns where it went.
    /// Throws `StagedMoveError` when the PDF stays in place, and a model error (such as `OllamaError`) as it is.
    public func process(_ pdf: URL, profile: PipelineProfile) async throws -> PipelineResult {
        // Step 1: Get fingerprint
        guard let fingerprint = FileSteps.sha256(of: pdf) else {
            throw StagedMoveError.fileStep(reason: "The PDF cannot be read.")
        }
        
        // Step 2: Prepare text
        let prepared = await preparation.prepare(fileAt: pdf, ocrPageLimit: profile.ocrPageLimit, firstPages: profile.firstPages)
        
        // Step 3: Classify if text is ready
        let classification: ClassificationOutcome?
        switch prepared {
        case .textReady(_, let sample):
            let text = sample.compactMap(\.text).joined(separator: "\n\n")
            classification = try await classifier.classify(
                sampleText: text,
                categories: profile.categories,
                entityNames: [],
                documentTypes: [],
                filingDate: Date(),
                timeZone: timeZone
            )
        default:
            classification = nil
        }
        
        // Step 4: Decide where to file
        let decision = FilingRoute.decide(preparation: prepared, classification: classification)
        
        // Step 5: Determine folder and name based on decision
        let (folder, name) = try determineFolderAndName(
            for: decision,
            classification: classification,
            profile: profile,
            pdf: pdf
        )
        
        // Step 6: Get new category if needed
        let newCategory = classification.flatMap { outcome in
            if case .classified(_, newCategory: true) = outcome {
                return decision.place.categoryName
            }
            return nil
        }
        
        // Step 7: Check destination - note that .exists is fine (the move takes the next suffix)
        let destinationCheckResult = DestinationCheck.check(
            folder.appendingPathComponent(name),
            archiveRoot: profile.archiveRoot,
            ingestFolder: profile.ingestFolder,
            categoryNames: profile.categories.map(\.name) + [newCategory].compactMap { $0 },
            otherProfileFolders: profile.otherProfileFolders
        )
        
        // If the destination check fails (not .exists), throw an error
        if let problem = destinationCheckResult, problem != .exists {
            throw StagedMoveError.fileStep(reason: "The destination is not allowed.")
        }
        
        // Step 8: Move the file
        let providerAndModel = classification.flatMap { outcome in
            switch outcome {
            case .classified(let result, _):
                return result.providerAndModel
            case .invalidResult:
                return nil
            }
        }
        
        let movePlan = MovePlan(
            operationID: UUID(),
            source: pdf,
            sourceFingerprint: fingerprint,
            folder: folder,
            outcome: decision.outcome,
            reason: decision.reason,
            providerAndModel: providerAndModel
        )
        
        let destination = try StagedMove(log: log).move(movePlan, name: { suffix in
            return determineName(for: decision, classification: classification, pdf: pdf, suffix: suffix)
        })
        
        // Step 9: Return result
        return PipelineResult(destination: destination, decision: decision, newCategory: newCategory)
    }
    
    /// Helper to determine folder and name based on the filing decision
    private func determineFolderAndName(
        for decision: FilingDecision,
        classification: ClassificationOutcome?,
        profile: PipelineProfile,
        pdf: URL
    ) throws -> (folder: URL, name: String) {
        switch decision.place {
        case .category(let categoryName):
            // Find existing category folder or create new one
            let categoryFolder = try findOrCreateCategoryFolder(
                categoryName: categoryName,
                archiveRoot: profile.archiveRoot
            )
            
            // Get the name for the file - we'll let the move operation handle suffixing
            let fileName = determineName(for: decision, classification: classification, pdf: pdf, suffix: 1)
            
            return (folder: categoryFolder, name: fileName)
            
        case .reserved(let folderName):
            // Reserved folders are in the ingest folder
            let reservedFolder = profile.ingestFolder.appendingPathComponent(folderName)
            // For reserved folders, we'll let the move operation handle suffixing properly
            let fileName = determineName(for: decision, classification: classification, pdf: pdf, suffix: 1)
            
            return (folder: reservedFolder, name: fileName)
        }
    }
    
    /// Helper to find an existing category folder or create a new one
    private func findOrCreateCategoryFolder(categoryName: String, archiveRoot: URL) throws -> URL {
        // List all directories in archive root
        let contents = try FileManager.default.contentsOfDirectory(atPath: archiveRoot.path)
        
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
    private func determineName(for decision: FilingDecision, classification: ClassificationOutcome?, pdf: URL, suffix: Int) -> String {
        switch decision.place {
        case .category(let categoryName):
            // For category files, we need to construct the filename from classification data
            if let classified = classification,
               case .classified(let result, _) = classified {
                return FilingName.make(
                    date: result.documentDate ?? "",
                    entity: result.entity ?? "",
                    documentType: result.documentType ?? "",
                    suffix: suffix
                ) ?? "\(categoryName) (\(suffix)).pdf"
            }
            // If we can't construct a proper name, fall back to default behavior
            return "\(categoryName) (\(suffix)).pdf"
            
        case .reserved(let folderName):
            // For reserved folders, keep the original filename with suffix handling
            if suffix == 1 {
                return pdf.lastPathComponent
            } else {
                let stem = pdf.deletingPathExtension().lastPathComponent
                return "\(stem) (\(suffix)).pdf"
            }
        }
    }
}

/// Extension to get category name from FilingPlace
private extension FilingPlace {
    var categoryName: String? {
        switch self {
        case .category(let name):
            return name
        case .reserved:
            return nil
        }
    }
}
