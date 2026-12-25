import ClerkClassify
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation

/// The CLERK-015 step of the pipeline: a file that is not a PDF is turned into one, and the PDF is filed in
/// place of the original.
extension FilingPipeline {
    /// Turns `original` into a PDF, then classifies, names and files that PDF as `process` does, with the PDF
    /// as the replacement of the original (CLERK-014 `MoveReplacement`), so the original is handled by the
    /// Original file setting. Throws `StagedMoveError.fileStep` with the `ConversionError` reason when the file
    /// cannot be converted. CLERK-015-R08, R09.
    func processConverted(_ original: URL, kind: ConvertibleKind, profile: PipelineProfile) async throws -> PipelineResult {
        guard let fingerprint = FileSteps.sha256(of: original) else {
            throw StagedMoveError.fileStep(reason: "The file cannot be read.")
        }
        let work = FileManager.default.temporaryDirectory.appendingPathComponent("clerk-convert-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: work) }
        let pdf: URL
        do {
            pdf = try await FileConversion.convert(original, kind: kind, paper: PaperSize.paper(), into: work)
        } catch let error as ConversionError {
            throw StagedMoveError.fileStep(reason: error.reason)
        }

        let prepared = await preparation.prepare(fileAt: pdf, ocrPageLimit: profile.ocrPageLimit, firstPages: profile.firstPages)
        let classified = try await classifyAndRoute(pdf, prepared: prepared, profile: profile)
        let classification = classified.classification
        let decision = classified.decision
        let newCategory = Self.newCategory(of: classification, decision: decision)
        let folder = try checkedFolder(
            for: decision, classification: classification, profile: profile, pdf: pdf, newCategory: newCategory)

        var plan = movePlan(original, fingerprint: fingerprint, folder: folder, decision: decision, classification: classification)
        let shrunk = await shrink(pdf, plan: &plan, profile: profile)
        defer { if let shrunk { try? FileManager.default.removeItem(at: shrunk.file.deletingLastPathComponent()) } }
        if shrunk == nil {
            // The converted PDF is the replacement. For a category folder it gets the tags and the app data.
            if let appData = plan.appData, !PDFTagWriter.write(tags: plan.tags, appData: appData, to: pdf) {
                throw StagedMoveError.fileStep(reason: "The converted PDF could not be prepared.")
            }
            plan.replacement = MoveReplacement(
                file: pdf, original: profile.compression.original,
                originalCopies: profile.ingestFolder.appendingPathComponent(OriginalFile.folderName))
        }
        plan.reason = [plan.reason, "Converted to PDF from a \(kind.logName) file."].filter { !$0.isEmpty }.joined(separator: " ")
        let destination = try StagedMove(log: log).move(plan, name: { suffix in
            determineName(for: decision, classification: classification, pdf: pdf, rename: profile.renameFiles, suffix: suffix)
        })
        if case .category(let category) = decision.place {
            addToIndex(destination, fingerprint: fingerprint, source: original, category: category,
                       prepared: prepared, classification: classification, profile: profile)
        }
        learn(from: classified, prepared: prepared, profile: profile)
        let logged = FilingDecision(place: decision.place, outcome: decision.outcome, reason: plan.reason)
        return PipelineResult(destination: destination, decision: logged, newCategory: newCategory, filedBy: classified.filedBy)
    }
}
