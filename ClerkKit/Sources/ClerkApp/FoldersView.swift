import AppKit
import ClerkModel
import SwiftUI

/// The Folders page of Settings: the folder names of a profile, with check, add, rename, and remove.
/// The list follows the folders of the archive root, also changes made in Finder.
/// CLERK-007-R01, R15, R22, R30, R32, R33, R34.
public struct FoldersView: View {
    /// The model of the window.
    public let model: SettingsModel

    @State private var selection: UUID?
    @State private var newName = ""
    @State private var renaming: FilingCategory?
    @State private var renameText = ""
    @State private var removing: FilingCategory?

    /// Initializes the folders view with a settings model.
    public init(model: SettingsModel) {
        self.model = model
    }

    /// The view body that displays the folders interface.
    public var body: some View {
        Form {
            Section("Select a profile") {
                HStack {
                    Text("Profile")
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
            }

            if let selection, let owner = model.folderOwner(of: selection) {
                if owner.profileID != selection {
                    Section {
                        Text("This profile uses the folders of \(owner.name).")
                            .foregroundStyle(.secondary)
                    }
                }
                folderList(selection)
                addRow(selection)
            } else {
                Section {
                    Text("Add a profile on the Profiles page first.")
                }
            }

        }
        .formStyle(.grouped)
        .frame(minWidth: 520, minHeight: 560)
        .safeAreaInset(edge: .bottom) {
            HStack {
                Spacer()
                Button("Done") {
                    NSApplication.shared.keyWindow?.close()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding([.horizontal, .bottom])
        }
        .onChange(of: model.profiles.map(\.profileID), initial: true) { _, ids in
            if selection == nil || !ids.contains(where: { $0 == selection }) {
                selection = ids.first
            }
        }
        .task(id: selection) {
            // CLERK-007-R34: folders added, renamed or deleted in Finder show up while the page is open.
            while !Task.isCancelled {
                await model.refreshFolders()
                try? await Task.sleep(for: .seconds(2))
            }
        }
        .alert(
            "Rename \(renaming?.name ?? "")",
            item: $renaming
        ) { folder in
            TextField("Folder name", text: $renameText)
            Button("Rename") { rename(folder) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("The folder is renamed in Finder too.")
        }
        .confirmationDialog(
            "Remove \(removing?.name ?? "")? An empty folder goes to the Trash.",
            item: $removing
        ) { folder in
            Button("Remove", role: .destructive) { remove(folder) }
        }
    }

    /// Renames `folder` of the selected profile to the text of the rename alert.
    private func rename(_ folder: FilingCategory) {
        guard let selection else { return }
        let name = renameText
        Task { _ = await model.renameFolder(selection, folder.id, to: name) }
    }

    /// Removes `folder` from the selected profile.
    private func remove(_ folder: FilingCategory) {
        guard let selection else { return }
        Task { await model.removeFolder(selection, folder.id) }
    }

    /// Displays the list of folders for a given profile.
    private func folderList(_ profileID: UUID) -> some View {
        Section {
            let folders = model.folders(of: profileID)
            if folders.isEmpty {
                Text("No folders yet.")
                    .foregroundStyle(.secondary)
            }
            ForEach(folders, id: \.id) { folder in
                HStack {
                    Toggle(isOn: Binding(
                        get: { folder.checked },
                        set: { value in
                            Task { await model.setFolderChecked(profileID, folder.id, value) }
                        }
                    )) {
                        Text(folder.name)
                            .strikethrough(!folder.checked)
                            .foregroundStyle(folder.checked ? .primary : .secondary)
                    }
                    .toggleStyle(.checkbox)
                    .help(folder.checked ? "New PDFs can go here. Uncheck to stop using this folder." : "Not used for new PDFs. Check to use it again.")
                    .accessibilityValue(folder.checked ? "In use" : "Not used for new PDFs")

                    Spacer()

                    Menu {
                        Button("Rename…") {
                            renameText = folder.name
                            renaming = folder
                        }
                        Button("Remove…", role: .destructive) {
                            removing = folder
                        }
                    } label: {
                        Label("Actions for \(folder.name)", systemImage: "ellipsis.circle")
                            .labelStyle(.iconOnly)
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .help("Rename or remove \(folder.name)")
                }
            }
        } header: {
            Text("Folders")
        } footer: {
            Text("Unchecked folders stay in your archive, but new PDFs are not filed in them. Folders you add, rename, or delete in Finder show up here.")
                .foregroundStyle(.secondary)
        }
    }

    /// Adds a row with a text field and button to create a new folder.
    private func addRow(_ profileID: UUID) -> some View {
        Section {
            HStack {
                TextField("New folder name", text: $newName, prompt: Text("New folder name"))
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { add(profileID) }
                Button("Add") { add(profileID) }
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    /// Adds a new folder with the specified name to the profile.
    private func add(_ profileID: UUID) {
        let name = newName
        Task {
            if await model.addFolder(profileID, name: name) {
                newName = ""
            }
        }
    }
}

#if DEBUG
#Preview("Folders") {
    SampleSettings(profiles: ["Home"]) { model in
        FoldersView(model: model)
    }
}
#endif
