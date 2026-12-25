import ClerkModel
import ClerkStorage
import SwiftUI

/// The Convert to PDF section of the Convert & Compress page. CLERK-015-R01.
struct ConversionSection: View {
    /// The model of the window.
    let model: SettingsModel
    /// The profile whose settings are shown.
    let profile: Profile

    /// The body of the section.
    var body: some View {
        Section("Convert to PDF") {
            Toggle(isOn: binding(\.images)) {
                Text("Images")
                Text(Self.typesLine(.image))
            }
            Toggle(isOn: binding(\.documents)) {
                Text("Text documents")
                Text(Self.typesLine(.document))
            }
            Toggle(isOn: binding(\.emails)) {
                Text("Emails")
                Text("\(Self.typesLine(.email)) Pictures in the email are kept. Nothing is loaded from the internet.")
            }
        }
    }

    /// A binding to one conversion setting of the profile, saved at once.
    private func binding(_ path: WritableKeyPath<ConversionSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { profile.ownSettings.conversionSettings[keyPath: path] },
            set: { value in
                var settings = profile.ownSettings.conversionSettings
                settings[keyPath: path] = value
                Task { await model.setConversion(profile.profileID, settings) }
            })
    }

    /// The line that lists the file types of `kind`, as in "Turns JPG, PNG … files into PDFs."
    static func typesLine(_ kind: ConvertibleKind) -> String {
        let names = kind.extensions.map { $0.uppercased() }.sorted()
        return "Turns \(names.formatted()) files into PDFs."
    }
}

extension SettingsModel {
    /// Saves the conversion settings of a profile that has no link. CLERK-015-R01.
    public func setConversion(_ id: UUID, _ conversion: ConversionSettings) async {
        await perform {
            guard let profile = profiles.first(where: { $0.profileID == id }) else {
                throw SettingsStoreError.profileNotFound(id)
            }
            var settings = profile.ownSettings
            settings.conversion = conversion
            _ = try await store.updateOwnSettings(profileID: id, to: settings)
        }
    }
}
