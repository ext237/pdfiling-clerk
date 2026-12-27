import ClerkClassify
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation

/// Processes one PDF: text, classification, routing, name, destination check, and the staged move.
/// CLERK-004-R12, R13, R14, R17.
public struct FilingPipeline: Sendable {
    /// Reads the text of the PDF.
    public let preparation: TextPreparation
    /// Classifies the text sample.
    public let classifier: Classifier
    /// The log of the top ingest folder.
    public let log: FilingLog
    /// The time zone of dates.
    public let timeZone: TimeZone
    /// The archive index, or nil to file with no index and no duplicate check.
    public let index: ArchiveIndex?
    /// The profile of the index entries.
    public let profileID: UUID?
    /// The learned rules, or nil to file with no rules. CLERK-008.
    public let rules: RuleStore?
    /// The bundled qpdf for the lossless step, or nil, as in tests. CLERK-014-R06.
    public var qpdf: BundledQPDF?
    /// The longest time, in seconds, that the CLERK-014 steps of one PDF may take. CLERK-014-R14.
    public var shrinkTimeLimit: TimeInterval = 120

    /// Makes a pipeline.
    public init(
        preparation: TextPreparation,
        classifier: Classifier,
        log: FilingLog,
        timeZone: TimeZone = .current,
        index: ArchiveIndex? = nil,
        profileID: UUID? = nil,
        rules: RuleStore? = nil
    ) {
        self.rules = rules
        self.preparation = preparation
        self.classifier = classifier
        self.log = log
        self.timeZone = timeZone
        self.index = index
        self.profileID = profileID
    }

    /// Processes the PDF at `pdf` for `profile`, and returns where it went.
    /// Throws `StagedMoveError` when the PDF stays in place, and a model error (such as `OllamaError`) as it is.
    public func process(_ pdf: URL, profile: PipelineProfile) async throws -> PipelineResult {
        if let kind = ConvertibleKind.kind(ofExtension: pdf.pathExtension), profile.conversion.isOn(kind) {
            return try await processConverted(pdf, kind: kind, profile: profile)
        }
        guard let fingerprint = FileSteps.sha256(of: pdf) else {
            throw StagedMoveError.fileStep(reason: "The PDF cannot be read.")
        }

        let prepared = await preparation.prepare(fileAt: pdf, ocrPageLimit: profile.ocrPageLimit, firstPages: profile.firstPages)
        let classified = try await classifyAndRoute(pdf, prepared: prepared, profile: profile)
        let classification = classified.classification
        let decision = classified.decision
        let newCategory = Self.newCategory(of: classification, decision: decision)
        let folder = try checkedFolder(
            for: decision, classification: classification, profile: profile, pdf: pdf, newCategory: newCategory)

        var plan = movePlan(pdf, fingerprint: fingerprint, folder: folder, decision: decision, classification: classification)
        let shrunk = await shrink(pdf, plan: &plan, profile: profile)
        defer { if let shrunk { try? FileManager.default.removeItem(at: shrunk.file.deletingLastPathComponent()) } }
        let destination = try StagedMove(log: log).move(plan, name: { suffix in
            determineName(for: decision, classification: classification, pdf: pdf, rename: profile.renameFiles, suffix: suffix)
        })

        // CLERK-005-R06: a filed PDF is in the index at once.
        if case .category(let category) = decision.place {
            addToIndex(destination, fingerprint: fingerprint, source: pdf, category: category,
                       prepared: prepared, classification: classification, profile: profile)
        }
        learn(from: classified, prepared: prepared, profile: profile)
        let logged = FilingDecision(place: decision.place, outcome: decision.outcome, reason: plan.reason)
        return PipelineResult(
            destination: destination, decision: logged, newCategory: newCategory, filedBy: classified.filedBy)
    }

    /// Classifies the text sample, or returns nil when the text is not ready.
    func classify(_ prepared: TextPreparationResult, profile: PipelineProfile) async throws -> ClassificationOutcome? {
        guard case .textReady(_, let sample) = prepared else {
            return nil
        }
        return try await classify(text: sample.compactMap(\.text).joined(separator: "\n\n"), profile: profile)
    }

    /// Classifies `text` with the categories of the profile.
    func classify(text: String, profile: PipelineProfile) async throws -> ClassificationOutcome? {
        try await classifier.classify(
            sampleText: text,
            categories: profile.categories,
            entityNames: [],
            documentTypes: [],
            filingDate: Date(),
            timeZone: timeZone
        )
    }

    /// The name of a new category that the model gave, or nil.
    static func newCategory(of classification: ClassificationOutcome?, decision: FilingDecision) -> String? {
        guard case .classified(_, newCategory: true) = classification else {
            return nil
        }
        return decision.place.categoryName
    }

    /// The folder of `decision`, after the destination check. A taken name is fine: the move takes the next suffix.
    func checkedFolder(
        for decision: FilingDecision,
        classification: ClassificationOutcome?,
        profile: PipelineProfile,
        pdf: URL,
        newCategory: String?
    ) throws -> URL {
        let (folder, name) = try determineFolderAndName(
            for: decision, classification: classification, profile: profile, pdf: pdf)
        let problem = DestinationCheck.check(
            folder.appendingPathComponent(name),
            archiveRoot: profile.archiveRoot,
            ingestFolder: profile.ingestFolder,
            categoryNames: profile.categories.map(\.name) + [newCategory].compactMap { $0 },
            otherProfileFolders: profile.otherProfileFolders
        )
        if let problem, problem != .exists {
            throw StagedMoveError.fileStep(reason: "The destination is not allowed.")
        }
        return folder
    }
}
