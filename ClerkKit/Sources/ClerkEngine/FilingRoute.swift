import ClerkClassify
import ClerkModel
import ClerkText
import Foundation

/// Where a PDF goes.
public enum FilingPlace: Equatable, Sendable {
    /// The category folder with this name, directly below the archive root. The PDF gets a new filename.
    case category(String)
    /// The reserved folder with this name, in the top ingest folder. The PDF keeps its filename.
    case reserved(String)
}

/// The place, the outcome, and the reason of one PDF.
public struct FilingDecision: Equatable, Sendable {
    /// Where the PDF goes.
    public let place: FilingPlace
    /// The outcome for the result record.
    public let outcome: FilingOutcome
    /// One sentence for the log. It holds no value from the PDF, except the filing reason of a valid result.
    public let reason: String

    /// Makes a decision.
    public init(place: FilingPlace, outcome: FilingOutcome, reason: String) {
        self.place = place
        self.outcome = outcome
        self.reason = reason
    }
}

/// The Routing table of CLERK-004-R13, without the duplicate check (CLERK-005, milestone 2).
public enum FilingRoute {

    /// The reserved folder for PDFs that need a password.
    public static let passwordFolder = "password-protected"
    /// The reserved folder for PDFs that need a person.
    public static let reviewFolder = "needs-review"

    /// Returns where the PDF goes. `classification` is nil when the text was not ready.
    public static func decide(
        preparation: TextPreparationResult,
        classification: ClassificationOutcome?
    ) -> FilingDecision {
        FilingDecision(place: .reserved(reviewFolder), outcome: .needsReview, reason: "")
    }
}
