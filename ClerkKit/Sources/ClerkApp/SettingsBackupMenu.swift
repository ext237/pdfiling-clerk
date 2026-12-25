import ClerkStorage
import SwiftUI

/// The Backup menu of the Settings window: Export and Restore Settings Backup. CLERK-012-R01, R09, R14.
struct SettingsBackupMenu: View {
    let model: SettingsModel
    @State private var restoring: SettingsBackup?

    var body: some View {
        Menu("Settings Backup") {
            Button("Export Settings Backup…") {
                model.chooseExportLocation()
            }
            Button("Restore Settings Backup…") {
                restoring = model.chooseBackup()
            }
        }
        .fixedSize()
        .accessibilityLabel("Settings backup")
        .help("Export or restore a backup of the settings")
        .confirmationDialog(
            "Restore Settings Backup?",
            isPresented: Binding(get: { restoring != nil }, set: { if !$0 { restoring = nil } })
        ) {
            Button("Restore", role: .destructive) {
                if let backup = restoring {
                    Task { await model.restore(backup) }
                }
                restoring = nil
            }
            Button("Cancel", role: .cancel) {
                restoring = nil
            }
        } message: {
            if let restoring {
                Text("\(model.restoreSummary(restoring)) Then choose each folder again.")
            }
        }
    }
}
