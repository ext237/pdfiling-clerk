import SwiftUI
import UniformTypeIdentifiers

/// The sheet that creates a profile from a name and two folders. CLERK-001-R01, R04.
public struct NewProfileSheet: View {
    /// The model that saves the profile.
    public let model: SettingsModel
    /// Closes the sheet.
    public let close: () -> Void

    public init(model: SettingsModel, close: @escaping () -> Void) {
        self.model = model
        self.close = close
    }

    @State private var name = ""
    @State private var ingest: URL?
    @State private var archive: URL?
    @State private var picking: PickTarget?

    private enum PickTarget { case ingest, archive }

    public var body: some View {
        Form {
            TextField("Name", text: $name)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Profile name")
            
            folderRow(title: "Ingest folder", url: ingest, target: .ingest)
            folderRow(title: "Archive root", url: archive, target: .archive)
            
            if let message = model.errorMessage {
                Text(message)
                    .foregroundStyle(.red)
            }
            
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { close() }
                    .keyboardShortcut(.cancelAction)
                
                Button("Add") {
                    Task {
                        guard let ingestURL = ingest, let archiveURL = archive else { return }
                        if await model.addProfile(name: name, ingest: ingestURL, archive: archiveURL) {
                            close()
                        }
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!Self.canAdd(name: name, ingest: ingest, archive: archive))
            }
        }
        .padding(20)
        .frame(minWidth: 460)
        .onAppear {
            model.errorMessage = nil
            model.showsErrorsInline = true
        }
        .onDisappear { model.showsErrorsInline = false }
        .fileImporter(
            // The picker closes before it calls the completion, so `picking` is cleared one turn later.
            isPresented: Binding(get: { picking != nil }, set: { if !$0 { DispatchQueue.main.async { picking = nil } } }),
            allowedContentTypes: [.folder]
        ) { result in
            guard case .success(let url) = result,
                  let target = picking,
                  url.hasDirectoryPath else {
                return
            }
            
            switch target {
            case .ingest:
                ingest = url
            case .archive:
                archive = url
            }
            picking = nil
        }
    }

    /// True when the sheet has each value that Add needs.
    public static func canAdd(name: String, ingest: URL?, archive: URL?) -> Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && ingest != nil && archive != nil
    }
    
    private func folderRow(title: String, url: URL?, target: PickTarget) -> some View {
        HStack {
            Text(title)
            Text(url?.path ?? "None")
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            Button("Choose…") { 
                picking = target 
            }
            .accessibilityLabel("Choose \(title)")
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first, url.hasDirectoryPath else {
                return false
            }
            
            switch target {
            case .ingest:
                ingest = url
            case .archive:
                archive = url
            }
            
            return true
        }
    }
}

#if DEBUG
#Preview("New profile") {
    SampleSettings(profiles: []) { model in
        NewProfileSheet(model: model) {}
    }
}
#endif
