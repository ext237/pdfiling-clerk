import ClerkModel
import ClerkText
import Foundation

/// Makes the rule that a model filing teaches, and checks it against the text of that PDF.
/// CLERK-008-R01, R02, R03, R04.
public enum RuleProposal {
    /// The rule of `result` for the owner profile `ownerID`, or nil when no safe rule can be made.
    /// `text` is the text sample that the model read. The rule keeps none of it but the match terms.
    public static func make(
        from result: ClassificationResult, text: String, categories: [FilingCategory], ownerID: UUID, now: Date
    ) -> SortingRule? {
        nil
    }

    /// False when `term` holds a date, a run of 6 or more digits, or a money amount. CLERK-008-R03.
    public static func isSafe(_ term: String) -> Bool {
        false
    }

    /// The date method that finds the date of `result` in `text` again, or nil. CLERK-008-R02.
    public static func dateMethod(of result: ClassificationResult, text: String) -> DateMethod? {
        nil
    }
}
