import AppKit
import ClerkIndex
import SwiftUI

/// The Search Archive window: one query, profile and folder filters, results, and a preview.
/// CLERK-010-R01, R03, R09, R10, R11, R12, R17, R20.
public struct SearchArchiveView: View {
    /// The model of the window.
    @Bindable public var model: SearchArchiveModel
    @State private var selection: String?

    public init(model: SearchArchiveModel) {
        self.model = model
    }

    private var selectedHit: SearchHit? {
        model.hits.first { Self.key($0) == selection }
    }

    public var body: some View {
        HSplitView {
            // A split view gives each pane only its ideal height unless the pane asks for all of it.
            results
                .frame(minWidth: 320, idealWidth: 380, maxWidth: .infinity, maxHeight: .infinity)
            preview
                .frame(minWidth: 360, maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .searchable(text: $model.text, placement: .toolbar, prompt: "Search names, filing data and page text")
        .toolbar { toolbarItems }
        .task(id: model.query) {
            await model.runSearch()
        }
        .alert(
            "Search Archive",
            isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } }),
            actions: { Button("OK") { model.message = nil } },
            message: { Text(model.message ?? "") })
        .onAppear { model.reload() }
        .frame(minWidth: 760, minHeight: 440)
    }

    private var results: some View {
        List(model.hits, id: \.entry.archivePath, selection: $selection) { hit in
            ResultRow(hit: hit, profileName: model.profileName(hit))
                .tag(Self.key(hit))
                .contextMenu {
                    Button("Open") { open(hit) }
                    Button("Show in Finder") { reveal(hit) }
                }
        }
        .accessibilityLabel("Search results")
        .overlay {
            if model.searched, model.hits.isEmpty {
                ContentUnavailableView(
                    "No Results", systemImage: "magnifyingglass",
                    description: Text(SearchArchiveModel.noMatchMessage))
            }
        }
    }

    @ViewBuilder private var preview: some View {
        if let hit = selectedHit {
            switch model.locate(hit) {
            case .file(let url):
                PDFPreview(url: url, page: hit.pages.first?.page ?? 1)
            case .problem(let text):
                ContentUnavailableView("Not Available", systemImage: "exclamationmark.triangle", description: Text(text))
            }
        } else {
            ContentUnavailableView("No Selection", systemImage: "doc", description: Text("Select a result to see it."))
        }
    }

    @ToolbarContentBuilder private var toolbarItems: some ToolbarContent {
        ToolbarItem {
            Menu {
                ForEach(model.source.profiles) { profile in
                    Toggle(profile.name, isOn: Binding(
                        get: { model.profileIDs.contains(profile.id) }, set: { _ in model.toggleProfile(profile.id) }))
                }
            } label: {
                Label(model.profileIDs.isEmpty ? "All Profiles" : "\(model.profileIDs.count) Profiles",
                    systemImage: "person.2")
            }
            .help("Search only the chosen profiles")
        }
        ToolbarItem {
            Menu {
                ForEach(model.source.folders, id: \.self) { name in
                    Toggle(name, isOn: Binding(
                        get: { model.categories.contains(name) }, set: { _ in model.toggleFolder(name) }))
                }
            } label: {
                Label(model.categories.isEmpty ? "All Folders" : "\(model.categories.count) Folders",
                    systemImage: "folder")
            }
            .help("Search only the chosen folders")
        }
        ToolbarItem {
            Button {
                if let hit = selectedHit { reveal(hit) }
            } label: {
                Label("Show in Finder", systemImage: "arrow.up.forward.app")
            }
            .disabled(selectedHit == nil)
            .help("Show the selected PDF in Finder")
        }
    }

    private func open(_ hit: SearchHit) {
        if let url = model.fileURL(hit) {
            NSWorkspace.shared.open(url)
        }
    }

    private func reveal(_ hit: SearchHit) {
        if let url = model.fileURL(hit) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }

    private static func key(_ hit: SearchHit) -> String {
        hit.entry.profileID.uuidString + "/" + hit.entry.archivePath
    }
}

/// One result: the filed name, the folder, the date, the profile, and up to 3 matching pages. CLERK-010-R09, R10.
private struct ResultRow: View {
    let hit: SearchHit
    let profileName: String

    private var folder: String {
        hit.entry.archivePath.split(separator: "/").dropLast().joined(separator: "/")
    }

    private var details: String {
        [folder, hit.entry.filingData?.documentDate, profileName]
            .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text((hit.entry.archivePath as NSString).lastPathComponent)
                .lineLimit(1)
            Text(details)
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(hit.pages.prefix(3), id: \.page) { match in
                Text("Page \(match.page): \(match.excerpt)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
