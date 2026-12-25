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
        throw StagedMoveError.fileStep(reason: "Not built yet.")
    }
}
