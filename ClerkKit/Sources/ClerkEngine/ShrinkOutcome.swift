import Foundation

/// What `PDFShrink.attempt` did with a PDF. CLERK-014-R09, R14.
public enum ShrinkOutcome: Equatable, Sendable {
    /// The smaller or searchable file, ready to replace the source.
    case smaller(ShrinkResult)
    /// No step applies, the PDF is protected or has the mark, or the new file is not smaller: it is filed as it is.
    case unchanged
    /// The steps were stopped or the new file failed; the PDF is filed as it is and `reason` goes in the Filing Log.
    case failed(reason: String)

    /// The reason when the steps take longer than the time limit. CLERK-014-R14.
    public static let timedOut = "Filed unchanged: making it smaller took too long."
    /// The reason when the new file fails a check. CLERK-014-R09.
    public static let failedCheck = "Filed unchanged: the changed file did not pass the checks."
    /// The reason when the new file cannot be written.
    public static let unwritable = "Filed unchanged: the changed file could not be written."

    /// The smaller file, or nil.
    public var result: ShrinkResult? {
        if case .smaller(let result) = self { result } else { nil }
    }
}
