import ClerkModel
import SwiftUI

/// The Watch this folder in the background checkbox of a profile, its text, and the next step. CLERK-011-R01, R02, R07.
struct WatchToggle: View {
    let model: SettingsModel
    let profile: Profile

    var body: some View {
        Toggle(isOn: Binding(
            get: { profile.ownSettings.watchInBackground },
            set: { value in
                Task { await model.setWatchInBackground(profile.profileID, value) }
            }
        )) {
            Text("Watch this folder in the background")
            Text(SettingsModel.watchText)
            if profile.ownSettings.watchInBackground, let step = BackgroundJobControl.nextStep(model.jobState) {
                Text(step)
                    .foregroundStyle(.orange)
            }
        }
    }
}
