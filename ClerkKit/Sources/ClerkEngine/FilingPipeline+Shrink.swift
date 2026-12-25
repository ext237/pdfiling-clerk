import ClerkIndex
import ClerkModel
import Foundation

/// The CLERK-014 step of the pipeline: a smaller, searchable file for a PDF bound for a category folder.
extension FilingPipeline {
    /// Makes the smaller file of `pdf` and puts it in `plan`, with the sizes at the end of the reason.
    /// Returns the result, or nil when the PDF is filed as it is.
    func shrink(_ pdf: URL, plan: inout MovePlan, profile: PipelineProfile) async -> ShrinkResult? {
        guard plan.appData?.compression == nil, profile.compression.changesFiles, let appData = plan.appData,
              let result = await PDFShrink.shrink(
                  pdf, settings: profile.compression, tags: plan.tags, appData: appData, qpdf: qpdf) else {
            return nil
        }
        plan.replacement = MoveReplacement(
            file: result.file, original: profile.compression.original,
            originalCopies: profile.ingestFolder.appendingPathComponent(OriginalFile.folderName))
        plan.reason = [plan.reason, result.reasonSuffix].filter { !$0.isEmpty }.joined(separator: " ")
        return result
    }
}
