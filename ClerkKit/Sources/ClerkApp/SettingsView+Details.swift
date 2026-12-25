import AppKit
import ClerkModel
import ClerkStorage
import SwiftUI

/// Detail sections for the settings window.
extension SettingsView {
    /// Builds the selected profile's detail sections.
    @ViewBuilder
    func detail(_ profile: Profile) -> some View {
        profileSection(profile)
        Section("Folders") {
            folderRow(profile, .ingestFolder, title: "Ingest folder", path: profile.ingestFolderPath, access: profile.ingestAccess)
            folderRow(profile, .archiveRoot, title: "Archive root", path: profile.archiveRootPath, access: profile.archiveAccess)
        }
        modelSection(profile)
    }

    /// Builds the profile settings section.
    @ViewBuilder
    private func profileSection(_ profile: Profile) -> some View {
        Section("Profile") {
            TextField("Name", text: $draftName).textFieldStyle(.roundedBorder)
                .focused($editing, equals: .name)
                .onSubmit { saveEdits(profile) }
                .accessibilityLabel("Profile name")
                .settingsRow("Name", fill: true)
            Toggle("Enabled", isOn: Binding(get: { profile.enabled }, set: { value in
                Task { await model.setEnabled(profile.profileID, value) }
            }))
            // CLERK-001-R36: the Rename files checkbox, with an example of the name.
            Toggle(isOn: Binding(get: { profile.ownSettings.renamesFiles }, set: { value in
                Task { await model.setRenameFiles(profile.profileID, value) }
            })) {
                Text("Rename files")
                Text(Self.renameExample(profile.ownSettings.renamesFiles))
            }.disabled(profile.linkedProfileID != nil)
                .help(profile.linkedProfileID != nil ? "This profile uses the settings of the profile it is linked to." : "Give each filed PDF a name made of its date, issuer and document type.")
            // CLERK-014-R02: searchable scans, with the other settings that change filed files.
            Toggle(isOn: Binding(get: { profile.ownSettings.compressionSettings.searchable }, set: { value in
                var compression = profile.ownSettings.compressionSettings
                compression.searchable = value
                Task { await model.setCompression(profile.profileID, compression) }
            })) {
                Text("Make scanned pages searchable")
                Text("Adds the text read from scanned pages to the PDF, so Spotlight and Preview can find it.")
            }.disabled(profile.linkedProfileID != nil)
            WatchToggle(model: model, profile: profile)
        }.onChange(of: editing) { left, _ in
            if left != nil { saveEdits(profile) }
        }.onChange(of: profile.profileID, initial: true) { oldID, _ in
            // A name or address still being typed belongs to the profile that was selected.
            if oldID != profile.profileID, let old = model.profiles.first(where: { $0.profileID == oldID }) {
                saveEdits(old)
            }
            draftName = profile.name
            Task {
                await model.refreshModels(for: profile.profileID)
                draftAddress = model.ollamaAddress
            }
        }
    }

    /// Builds the model settings section.
    @ViewBuilder
    private func modelSection(_ profile: Profile) -> some View {
        Section("Model") {
            SortModePicker(model: model, profile: profile)
            // CLERK-013-R01, R05: the Ollama address; a linked profile shows the address of its source.
            TextField("Ollama address", text: $draftAddress, prompt: Text("http://localhost:11434")).textFieldStyle(.roundedBorder)
                .focused($editing, equals: .address)
                .onSubmit { saveEdits(profile) }
                .disabled(profile.linkedProfileID != nil).accessibilityLabel("Ollama address").help(Text(verbatim: "The address of Ollama on this Mac. Most installs use http://localhost:11434."))
                .settingsRow("Ollama address", fill: true)
            LabeledContent("Available Models") {
                Picker("Available Models", selection: Binding(get: { profile.ownSettings.ollamaModel }, set: { value in
                    Task { await model.setModel(profile.profileID, to: value) }
                })) {
                    Text("None").tag(String?.none)
                    ForEach(model.installedModels, id: \.self) { model in Text(model).tag(String?.some(model)) }
                }.labelsHidden().fixedSize()
                Button("Refresh") { Task {
                    if draftAddress != model.ollamaAddress { await model.setOllamaAddress(profile.profileID, to: draftAddress) }
                    await model.refreshModels(for: profile.profileID)
                } }
            }.labeledContentStyle(.settingsRow).disabled(profile.linkedProfileID != nil)
            // CLERK-013-R03, R06: one status line, announced to VoiceOver when it changes.
            if let status = model.ollamaStatus { Text(status).font(.callout).foregroundStyle(.secondary).accessibilityLabel("Ollama status: \(status)").onChange(of: status) { AccessibilityNotification.Announcement(status).post() } }
            Picker("Use the same settings as", selection: Binding(get: { profile.linkedProfileID }, set: { value in
                    Task { await model.setLink(profile.profileID, to: value) }
                })) {
                    Text("None").tag(UUID?.none)
                    ForEach(model.linkChoices(for: profile.profileID), id: \.profileID) { other in Text(other.name).tag(UUID?.some(other.profileID)) }
                }
                .settingsRow("Use the same settings as")
        }
    }

    /// Saves the typed name and Ollama address of `profile` when they differ from the saved ones.
    func saveEdits(_ profile: Profile) {
        let name = draftName, address = draftAddress
        let saveName = name != profile.name
        let saveAddress = profile.linkedProfileID == nil && !address.isEmpty && address != model.ollamaAddress
        guard saveName || saveAddress else { return }
        Task {
            if saveName { await model.rename(profile.profileID, to: name) }
            if saveAddress {
                await model.setOllamaAddress(profile.profileID, to: address)
                draftAddress = model.ollamaAddress
            }
        }
    }

    /// Builds a folder selection row.
    private func folderRow(_ profile: Profile, _ folder: ClerkStorage.ProfileFolder, title: String, path: String, access: FolderAccess) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            Text(folder.hint).font(.callout).foregroundStyle(.secondary)
            HStack {
                Text(Self.folderText(path: path, access: access)).lineLimit(1).truncationMode(.middle).foregroundStyle(access == .ready ? .secondary : Color.red)
                Spacer()
                Button("Choose…") { picking = folder }.accessibilityLabel("Choose \(title)")
            }
        }.dropDestination(for: URL.self) { urls, _ in
            if let url = urls.first, url.hasDirectoryPath {
                Task { await model.chooseFolder(profile.profileID, folder, url: url) }
                return true
            }
            return false
        }
    }
}
