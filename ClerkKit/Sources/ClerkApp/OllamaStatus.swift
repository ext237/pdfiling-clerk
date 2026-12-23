import Foundation

/// The status line of Settings > Model. CLERK-013-R02, R03, R04.
public enum OllamaStatus {
    /// The message for an address that is not on this Mac. CLERK-013-R02.
    public static let notLocal = "Use an address on this Mac, such as http://localhost:11434."

    /// The status line for `address`. `models` is nil when Ollama did not answer; `selected` is the chosen model.
    public static func line(address: String, models: [String]?, selected: String?) -> String {
        if models == nil {
            return "Ollama is not running at \(address). Install it from ollama.com or start it, then select Refresh."
        }
        
        guard let models = models else {
            return "Ollama is not running at \(address). Install it from ollama.com or start it, then select Refresh."
        }
        
        if models.isEmpty {
            var result = "Ollama is running, but no model is installed. Install one with Ollama, then select Refresh."
            if let selected = selected, !models.contains(selected) {
                result += " \(selected) is not installed at this address."
            }
            return result
        }
        
        let count = models.count
        var result = "Ollama is running. \(count) model\(count == 1 ? " is" : "s are") installed."
        if let selected = selected, !models.contains(selected) {
            result += " \(selected) is not installed at this address."
        }
        return result
    }
}
