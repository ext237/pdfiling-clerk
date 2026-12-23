import Foundation

/// The status line of Settings > Model. CLERK-013-R02, R03, R04.
public enum OllamaStatus {
    /// The message for an address that is not on this Mac. CLERK-013-R02.
    public static let notLocal = "Use an address on this Mac, such as http://localhost:11434."

    /// The status line for `address`. `models` is nil when Ollama did not answer; `selected` is the chosen model.
    public static func line(address: String, models: [String]?, selected: String?) -> String {
        ""
    }
}
