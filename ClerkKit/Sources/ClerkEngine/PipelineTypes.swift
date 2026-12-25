import ClerkModel
import Foundation

/// The settings and folders of the profile that processes a PDF.
public struct PipelineProfile: Sendable {
    /// The top ingest folder.
    public let ingestFolder: URL
    /// The archive root.
    public let archiveRoot: URL
    /// The categories of the profile.
    public var categories: [FilingCategory]
    /// The ingest folders and archive roots of the other profiles.
    public let otherProfileFolders: [URL]
    /// The OCR page limit.
    public let ocrPageLimit: Int
    /// The number of first pages in the text sample.
    public let firstPages: Int
    /// False when filed PDFs keep their filenames. CLERK-004-R38.
    public let renameFiles: Bool
    /// The classification mode: the model, or the learned rules only. CLERK-008-R14.
    public var mode: ClassificationMode
    /// The profile whose rules this profile uses: itself, or the profile it is linked to. Nil: the pipeline's profile.
    public var ruleOwnerID: UUID?
    /// The compression settings. CLERK-014-R01. Off unless the run setup gives the profile's settings.
    public var compression: CompressionSettings = .off
    /// The Convert to PDF settings. CLERK-015-R08.
    public var conversion: ConversionSettings = .off

    /// Makes a pipeline profile.
    public init(
        ingestFolder: URL,
        archiveRoot: URL,
        categories: [FilingCategory],
        otherProfileFolders: [URL],
        ocrPageLimit: Int,
        firstPages: Int,
        renameFiles: Bool = true,
        mode: ClassificationMode = .offline,
        ruleOwnerID: UUID? = nil
    ) {
        self.mode = mode
        self.ruleOwnerID = ruleOwnerID
        self.ingestFolder = ingestFolder
        self.archiveRoot = archiveRoot
        self.categories = categories
        self.otherProfileFolders = otherProfileFolders
        self.ocrPageLimit = ocrPageLimit
        self.firstPages = firstPages
        self.renameFiles = renameFiles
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
    /// What sorted the PDF, for the Filing Log: the model name, `Rule: ` and the rule's issuer and type,
    /// or empty when nothing did, such as for a PDF with no text.
    public let filedBy: String

    /// Makes a result.
    public init(destination: URL, decision: FilingDecision, newCategory: String?, filedBy: String = "") {
        self.destination = destination
        self.decision = decision
        self.newCategory = newCategory
        self.filedBy = filedBy
    }
}
