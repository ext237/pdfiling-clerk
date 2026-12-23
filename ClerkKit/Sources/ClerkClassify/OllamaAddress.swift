import Foundation

/// The rule for `ollama_address`: only a loopback address. CLERK-003-R03.
public enum OllamaAddress {

    /// The default address of a new profile.
    public static let defaultAddress = "http://localhost:11434"

    /// Returns the URL of `text` when it is an allowed Ollama address, or nil.
    public static func check(_ text: String) -> URL? {
        nil
    }
}
