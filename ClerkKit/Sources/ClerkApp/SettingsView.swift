import ClerkModel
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
    @State private var picking: ClerkStorage.ProfileFolder? = nil

    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        HSplitView {
            VStack {
                List(model.profiles, id: \.profileID, selection: $selection) { profile in
                    Text(profile.name)
                }
                .frame(minWidth: 200)

                HStack {
                    Button {
                        showsNewProfile = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add profile")

                    Button {
                        removing = selected
                    } label: {
                        Image(systemName: "minus")
                    }
                    .accessibilityLabel("Remove profile")
                    .disabled(selected == nil)
                }
            }

            if let selected {
                detail(selected)
            } else {
                Text("Select a profile.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minWidth: 720, minHeight: 440)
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

    private func detail(_ profile: Profile) -> some View {
        Form {
            TextField("Name", text: $draftName)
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

            folderRow(profile, .ingestFolder, title: "Ingest folder", path: profile.ingestFolderPath, access: profile.ingestAccess)
            folderRow(profile, .archiveRoot, title: "Archive root", path: profile.archiveRootPath, access: profile.archiveAccess)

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

            Picker("Model", selection: Binding(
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
            .disabled(profile.linkedProfileID != nil)

            Button("Refresh Models") {
                Task {
                    await model.refreshModels(for: profile.profileID)
                }
            }

            if let errorMessage = model.errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }
        }
        .padding(20)
        .onChange(of: profile.profileID, initial: true) {
            draftName = profile.name
            Task {
                await model.refreshModels(for: profile.profileID)
            }
        }
    }

    private func folderRow(_ profile: Profile, _ folder: ClerkStorage.ProfileFolder, title: String, path: String, access: FolderAccess) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                Text(Self.folderText(path: path, access: access))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundStyle(access == .ready ? .secondary : Color.red)
            }

            Spacer()

            Button("Choose Folder") {
                picking = folder
            }
            .accessibilityLabel("Choose \(title)")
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
