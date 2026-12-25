import ClerkModel
import ClerkStorage
import SwiftUI

/// The sections of Settings while a new profile is made: the same rows as a profile, all empty at first.
/// The folder rows use the folder picker of `SettingsView` through `picking`. CLERK-001-R01, R04.
struct NewProfileForm: View {
    /// The model that saves the profile.
    let model: SettingsModel
    /// The values of the new profile.
    @Binding var draft: NewProfileDraft
    /// The folder that the folder picker chooses.
    @Binding var picking: ClerkStorage.ProfileFolder?

    var body: some View {
        Section("New Profile") {
            TextField("Name", text: $draft.name, prompt: Text("Home"))
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Profile name")
                .settingsRow("Name", fill: true)
        }
        Section("Folders") {
            folderRow(.ingestFolder, title: "Ingest folder", url: draft.ingest)
            folderRow(.archiveRoot, title: "Archive root", url: draft.archive)
        }
        Section("Model") {
            Picker("Sort with", selection: $draft.mode) {
                Text("Choose…").tag(ClassificationMode?.none)
                Text("Ollama model").tag(ClassificationMode?.some(.offline))
                Text("Learned rules only").tag(ClassificationMode?.some(.localRules))
            }
            .settingsRow("Sort with")
            LabeledContent("Available Models") {
                Picker("Available Models", selection: $draft.ollamaModel) {
                    Text("None").tag(String?.none)
                    ForEach(model.installedModels, id: \.self) { name in Text(name).tag(String?.some(name)) }
                }
                .labelsHidden()
                .fixedSize()
                Button("Refresh") { Task { await model.refreshModelsForNewProfile() } }
            }
            .labeledContentStyle(.settingsRow)
            .disabled(draft.mode != .offline)
            if let status = model.ollamaStatus, draft.mode == .offline {
                Text(status).font(.callout).foregroundStyle(.secondary)
            }
        }
        // The Cancel and Add Profile buttons are in the bar at the bottom of the window, so they are always seen.
        // Ollama is asked for its models only when it sorts this profile.
        .task(id: draft.mode) {
            if draft.mode == .offline { await model.refreshModelsForNewProfile() }
        }
    }

    /// A folder row with Choose… and drag and drop.
    private func folderRow(_ folder: ClerkStorage.ProfileFolder, title: String, url: URL?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            Text(folder.hint).font(.callout).foregroundStyle(.secondary)
            HStack {
                Text(url?.path ?? "Not chosen").lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                Spacer()
                Button("Choose…") { picking = folder }.accessibilityLabel("Choose \(title)")
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first, url.hasDirectoryPath else { return false }
            draft.set(folder, to: url)
            return true
        }
    }
}

extension NewProfileDraft {
    /// Sets one of the two folders.
    mutating func set(_ folder: ClerkStorage.ProfileFolder, to url: URL) {
        switch folder {
        case .ingestFolder: ingest = url
        case .archiveRoot: archive = url
        }
    }
}
