import ClerkIndex
import ClerkModel
import SwiftUI

/// The Filing Log window: each moved PDF, newest first. CLERK-009-R32, R33, R34, R35, R25.
public struct FilingLogView: View {
    /// The model of the window.
    public let model: FilingLogModel
    @State private var searchText = ""
    @State private var selection: Set<Int64> = []

    /// Initializes the filing log view with a model.
    public init(model: FilingLogModel) {
        self.model = model
    }

    /// The body of the filing log view.
    public var body: some View {
        table
            .overlay { emptyState }
            .searchable(text: $searchText, prompt: "Search old names and new locations")
            .onChange(of: searchText) { model.setSearch(searchText) }
            .toolbar { toolbarItems }
            .alert(
                "Show in Finder",
                isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } }),
                actions: { Button("OK") { model.message = nil } },
                message: { Text(model.message ?? "") })
            .onAppear { model.reload() }
            .frame(minWidth: 720, minHeight: 360)
    }

    /// The table view showing the filing log entries.
    private var table: some View {
        Table(model.entries, selection: $selection) {
            TableColumn("Date") { entry in
                Text(Date(timeIntervalSince1970: entry.time), format: .dateTime.year().month().day().hour().minute())
                    .onAppear { model.entryAppeared(entry) }
            }
            .width(min: 120, ideal: 140)
            TableColumn("Old name", value: \.oldName)
            TableColumn("New location", value: \.newLocation)
            TableColumn("Profile", value: \.profileName)
                .width(min: 70, ideal: 90)
            TableColumn("Outcome") { entry in
                OutcomeCell(entry: entry)
            }
            .width(min: 100, ideal: 130)
            TableColumn("Filed by") { entry in
                Text(entry.filedBy.isEmpty ? "—" : entry.filedBy)
                    .help(entry.filedBy.isEmpty ? "Nothing sorted this PDF, such as a PDF with no text." : entry.filedBy)
            }
            .width(min: 90, ideal: 140)
        }
        .contextMenu(forSelectionType: Int64.self) { ids in
            Button("Show in Finder") { showInFinder(ids) }
                .disabled(ids.count != 1)
        } primaryAction: { ids in
            showInFinder(ids)
        }
        .accessibilityLabel("Filed PDFs, newest first")
    }

    /// The empty state view when there are no entries.
    @ViewBuilder private var emptyState: some View {
        if model.entries.isEmpty {
            if searchText.isEmpty {
                ContentUnavailableView(
                    "No PDFs Filed Yet", systemImage: "tray",
                    description: Text("Each PDF that is moved is listed here."))
            } else {
                ContentUnavailableView.search(text: searchText)
            }
        }
    }

    /// The toolbar items for the filing log view.
    @ToolbarContentBuilder private var toolbarItems: some ToolbarContent {
        ToolbarItem {
            Picker("Profile", selection: Binding(get: { model.profileID }, set: { model.setProfile($0) })) {
                Text("All Profiles").tag(UUID?.none)
                ForEach(model.profiles) { profile in
                    Text(profile.name).tag(UUID?.some(profile.id))
                }
            }
            .help("Show the PDFs of one profile")
        }
        ToolbarItem {
            Button {
                showInFinder(selection)
            } label: {
                Label("Show in Finder", systemImage: "folder")
            }
            .disabled(selection.count != 1)
            .help("Show the selected PDF in Finder")
        }
        ToolbarItem {
            Button {
                model.reload()
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .keyboardShortcut("r")
            .help("Load the newest entries")
        }
    }

    /// Shows the specified entries in Finder.
    private func showInFinder(_ ids: Set<Int64>) {
        guard ids.count == 1, let entry = model.entries.first(where: { ids.contains($0.entryID) }) else {
            return
        }
        model.showInFinder(entry)
    }

    /// The words for `outcome` in the Outcome column.
    public static func outcomeText(_ outcome: FilingOutcome) -> String {
        switch outcome {
        case .filed: "Filed"
        case .needsReview: "Needs review"
        case .passwordProtected: "Password protected"
        case .possibleDuplicate: "Possible duplicate"
        case .error: "Error"
        case .undone: "Undone"
        }
    }
}

/// The Outcome cell. A PDF that was not filed shows a warning icon and its outcome in orange,
/// and hovering over the cell shows the reason (owner, 2026-12-24).
struct OutcomeCell: View {
    /// The log entry of the row.
    let entry: HistoryEntry

    /// The body of the cell.
    var body: some View {
        let flagged = Self.isFlagged(entry.outcome)
        HStack(spacing: 4) {
            if flagged {
                Image(systemName: "exclamationmark.triangle.fill")
                    .accessibilityHidden(true)
            }
            Text(FilingLogView.outcomeText(entry.outcome))
        }
        .foregroundStyle(flagged ? AnyShapeStyle(.orange) : AnyShapeStyle(.primary))
        .help(entry.reason.isEmpty ? "" : "Reason: \(entry.reason)")
        .accessibilityElement(children: .combine)
        .accessibilityHint(entry.reason)
    }

    /// True for an outcome that leaves the PDF for a person to look at.
    static func isFlagged(_ outcome: FilingOutcome) -> Bool {
        switch outcome {
        case .needsReview, .passwordProtected, .possibleDuplicate, .error: true
        case .filed, .undone: false
        }
    }
}
