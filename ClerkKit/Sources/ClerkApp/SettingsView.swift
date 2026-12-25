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
    /// The profile pending removal confirmation.
    @State private var removing: Profile?
    /// The edited profile name.
    @State var draftName = ""
    /// The edited Ollama address.
    @State var draftAddress = ""
    /// The text field being edited. Leaving a field saves it.
    @FocusState var editing: EditedField?
    /// The folder currently being selected.
    @State var picking: ClerkStorage.ProfileFolder?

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
                if model.isAddingProfile {
                    // CLERK-001-R02: while a profile is made, the bar says what is missing and holds its buttons.
                    Text(model.newProfile.missingText ?? "Ready to add the profile.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancel") { model.isAddingProfile = false }
                        .keyboardShortcut(.cancelAction)
                    Button("Add Profile", action: addNewProfile)
                        .keyboardShortcut(.defaultAction)
                        .disabled(!model.newProfile.isComplete)
                } else {
                    SettingsBackupMenu(model: model)
                    Spacer()
                    Button("Done") {
                        NSApplication.shared.keyWindow?.close()
                    }
                    .keyboardShortcut(.cancelAction)
                }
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
        .onDisappear {
            // Done, closing the window and showing another page save a name or address still being typed.
            if let selected { saveEdits(selected) }
        }
        .confirmationDialog(
            Self.removeQuestion(removing?.name ?? ""),
            item: $removing
        ) { profile in
            Button("Remove", role: .destructive) {
                Task { await model.remove(profile.profileID) }
            }
        }
        .fileImporter(
            // The picker closes before it calls the completion, so `picking` is cleared one turn later.
            isPresented: Binding(get: { picking != nil }, set: { if !$0 { Task { picking = nil } } }),
            allowedContentTypes: [.folder]
        ) { result in
            if case .success(let url) = result, let folder = picking {
                if model.isAddingProfile {
                    model.newProfile.set(folder, to: url)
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
                LabeledContent("Profile") {
                    if model.isAddingProfile {
                        Text("New Profile")
                            .foregroundStyle(.secondary)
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
                        .fixedSize()
                        .disabled(model.profiles.isEmpty)
                    }

                    ControlGroup {
                        Button("Add Profile", systemImage: "plus", action: startNewProfile)
                            .labelStyle(.iconOnly)
                            .help("Add a profile")
                            .disabled(model.isAddingProfile)

                        Button("Remove Profile", systemImage: "minus") { removing = selected }
                            .labelStyle(.iconOnly)
                            .help("Remove the selected profile")
                        .disabled(selected == nil || model.isAddingProfile)
                    }
                    .fixedSize()
                }
                .labeledContentStyle(.settingsRow)
            }

            if model.isAddingProfile {
                NewProfileForm(model: model, draft: Bindable(model).newProfile, picking: $picking)
            } else if let selected {
                detail(selected)
            } else {
                Section {
                    Text("Click + to add a profile.")
                }
            }

        }
    }

    /// Saves the new profile and selects it. On an error, the form stays open with the error shown.
    private func addNewProfile() {
        let made = model.newProfile
        Task {
            if let id = await model.addProfile(made) {
                model.isAddingProfile = false
                selection = id
            }
        }
    }

    /// Shows an empty profile form in the page.
    private func startNewProfile() {
        model.errorMessage = nil
        model.newProfile = NewProfileDraft()
        model.isAddingProfile = true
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
