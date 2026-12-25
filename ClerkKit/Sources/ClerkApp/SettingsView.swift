import ClerkModel
import AppKit
import ClerkStorage
import SwiftUI
import UniformTypeIdentifiers

/// The Settings window: the profiles, with create, rename, enable, disable, link, and remove.
/// CLERK-001-R01, R04, R12, R16, R18, R19, R20.
public struct SettingsView: View {
    /// The model of the window.
    public let model: SettingsModel

    /// The selected profile identifier.
    @State private var selection: UUID?
    /// The profile being made, shown in place of the selected profile. Nil when none is being made.
    @State private var draft: NewProfileDraft?
    /// The profile pending removal confirmation.
    @State private var removing: Profile? = nil
    /// The edited profile name.
    @State var draftName = ""
    /// The edited Ollama address.
    @State var draftAddress = ""
    /// The folder currently being selected.
    @State var picking: ClerkStorage.ProfileFolder? = nil

    /// Creates the settings view for a model.
    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        settingsForm
    }

    /// Builds the settings form and its window behaviors.
    private var settingsForm: some View {
        settingsContent
        .formStyle(.grouped)
        // The window takes the height of its content (see the Settings scene's window resizability).
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .frame(minWidth: 520)
        .safeAreaInset(edge: .bottom) {
            HStack {
                SettingsBackupMenu(model: model)
                Spacer()
                Button("Done") {
                    NSApplication.shared.keyWindow?.close()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding([.horizontal, .bottom])
        }
        .onChange(of: model.profiles.map(\.profileID), initial: true) { _, ids in
            // Keep a profile selected: the first one, when the selected one is gone.
            if selection == nil || !ids.contains(where: { $0 == selection }) {
                selection = ids.first
            }
        }
        .task { await model.load() }
        // A new profile that was not added is dropped when the window closes.
        .onDisappear { draft = nil }
        .confirmationDialog(
            Self.removeQuestion(removing?.name ?? ""),
            isPresented: Binding(get: { removing != nil }, set: { if !$0 { DispatchQueue.main.async { removing = nil } } })
        ) {
            Button("Remove", role: .destructive) {
                if let profile = removing {
                    Task { await model.remove(profile.profileID) }
                }
                removing = nil
            }
        }
        .fileImporter(
            // The picker closes before it calls the completion, so `picking` is cleared one turn later.
            isPresented: Binding(get: { picking != nil }, set: { if !$0 { DispatchQueue.main.async { picking = nil } } }),
            allowedContentTypes: [.folder]
        ) { result in
            if case .success(let url) = result, let folder = picking {
                if draft != nil {
                    draft?.set(folder, to: url)
                } else if let profileID = selected?.profileID {
                    Task { await model.chooseFolder(profileID, folder, url: url) }
                }
            }
            picking = nil
        }
    }

    /// Builds the profile selector and detail sections.
    @ViewBuilder
    private var settingsContent: some View {
        Form {
            Section("Select a profile") {
                HStack {
                    Text("Profile")
                    if draft != nil {
                        Text("New Profile")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Picker("Profile", selection: $selection) {
                            if model.profiles.isEmpty {
                                Text("No profiles").tag(UUID?.none)
                            }
                            ForEach(model.profiles, id: \.profileID) { profile in
                                Text(profile.name).tag(UUID?.some(profile.profileID))
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .disabled(model.profiles.isEmpty)
                    }

                    ControlGroup {
                        Button {
                            model.errorMessage = nil
                            draft = NewProfileDraft()
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Add profile")
                        .help("Add a profile")

                        Button {
                            removing = selected
                        } label: {
                            Image(systemName: "minus")
                        }
                        .accessibilityLabel("Remove profile")
                        .help("Remove the selected profile")
                        .disabled(selected == nil || draft != nil)
                    }
                    .fixedSize()
                }
            }

            if let binding = Binding($draft) {
                NewProfileForm(model: model, draft: binding, picking: $picking) { made in
                    draft = nil
                    if let made { selection = made }
                }
            } else if let selected {
                detail(selected)
            } else {
                Section {
                    Text("Click + to add a profile.")
                }
            }

        }
    }

    /// The question before a removal. CLERK-001-R16.
    public static func removeQuestion(_ name: String) -> String {
        "Remove the profile \(name)? The files in its folders do not change."
    }

    /// The text of a folder row: the path, and a note when the folder needs access. CLERK-001-R19.
    public static func folderText(path: String, access: FolderAccess) -> String {
        if access == .ready {
            return path
        } else {
            return "\(path) (PDFiling Clerk cannot open this folder)"
        }
    }

    /// The profile currently selected in the picker.
    var selected: Profile? {
        model.profiles.first { $0.profileID == selection }
    }

    /// The example under the Rename files checkbox.
    static func renameExample(_ rename: Bool) -> String {
        rename
            ? "Example: 2021-03-31 - Citizens Bank - Statement.pdf"
            : "Files keep their names, such as scan 3.pdf."
    }

}

#if DEBUG
#Preview("Settings") {
    SampleSettings(profiles: ["Home", "Work"]) { model in
        SettingsView(model: model)
    }
}
#endif
