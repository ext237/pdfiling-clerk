import Foundation
#if canImport(Darwin)
import Darwin
#endif

/// The processing state of all enabled profiles.
public enum ProcessingState: String, Codable, Equatable, Sendable {
    /// No PDF is processed.
    case off
    /// The engine processes PDFs.
    case on
    /// Start was turned off. The current PDF finishes, then the state is `off`.
    case pausing
}

/// The values of `state.json`.
public struct SharedStateValues: Codable, Equatable, Sendable {
    /// The processing state.
    public var state: ProcessingState
    /// True while the app is open. Valid only while `appProcessID` runs.
    public var appRunning: Bool
    /// The process of the app, or nil.
    public var appProcessID: Int32?
    /// The summary of the last run, or nil.
    public var lastSummary: String?

    /// The values before the app first opens.
    public static let initial = SharedStateValues(state: .off, appRunning: false, appProcessID: nil, lastSummary: nil)

    /// Makes the values.
    public init(state: ProcessingState, appRunning: Bool, appProcessID: Int32?, lastSummary: String?) {
        self.state = state
        self.appRunning = appRunning
        self.appProcessID = appProcessID
        self.lastSummary = lastSummary
    }

    private enum CodingKeys: String, CodingKey {
        case state
        case appRunning = "app_running"
        case appProcessID = "app_process_id"
        case lastSummary = "last_summary"
    }
}

/// Reads and writes `state.json` in the App Group container, where the app and `clerk` both read it.
/// CLERK-006-R01, CLERK-006-R09.
public struct SharedState: Sendable {
    /// The name of the file in the container.
    public static let fileName = "state.json"

    /// The file.
    public let fileURL: URL

    /// Makes a shared state in `containerURL`.
    public init(containerURL: URL) {
        fileURL = containerURL.appendingPathComponent(Self.fileName)
    }

    /// Returns the saved values. A missing or damaged file gives `SharedStateValues.initial`.
    public func read() -> SharedStateValues {
        guard let data = try? Data(contentsOf: fileURL),
              let values = try? JSONDecoder().decode(SharedStateValues.self, from: data)
        else {
            return .initial
        }
        return values
    }

    /// Saves `values` atomically: a temporary file in the same folder, then a rename over the old file.
    public func write(_ values: SharedStateValues) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(values)
        try data.write(to: fileURL, options: .atomic)
    }

    /// Sets `state` to `off`, `app_running` to true, and `app_process_id` to `processID`. Keeps `last_summary`.
    public func appOpened(processID: Int32) throws {
        var values = read()
        values.state = .off
        values.appRunning = true
        values.appProcessID = processID
        try write(values)
    }

    /// Sets `state` to `off`, `app_running` to false, and `app_process_id` to nil. Keeps `last_summary`.
    public func appClosed() throws {
        var values = read()
        values.state = .off
        values.appRunning = false
        values.appProcessID = nil
        try write(values)
    }

    /// True when the saved values say the app runs, and the process `app_process_id` still runs.
    public func isAppRunning() -> Bool {
        let values = read()
        guard values.appRunning, let processID = values.appProcessID else {
            return false
        }
        
#if canImport(Darwin)
        return kill(processID, 0) == 0 || errno == EPERM
#else
        return false
#endif
    }
}
