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
        throw StagedMoveError.fileStep(reason: "not built")
    }
}
