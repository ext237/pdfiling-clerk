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

/// The Routing table of CLERK-004-R13. The duplicate check was removed on 2026-12-23 (owner).
public enum FilingRoute {

    /// The reserved folder for PDFs that need a password.
    public static let passwordFolder = "Password Protected"
    /// The reserved folder for PDFs that need a person.
    public static let reviewFolder = "Needs Review"
    /// The names the reserved folders had before 2026-12-24, by their new names.
    public static let oldFolderNames = [passwordFolder: "password-protected", reviewFolder: "needs-review"]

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

    /// The reason a valid result goes to needs-review, or nil when it is filed.
    /// A PDF is filed when the model found at least one of the date, the issuer and the document type:
    /// the filename leaves out the parts it did not find (owner, 2026-12-24).
    private static func checkClassificationResult(_ result: ClassificationResult) -> String? {
        if foundParts(result) > 0 {
            return nil
        }
        return "The model found no date, issuer or document type. Check for blank pages or a damaged file, "
            + "or move the PDF by hand."
    }

    /// How many of the date, the issuer and the document type the model found, from 0 to 3.
    public static func foundParts(_ result: ClassificationResult) -> Int {
        let hasDate = result.datePrecision != .none
            && !(result.documentDate?.trimmingCharacters(in: .whitespaces).isEmpty ?? true)
        let hasEntity = result.entity.flatMap(FilingName.sanitize) != nil
        let hasType = result.documentType.flatMap(FilingName.sanitize) != nil
        return [hasDate, hasEntity, hasType].filter { $0 }.count
    }
}
