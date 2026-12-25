import SwiftUI

/// The Settings window: the Profiles page and the Folders page.
public struct SettingsRoot: View {
    /// The model of the window.
    public let model: SettingsModel

    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        TabView {
            Tab("Profiles", systemImage: "person.2") {
                SettingsView(model: model).settingsPauseNotice()
            }
            Tab("Folders", systemImage: "folder") {
                FoldersView(model: model).settingsPauseNotice()
            }
            Tab("Convert & Compress", systemImage: "arrow.down.right.and.arrow.up.left") {
                CompressionView(model: model).settingsPauseNotice()
            }
            Tab("Sorting Rules", systemImage: "list.bullet.rectangle") {
                SortingRulesView(containerURL: model.containerURL).settingsPauseNotice()
            }
        }
        // A profile still being made is dropped when the Settings window closes.
        .onDisappear { model.isAddingProfile = false }
        .alert(
            model.errorMessage ?? "",
            isPresented: Binding(
                get: { model.errorMessage != nil && !model.showsErrorsInline },
                set: { if !$0 { model.errorMessage = nil } }
            )
        ) {
            Button("OK") {}
        }
    }
}
