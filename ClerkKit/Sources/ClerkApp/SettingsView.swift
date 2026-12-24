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

    @State private var selection: UUID?
    @State private var showsNewProfile = false
    @State private var removing: Profile? = nil
    @State private var draftName = ""
    @State private var draftAddress = ""
    @State private var picking: ClerkStorage.ProfileFolder? = nil

    public init(model: SettingsModel) {
        self.model = model
    }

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

                    ControlGroup {
                        Button {
                            showsNewProfile = true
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
                        .disabled(selected == nil)
                    }
                    .fixedSize()
                }
            }

            if let selected {
                detail(selected)
            } else {
                Section {
                    Text("Click + to add a profile.")
                }
            }

        }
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
        .task {
            await model.load()
        }
        .sheet(isPresented: $showsNewProfile) {
            NewProfileSheet(model: model, close: { showsNewProfile = false })
        }
        .confirmationDialog(
            Self.removeQuestion(removing?.name ?? ""),
            isPresented: Binding(get: { removing != nil }, set: { if !$0 { DispatchQueue.main.async { removing = nil } } })
        ) {
            Button("Remove", role: .destructive) {
                if let profile = removing {
                    Task {
                        await model.remove(profile.profileID)
                    }
                }
                removing = nil
            }
        }
        .fileImporter(
            // The picker closes before it calls the completion, so `picking` is cleared one turn later.
            isPresented: Binding(get: { picking != nil }, set: { if !$0 { DispatchQueue.main.async { picking = nil } } }),
            allowedContentTypes: [.folder]
        ) { result in
            if case .success(let url) = result, let folder = picking, let profileID = selected?.profileID {
                Task {
                    await model.chooseFolder(profileID, folder, url: url)
                }
            }
            picking = nil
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

    private var selected: Profile? {
        model.profiles.first { $0.profileID == selection }
    }

    @ViewBuilder
    private func detail(_ profile: Profile) -> some View {
        profileSection(profile)
        Section("Folders") {
            folderRow(profile, .ingestFolder, title: "Ingest folder", path: profile.ingestFolderPath, access: profile.ingestAccess)
            folderRow(profile, .archiveRoot, title: "Archive root", path: profile.archiveRootPath, access: profile.archiveAccess)
        }
        modelSection(profile)
    }

    @ViewBuilder
    private func profileSection(_ profile: Profile) -> some View {
        Section("Profile") {
            TextField("Name", text: $draftName)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    Task {
                        await model.rename(profile.profileID, to: draftName)
                    }
                }
                .accessibilityLabel("Profile name")

            Toggle("Enabled", isOn: Binding(
                get: { profile.enabled },
                set: { value in
                    Task {
                        await model.setEnabled(profile.profileID, value)
                    }
                }
            ))

            // CLERK-001-R36: the Rename files checkbox, with an example of the name.
            Toggle(isOn: Binding(
                get: { profile.ownSettings.renamesFiles },
                set: { value in
                    Task {
                        await model.setRenameFiles(profile.profileID, value)
                    }
                }
            )) {
                Text("Rename files")
                Text(Self.renameExample(profile.ownSettings.renamesFiles))
            }
            .disabled(profile.linkedProfileID != nil)
            .help(profile.linkedProfileID != nil
                ? "This profile uses the settings of the profile it is linked to."
                : "Give each filed PDF a name made of its date, issuer and document type.")

            WatchToggle(model: model, profile: profile)
        }
        .onChange(of: profile.profileID, initial: true) {
            draftName = profile.name
            Task {
                await model.refreshModels(for: profile.profileID)
                draftAddress = model.ollamaAddress
            }
        }

    }

    @ViewBuilder
    private func modelSection(_ profile: Profile) -> some View {
        Section("Model") {
            SortModePicker(model: model, profile: profile)

            // CLERK-013-R01, R05: the Ollama address; a linked profile shows the address of its source.
            TextField("Ollama address", text: $draftAddress, prompt: Text("http://localhost:11434"))
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    Task {
                        await model.setOllamaAddress(profile.profileID, to: draftAddress)
                        draftAddress = model.ollamaAddress
                    }
                }
                .disabled(profile.linkedProfileID != nil)
                .accessibilityLabel("Ollama address")
                .help("The address of Ollama on this Mac. Most installs use http://localhost:11434.")

            HStack {
                Text("Available Models")
                Picker("Available Models", selection: Binding(
                    get: { profile.ownSettings.ollamaModel },
                    set: { value in
                        Task {
                            await model.setModel(profile.profileID, to: value)
                        }
                    }
                )) {
                    Text("None").tag(String?.none)
                    ForEach(model.installedModels, id: \.self) { model in
                        Text(model).tag(String?.some(model))
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity)

                Button("Refresh") {
                    Task {
                        if draftAddress != model.ollamaAddress {
                            await model.setOllamaAddress(profile.profileID, to: draftAddress)
                        }
                        await model.refreshModels(for: profile.profileID)
                    }
                }
            }
            .disabled(profile.linkedProfileID != nil)

            // CLERK-013-R03, R06: one status line, announced to VoiceOver when it changes.
            if let status = model.ollamaStatus {
                Text(status)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Ollama status: \(status)")
                    .onChange(of: status) {
                        AccessibilityNotification.Announcement(status).post()
                    }
            }

            HStack {
                Text("Use the same settings as")
                Picker("Use the same settings as", selection: Binding(
                    get: { profile.linkedProfileID },
                    set: { value in
                        Task {
                            await model.setLink(profile.profileID, to: value)
                        }
                    }
                )) {
                    Text("None").tag(UUID?.none)
                    ForEach(model.linkChoices(for: profile.profileID), id: \.profileID) { other in
                        Text(other.name).tag(UUID?.some(other.profileID))
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity)
            }
        }
    }

    /// The example under the Rename files checkbox.
    static func renameExample(_ rename: Bool) -> String {
        rename
            ? "Example: 2021-03-31 - Citizens Bank - Statement.pdf"
            : "Files keep their names, such as scan 3.pdf."
    }

    private func folderRow(_ profile: Profile, _ folder: ClerkStorage.ProfileFolder, title: String, path: String, access: FolderAccess) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            HStack {
                Text(Self.folderText(path: path, access: access))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundStyle(access == .ready ? .secondary : Color.red)

                Spacer()

                Button("Choose…") {
                    picking = folder
                }
                .accessibilityLabel("Choose \(title)")
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            if let url = urls.first, url.hasDirectoryPath {
                Task {
                    await model.chooseFolder(profile.profileID, folder, url: url)
                }
                return true
            }
            return false
        }
    }
}

#if DEBUG
#Preview("Settings") {
    SampleSettings(profiles: ["Home", "Work"]) { model in
        SettingsView(model: model)
    }
}
#endif
