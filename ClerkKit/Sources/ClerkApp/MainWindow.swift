import SwiftUI

/// One count of the main window. CLERK-006-R07.
public struct CountRow: Equatable, Sendable {
    /// The label, such as "Filed".
    public let label: String
    /// The count.
    public let value: Int

    public init(label: String, value: Int) {
        self.label = label
        self.value = value
    }
}

/// The main window of the app. CLERK-006-R02, R06, R07, R08, R20, R21, R23.
public struct MainWindow: View {
    /// The model of the window.
    public let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Banner if present
            if let banner = model.status.banner {
                Label(banner, systemImage: "exclamationmark.triangle.fill")
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.yellow.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
            }
            
            // Start toggle
            Toggle("Start", isOn: Binding(get: { model.isOn }, set: { model.setStart($0) }))
                .toggleStyle(.switch)
                .disabled(model.isPausing)
            
            if model.isPausing {
                Text("Pausing after the current file.")
                    .foregroundColor(.secondary)
            }
            
            // Current line
            if let currentLine = Self.currentLine(model.status) {
                Text(currentLine)
            } else {
                Text("Not filing.")
                    .foregroundColor(.secondary)
            }
            
            // Counts grid
            Grid {
                ForEach(Self.countRows(model.status), id: \.label) { row in
                    GridRow {
                        Text(row.label)
                        Text("\(row.value)")
                            .monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            
            // New folders section
            if !model.status.newFolders.isEmpty {
                Text("New folders")
                    .font(.headline)
                
                ForEach(model.status.newFolders, id: \.self) { folder in
                    Text(folder)
                }
            }
            
            // Need attention section
            if !model.status.attentionFiles.isEmpty {
                Text("Need attention")
                    .font(.headline)
                
                ForEach(Array(model.status.attentionFiles.enumerated()), id: \.offset) { _, file in
                    VStack(alignment: .leading) {
                        Text(file.fileName)
                        Text(file.reason)
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            
            Spacer()
        }
        .padding(20)
        .frame(minWidth: 480, minHeight: 420, alignment: .topLeading)
    }

    /// The four counts of `status`, in the order the window shows them.
    public static func countRows(_ status: RunStatus) -> [CountRow] {
        [
            CountRow(label: "Processed", value: status.processed),
            CountRow(label: "Filed", value: status.filed),
            CountRow(label: "Need attention", value: status.needAttention),
            CountRow(label: "Waiting", value: status.waiting)
        ]
    }

    /// The line that names the current file, or nil when no file is processed.
    public static func currentLine(_ status: RunStatus) -> String? {
        guard let file = status.currentFile else {
            return nil
        }
        
        let profile = status.currentProfile ?? ""
        return "Filing \(file) for \(profile)"
    }
}

#if DEBUG
#Preview("Main window, filing") {
    let model = AppModel(engine: PreviewRunEngine())
    return MainWindow(model: model)
        .task { model.setStart(true) }
}

#Preview("Main window, off") {
    MainWindow(model: AppModel(engine: PreviewRunEngine()))
}
#endif
