import ClerkModel
import ClerkStorage
import SwiftUI

/// The Settings window: the profiles, with create, rename, enable, disable, link, and remove.
/// CLERK-001-R01, R04, R12, R16, R18, R19, R20.
public struct SettingsView: View {
    /// The model of the window.
    public let model: SettingsModel

    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        Text("Settings")
            .padding()
    }

    /// The question before a removal. CLERK-001-R16.
    public static func removeQuestion(_ name: String) -> String {
        ""
    }

    /// The text of a folder row: the path, and a note when the folder needs access. CLERK-001-R19.
    public static func folderText(path: String, access: FolderAccess) -> String {
        ""
    }
}
