import ClerkClassify
import ClerkText
import Foundation

/// The second read before needs-review. PROJECT.md, milestone 3 to-do.
extension FilingPipeline {
    /// The line before the text of the second read, in the model input.
    public static let secondReadHeading = "Text read again from images of the first and last pages, also handwriting:"

    /// When a model answer sends the PDF to needs-review, reads the first 2 and the last 2 pages again with OCR,
    /// also pages with embedded text, adds that text to the sample, and asks the model once more.
    /// Returns the second answer and its decision, or nil when no second read applies.
    func readAgain(
        _ pdf: URL,
        prepared: TextPreparationResult,
        classification: ClassificationOutcome?,
        decision: FilingDecision,
        profile: PipelineProfile
    ) async throws -> (classification: ClassificationOutcome?, decision: FilingDecision)? {
        guard decision.outcome == .needsReview, classification != nil,
              case .textReady(let pages, let sample) = prepared else {
            return nil
        }
        let pageNumbers = PageTriage.secondReadPages(pageCount: pages.count)
        let read = await preparation.triage.recognize(fileAt: pdf, pageNumbers: pageNumbers)
        guard !read.isEmpty else {
            return nil
        }
        let text = sample.compactMap(\.text).joined(separator: "\n\n")
            + "\n\n" + Self.secondReadHeading + "\n"
            + read.compactMap(\.text).joined(separator: "\n\n")
        let second = try await classify(text: text, profile: profile)
        return (second, FilingRoute.decide(preparation: prepared, classification: second))
    }
}
