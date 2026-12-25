import ClerkModel
import ClerkStorage
import SwiftUI

/// The Convert & Compress page of Settings. CLERK-014-R02, CLERK-015-R01.
public struct CompressionView: View {
    /// The model of the window.
    public let model: SettingsModel
    @State private var selection: UUID?

    /// Makes the page.
    public init(model: SettingsModel) {
        self.model = model
    }

    /// The body of the page.
    public var body: some View {
        Form {
            Section("Select a profile") {
                Picker("Profile", selection: $selection) {
                    if model.profiles.isEmpty { Text("No profiles").tag(UUID?.none) }
                    ForEach(model.profiles, id: \.profileID) { profile in
                        Text(profile.name).tag(UUID?.some(profile.profileID))
                    }
                }
                .disabled(model.profiles.isEmpty)
                .settingsRow("Profile")
            }
            if let selection, let owner = model.folderOwner(of: selection) {
                if owner.profileID != selection {
                    Section {
                        Text("This profile uses the settings of \(owner.name).").foregroundStyle(.secondary)
                    }
                }
                sections(owner)
                    .disabled(owner.profileID != selection)
            } else {
                Section { Text("Add a profile on the Profiles page first.") }
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 520, minHeight: 560)
        .onChange(of: model.profiles.map(\.profileID), initial: true) { _, ids in
            if selection == nil || !ids.contains(where: { $0 == selection }) { selection = ids.first }
        }
    }

    @ViewBuilder
    private func sections(_ profile: Profile) -> some View {
        let settings = profile.ownSettings.compressionSettings
        let changesFiles = settings.changesFiles || profile.ownSettings.conversionSettings.anyOn
        ConversionSection(model: model, profile: profile)
        Section("Smaller files") {
            Toggle(isOn: binding(profile, \.lossless)) {
                Text("Make PDFs smaller without quality loss")
                Text("Packs each filed PDF more tightly. Nothing on the page changes.")
            }
        }
        Section("Scanned pages") {
            Toggle(isOn: binding(profile, \.compressImages)) {
                Text("Compress scanned page images")
                Text("Draws each scanned page again as a smaller image. Text and other pages are not changed.")
            }
            Picker("Image quality", selection: binding(profile, \.level)) {
                ForEach(ImageLevel.allCases, id: \.self) { level in
                    Text(Self.levelName(level)).tag(level)
                }
            }
            .disabled(!settings.compressImages)
            .settingsRow("Image quality")
            Text(Self.levelText(settings.level)).font(.callout).foregroundStyle(.secondary)
            Toggle(isOn: binding(profile, \.grayscale)) {
                Text("Convert scanned pages to grayscale")
                Text("Removes the colour from scanned pages. On its own, it keeps their resolution.")
            }
        }
        Section("Original file") {
            // The label is a row of its own, so the choices get the whole row and stack vertically.
            Text("After PDF Conversion or Compression")
            Picker("After PDF Conversion or Compression", selection: binding(profile, \.original)) {
                Text("Move to Trash").tag(OriginalHandling.trash)
                Text("Keep a copy in the Original Copies folder").tag(OriginalHandling.keepCopy)
                Text("Delete").tag(OriginalHandling.delete)
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
            .padding(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .disabled(!changesFiles)
            Text(Self.originalText(settings.original)).font(.callout)
                .foregroundStyle(changesFiles ? .secondary : .tertiary)
        }
    }

    /// A binding to one compression setting of `profile`, saved at once.
    private func binding<Value>(_ profile: Profile, _ path: WritableKeyPath<CompressionSettings, Value>) -> Binding<Value> {
        Binding(
            get: { profile.ownSettings.compressionSettings[keyPath: path] },
            set: { value in
                var settings = profile.ownSettings.compressionSettings
                settings[keyPath: path] = value
                Task { await model.setCompression(profile.profileID, settings) }
            })
    }

    /// The name of a level in the picker.
    static func levelName(_ level: ImageLevel) -> String {
        switch level {
        case .high: "High"
        case .balanced: "Balanced"
        case .small: "Small"
        case .smallest: "Smallest"
        }
    }

    /// The line under the level picker.
    static func levelText(_ level: ImageLevel) -> String {
        let detail = "\(Int(level.dpi)) dpi, \(Int(level.quality * 100))% JPEG."
        switch level {
        case .high: return "High: \(detail) Close to the scan."
        case .balanced: return "Balanced: \(detail) Good for most scans."
        case .small: return "Small: \(detail) Still easy to read."
        case .smallest: return "Smallest: \(detail) Fine print may blur."
        }
    }

    /// The line under the original-file choice.
    static func originalText(_ original: OriginalHandling) -> String {
        switch original {
        case .trash: "The original goes to the Trash until you empty it."
        case .keepCopy: "The original goes to Original Copies in the ingest folder. The app never sorts that folder."
        case .delete: "The original cannot be got back."
        }
    }
}

extension SettingsModel {
    /// Saves the compression settings of a profile that has no link. CLERK-014-R01.
    public func setCompression(_ id: UUID, _ compression: CompressionSettings) async {
        await perform {
            guard let profile = profiles.first(where: { $0.profileID == id }) else {
                throw SettingsStoreError.profileNotFound(id)
            }
            var settings = profile.ownSettings
            settings.compression = compression
            _ = try await store.updateOwnSettings(profileID: id, to: settings)
        }
    }
}
