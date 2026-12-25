import SwiftUI

/// A Settings row: the label in a column of fixed width at the left, and the control just after it,
/// at the left of the rest of the row. Owner, 2026-12-25: controls sit against their labels.
struct SettingsRowStyle: LabeledContentStyle {
    /// The width of the label column, so the controls of a page start at the same place.
    static let labelWidth = 170.0

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline) {
            configuration.label
                .frame(width: Self.labelWidth, alignment: .leading)
            HStack { configuration.content }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

extension LabeledContentStyle where Self == SettingsRowStyle {
    /// The Settings row: label at the left, control just after it.
    static var settingsRow: SettingsRowStyle { SettingsRowStyle() }
}

extension View {
    /// Puts this control in a Settings row titled `title`. A control that does not `fill` keeps its own width.
    func settingsRow(_ title: String, fill: Bool = false) -> some View {
        LabeledContent(title) {
            labelsHidden()
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: !fill, vertical: false)
        }
        .labeledContentStyle(.settingsRow)
    }
}
