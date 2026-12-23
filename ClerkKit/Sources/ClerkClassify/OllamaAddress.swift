import Foundation

/// The rule for `ollama_address`: only a loopback address. CLERK-003-R03.
public enum OllamaAddress {

    /// The default address of a new profile.
    public static let defaultAddress = "http://localhost:11434"

    /// Returns the URL of `text` when it is an allowed Ollama address, or nil.
    public static func check(_ text: String) -> URL? {
        // 1. URLComponents(string: text) is not nil
        guard let components = URLComponents(string: text) else {
            return nil
        }
        
        // 2. The scheme, lowercased, is `http` or `https`
        guard let scheme = components.scheme, ["http", "https"].contains(scheme.lowercased()) else {
            return nil
        }
        
        // 3. user and password are nil
        if components.user != nil || components.password != nil {
            return nil
        }
        
        // 4. The host, lowercased and without `[` and `]`, is `localhost`, `127.0.0.1` or `::1`
        var host = components.host?.lowercased() ?? ""
        // Remove brackets if present (for IPv6 addresses)
        if host.hasPrefix("[") && host.hasSuffix("]") {
            host = String(host.dropFirst().dropLast())
        }
        
        guard ["localhost", "127.0.0.1", "::1"].contains(host) else {
            return nil
        }
        
        // 5. The path is `""` or `"/"`
        // URLComponents.path is a String (not optional), but we can check its value
        if components.path != "" && components.path != "/" {
            return nil
        }
        
        // 6. query and fragment are nil
        if components.query != nil || components.fragment != nil {
            return nil
        }
        
        // 7. components.url is not nil. Return it.
        return components.url
    }
}
