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
    /// The saved profiles. Start needs at least one.
    public let settings: SettingsModel
    @Environment(\.openWindow) private var openWindow

    public init(model: AppModel, settings: SettingsModel) {
        self.model = model
        self.settings = settings
    }

    private var noProfiles: Bool {
        settings.profiles.isEmpty
    }

    public var body: some View {
        Form {
            if let banner = model.status.banner {
                Section {
                    Label(banner, systemImage: "exclamationmark.triangle.fill")
                }
            }

            Section {
                Toggle("Start", isOn: Binding(get: { model.isOn }, set: { model.setStart($0) }))
                    .toggleStyle(.switch)
                    .disabled(model.isPausing || (noProfiles && !model.isOn))
                    .help(noProfiles ? "Please create a profile in Settings first." : "")

                if model.isLoadingModel {
                    HStack {
                        ProgressView()
                            .controlSize(.small)
                        Text("Loading the model into memory. The first file takes a few extra seconds.")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }

                if model.isRestarting {
                    Text("Applying the new settings after the current file.")
                        .foregroundStyle(.secondary)
                }

                if model.isPausing {
                    Text("Pausing after the current file.")
                        .foregroundStyle(.secondary)
                }

                if let currentLine = Self.currentLine(model.status) {
                    Text(currentLine)
                } else if model.isLoadingModel {
                    EmptyView()
                } else if model.isOn {
                    Text("Watching the ingest folders for new PDFs.")
                        .foregroundStyle(.secondary)
                } else if noProfiles {
                    Text("Please create a profile in Settings first.")
                        .foregroundStyle(.secondary)
                } else {
                    Text("Not filing.")
                        .foregroundStyle(.secondary)
                }
            }

            Section("This run") {
                ForEach(Self.countRows(model.status), id: \.label) { row in
                    LabeledContent(row.label) {
                        Text("\(row.value)")
                            .monospacedDigit()
                    }
                }
            }

            if !model.status.attentionFiles.isEmpty {
                Section("Needs attention") {
                    ForEach(Array(model.status.attentionFiles.enumerated()), id: \.offset) { _, file in
                        LabeledContent(file.fileName, value: file.reason)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .toolbar {
            ToolbarItem {
                Button {
                    openWindow(id: "search-archive")
                } label: {
                    Label("Search Archive", systemImage: "magnifyingglass")
                }
                .help("Search Archive: find a PDF by its name, filing data or text")
            }
            ToolbarItem {
                Button {
                    openWindow(id: "filing-log")
                } label: {
                    Label("Filing Log", systemImage: "list.bullet.rectangle")
                }
                .help("Filing Log: each PDF that was moved")
            }
            ToolbarItem {
                SettingsLink {
                    Label("Settings", systemImage: "gearshape")
                }
                .help("Settings")
            }
        }
        .task {
            await settings.load()
        }
        .onChange(of: model.status.banner) { _, banner in
            // A banner means Start turned off. VoiceOver users hear it, as sighted users see it.
            if let banner {
                AccessibilityNotification.Announcement(banner).post()
            }
        }
        .onChange(of: settings.profiles) {
            // A run reads the settings when it starts, so a change restarts a run that is on.
            model.settingsChanged()
        }
        .frame(minWidth: 480, minHeight: 420)
    }

    /// The four counts of `status`, in the order the window shows them.
    public static func countRows(_ status: RunStatus) -> [CountRow] {
        [
            CountRow(label: "Processed", value: status.processed),
            CountRow(label: "Filed", value: status.filed),
            CountRow(label: "Needs attention", value: status.needAttention),
            CountRow(label: "Waiting", value: status.waiting)
        ]
    }

    /// The line that names the current file, or nil when no file is processed.
    public static func currentLine(_ status: RunStatus) -> String? {
        guard let file = status.currentFile else {
            return nil
        }
        
        let profile = status.currentProfile ?? ""
        return "Current file: \(file) (\(profile))"
    }
}

#if DEBUG
#Preview("Main window, filing") {
    let model = AppModel(engine: PreviewRunEngine())
    return SampleSettings(profiles: ["Home"]) { settings in
        MainWindow(model: model, settings: settings)
            .task { model.setStart(true) }
    }
}

#Preview("Main window, off") {
    SampleSettings(profiles: ["Home"]) { settings in
        MainWindow(model: AppModel(engine: PreviewRunEngine()), settings: settings)
    }
}

#Preview("Main window, no profiles") {
    SampleSettings(profiles: []) { settings in
        MainWindow(model: AppModel(engine: PreviewRunEngine()), settings: settings)
    }
}
#endif
