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
            SettingsView(model: model)
                .settingsPauseNotice()
                .tabItem { Label("Profiles", systemImage: "person.2") }
            FoldersView(model: model)
                .settingsPauseNotice()
                .tabItem { Label("Folders", systemImage: "folder") }
            CompressionView(model: model)
                .settingsPauseNotice()
                .tabItem { Label("Compression", systemImage: "arrow.down.right.and.arrow.up.left") }
            SortingRulesView(containerURL: model.containerURL)
                .settingsPauseNotice()
                .tabItem { Label("Sorting Rules", systemImage: "list.bullet.rectangle") }
        }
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
