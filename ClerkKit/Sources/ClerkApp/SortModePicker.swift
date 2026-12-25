import ClerkModel
import ClerkStorage
import SwiftUI

/// The Sort with choice of Settings > Model: the Ollama model, or the learned rules only. CLERK-008-R14.
struct SortModePicker: View {
    let model: SettingsModel
    let profile: Profile

    var body: some View {
        Picker("Sort with", selection: Binding(
            get: { profile.ownSettings.mode == .localRules ? ClassificationMode.localRules : .offline },
            set: { value in
                Task { await model.setMode(profile.profileID, to: value) }
            }
        )) {
            Text("Ollama model").tag(ClassificationMode.offline)
            Text("Learned rules only").tag(ClassificationMode.localRules)
        }
        .disabled(profile.linkedProfileID != nil)
        .help(profile.linkedProfileID != nil
            ? "This profile uses the settings of the profile it is linked to."
            : "Learned rules only files PDFs with the rules in Sorting Rules, with no model. A PDF that no rule matches goes to the Needs Review folder.")
        .settingsRow("Sort with")
    }
}

extension SettingsModel {
    /// Saves the mode of a profile that has no link. CLERK-008-R14.
    public func setMode(_ id: UUID, to mode: ClassificationMode) async {
        await perform {
            guard let profile = profiles.first(where: { $0.profileID == id }) else {
                throw SettingsStoreError.profileNotFound(id)
            }
            var settings = profile.ownSettings
            settings.mode = mode
            _ = try await store.updateOwnSettings(profileID: id, to: settings)
        }
    }
}
