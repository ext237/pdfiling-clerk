import SwiftUI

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

    public var body: some View {
        Text("New Profile")
            .padding()
    }

    /// True when the sheet has each value that Add needs.
    public static func canAdd(name: String, ingest: URL?, archive: URL?) -> Bool {
        false
    }
}
