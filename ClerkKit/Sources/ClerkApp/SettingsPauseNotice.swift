import SwiftUI

/// The notice at the top of each Settings page: sorting waits while Settings is open (owner, 2026-12-24).
struct SettingsPauseNotice: View {
    /// The words of the notice.
    static let text = "Sorting is paused while Settings is open. If Start was on, it turns on again when you close Settings."

    var body: some View {
        Label(Self.text, systemImage: "pause.circle.fill")
            .font(.callout)
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(.quaternary.opacity(0.5))
            .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Puts the pause notice above the page.
    func settingsPauseNotice() -> some View {
        VStack(spacing: 0) {
            SettingsPauseNotice()
            Divider()
            self
        }
    }
}
