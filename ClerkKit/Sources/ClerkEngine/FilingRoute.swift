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

/// The Routing table of CLERK-004-R13. The duplicate check runs first, in `FilingPipeline` (CLERK-005).
public enum FilingRoute {

    /// The reserved folder for PDFs that are already in the archive.
    public static let duplicatesFolder = "Possible Duplicates"

    /// The reserved folder for PDFs that need a password.
    public static let passwordFolder = "password-protected"
    /// The reserved folder for PDFs that need a person.
    public static let reviewFolder = "needs-review"

    /// Returns where the PDF goes. `classification` is nil when the text was not ready.
    public static func decide(
        preparation: TextPreparationResult,
        classification: ClassificationOutcome?
    ) -> FilingDecision {
        switch preparation {
        case .passwordProtected:
            return FilingDecision(
                place: .reserved(passwordFolder),
                outcome: .passwordProtected,
                reason: "The PDF needs a password to open."
            )

        case .unreadable:
            return FilingDecision(
                place: .reserved(reviewFolder),
                outcome: .needsReview,
                reason: "The PDF has no readable text."
            )

        case .tooManyOcrPages:
            return FilingDecision(
                place: .reserved(reviewFolder),
                outcome: .needsReview,
                reason: "More pages need OCR than the OCR page limit."
            )

        case .textReady:
            // If there's no classification, it needs review
            guard let classification else {
                return FilingDecision(
                    place: .reserved(reviewFolder),
                    outcome: .needsReview,
                    reason: "The PDF was not classified."
                )
            }

            switch classification {
            case .invalidResult(let field):
                return FilingDecision(
                    place: .reserved(reviewFolder),
                    outcome: .needsReview,
                    reason: "The model result is not valid: \(field)."
                )

            case .classified(let result, _):
                // Check if we have all required information for filing
                let checkResult = checkClassificationResult(result)
                if let reason = checkResult {
                    return FilingDecision(
                        place: .reserved(reviewFolder),
                        outcome: .needsReview,
                        reason: reason
                    )
                } else {
                    return FilingDecision(
                        place: .category(result.category),
                        outcome: .filed,
                        reason: result.filingReason
                    )
                }
            }
        }
    }

    /// Helper function to check if a classification result has all required information for filing.
    private static func checkClassificationResult(_ result: ClassificationResult) -> String? {
        // Check date
        if result.datePrecision == .none || result.documentDate == nil {
            return "The document has no date."
        }

        // Check entity
        if result.entity == nil {
            return "The document has no issuer."
        }

        // Check document type
        if result.documentType == nil {
            return "The document has no document type."
        }

        // Check if the name is valid
        if FilingName.make(date: result.documentDate ?? "", entity: result.entity ?? "", documentType: result.documentType ?? "") == nil {
            return "The issuer or the document type is not a valid name."
        }

        // All checks passed
        return nil
    }
}
