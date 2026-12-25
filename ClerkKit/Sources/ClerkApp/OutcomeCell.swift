import ClerkIndex
import ClerkModel
import SwiftUI

/// The Outcome cell. A PDF that was not filed shows a warning icon and its outcome in orange,
/// and hovering over the cell shows the reason (owner, 2026-12-24).
struct OutcomeCell: View {
    /// The log entry of the row.
    let entry: HistoryEntry

    /// The body of the cell.
    var body: some View {
        let flagged = Self.isFlagged(entry.outcome)
        HStack(spacing: 4) {
            if flagged {
                Image(systemName: "exclamationmark.triangle.fill")
                    .accessibilityHidden(true)
            }
            Text(FilingLogView.outcomeText(entry.outcome))
        }
        .foregroundStyle(flagged ? AnyShapeStyle(.orange) : AnyShapeStyle(.primary))
        .help(entry.reason.isEmpty ? "" : "Reason: \(entry.reason)")
        .accessibilityElement(children: .combine)
        .accessibilityHint(entry.reason)
    }

    /// True for an outcome that leaves the PDF for a person to look at.
    static func isFlagged(_ outcome: FilingOutcome) -> Bool {
        switch outcome {
        case .needsReview, .passwordProtected, .possibleDuplicate, .error: true
        case .filed, .undone: false
        }
    }
}
