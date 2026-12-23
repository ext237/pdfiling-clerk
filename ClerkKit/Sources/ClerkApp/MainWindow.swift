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
        Text("PDFiling Clerk")
            .padding()
    }

    /// The four counts of `status`, in the order the window shows them.
    public static func countRows(_ status: RunStatus) -> [CountRow] {
        []
    }

    /// The line that names the current file, or nil when no file is processed.
    public static func currentLine(_ status: RunStatus) -> String? {
        nil
    }
}
