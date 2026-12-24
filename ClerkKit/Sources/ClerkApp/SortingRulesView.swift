import ClerkModel
import SwiftUI

/// Settings > Sorting Rules: the learned rules, with search, on and off, delete, and Assign Folder.
/// There is no control to create or edit a rule. CLERK-008-R09 to R13, R21, R22.
struct SortingRulesView: View {
    @State private var model: SortingRulesModel
    @State private var selection: SortingRule.ID?
    @State private var pendingDelete: SortingRule?

    init(containerURL: URL) {
        _model = State(initialValue: SortingRulesModel(containerURL: containerURL))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Search", text: $model.search, prompt: Text("Search issuer, type, folder or term"))
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Search sorting rules")
            if model.rules.isEmpty {
                ContentUnavailableView(
                    "No Sorting Rules Yet", systemImage: "list.bullet.rectangle",
                    description: Text("A rule is learned each time the model files a PDF. Rules can then file PDFs with no model."))
                    .frame(maxHeight: .infinity)
            } else {
                table
                HStack {
                    Text("\(model.visible.count) of \(model.rules.count) rules")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Delete…") { pendingDelete = selectedRule }
                        .disabled(selectedRule == nil)
                }
            }
        }
        .padding()
        .frame(minWidth: 760, minHeight: 420)
        .onAppear { model.reload() }
        .confirmationDialog(
            pendingDelete.map { "Delete the rule for \($0.issuer) \($0.documentType)?" } ?? "",
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
        ) {
            Button("Delete Rule", role: .destructive) {
                if let rule = pendingDelete { model.delete(rule) }
                pendingDelete = nil
            }
        } message: {
            Text("A later filing can learn the rule again.")
        }
        .alert(model.message ?? "", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("OK") {}
        }
    }

    private var selectedRule: SortingRule? {
        model.rules.first { $0.id == selection }
    }

    private var table: some View {
        Table(model.visible, selection: $selection) {
            TableColumn("On") { rule in stateCell(rule) }
                .width(min: 70, ideal: 90)
            TableColumn("Issuer", value: \.issuer)
            TableColumn("Document type", value: \.documentType)
            TableColumn("Folder") { rule in
                Text(model.folderName(rule) ?? "Folder removed")
                    .foregroundStyle(model.folderName(rule) == nil ? .secondary : .primary)
            }
            TableColumn("Match terms") { rule in
                Text(rule.matchTerms.joined(separator: ", ")).help(rule.matchTerms.joined(separator: ", "))
            }
            TableColumn("Date") { rule in Text(SortingRulesModel.dateText(rule.dateMethod)) }
            TableColumn("Filed") { rule in Text("\(rule.filedCount)").monospacedDigit() }
                .width(min: 40, ideal: 50)
        }
        .contextMenu(forSelectionType: SortingRule.ID.self) { ids in
            if let rule = model.rules.first(where: { ids.contains($0.id) }) {
                menuItems(rule)
            }
        }
    }

    @ViewBuilder
    private func stateCell(_ rule: SortingRule) -> some View {
        if rule.state == .suspended {
            assignMenu(rule, title: "Assign Folder")
                .accessibilityLabel("Assign a folder to the rule for \(rule.issuer) \(rule.documentType)")
        } else {
            Toggle("On", isOn: Binding(get: { rule.state == .active }, set: { model.setOn(rule, $0) }))
                .labelsHidden()
                .accessibilityLabel("Rule for \(rule.issuer) \(rule.documentType) is on")
        }
    }

    @ViewBuilder
    private func menuItems(_ rule: SortingRule) -> some View {
        switch rule.state {
        case .active:
            Button("Turn Off") { model.setOn(rule, false) }
        case .off:
            Button("Turn On") { model.setOn(rule, true) }
        case .suspended:
            assignMenu(rule, title: "Assign Folder")
        }
        Divider()
        Button("Delete…") { pendingDelete = rule }
    }

    private func assignMenu(_ rule: SortingRule, title: String) -> some View {
        Menu(title) {
            ForEach(model.folderChoices(rule), id: \.id) { category in
                Button(category.name) { model.assign(rule, to: category) }
            }
        }
        .disabled(model.folderChoices(rule).isEmpty)
    }
}
