import Foundation

/// Removes from HTML everything that could load from outside the file. CLERK-015-R07.
public enum HTMLCleaner {
    /// Returns `html` without scripts, frames, objects, embeds, media, style sheet links, `base` and `meta`
    /// elements, event attributes, `srcset`, `background` and `poster` attributes, pictures whose source is not
    /// `data:`, and `url(...)` in styles that is not `data:`. Also removes `input`, `image` and `bgsound` elements,
    /// and every attribute whose value is an outside address, except the `href` of a link.
    public static func clean(_ html: String) -> String {
        // Text with no tags at all is "empty" to the parser, so it is tried again inside a body.
        guard let root = parse(html) ?? parse("<html><body>\(html)</body></html>") else { return "" }
        removeElements(in: root)
        removePictures(in: root)
        removeAttributes(in: root)
        cleanStyles(in: root)
        return root.xmlString
    }

    /// The root element of `html` read by the built-in tidy parser, or nil.
    private static func parse(_ html: String) -> XMLElement? {
        let document = try? XMLDocument(data: Data(html.utf8), options: [.documentTidyHTML])
        return document?.rootElement()
    }

    /// The names of the elements that `removeElements(in:)` removes.
    public static let removedElements = [
        "script", "noscript", "iframe", "frame", "frameset", "object", "embed", "applet", "video", "audio",
        "source", "track", "link", "base", "meta", "form", "svg", "input", "image", "bgsound",
    ]

    /// Removes every element named in `removedElements` from `root`, with all it holds.
    public static func removeElements(in root: XMLElement) {
        for name in removedElements {
            let nodes = (try? root.nodes(forXPath: ".//\(name)")) ?? []
            for node in nodes {
                node.detach()
            }
        }
    }

    /// Removes every `img` element of `root` whose `src` does not start with `data:`.
    public static func removePictures(in root: XMLElement) {
        let nodes = (try? root.nodes(forXPath: ".//img")) ?? []
        for node in nodes {
            let src = (node as? XMLElement)?.attribute(forName: "src")?.stringValue ?? ""
            if !src.lowercased().hasPrefix("data:") {
                node.detach()
            }
        }
    }

    /// Removes from every element of `root` the event attributes (`on...`) and the `srcset`, `background`,
    /// `poster`, `lowsrc` and `dynsrc` attributes, and every attribute whose value is an outside address,
    /// except the `href` of a link.
    public static func removeAttributes(in root: XMLElement) {
        // Get all elements including root itself
        let descendants = ((try? root.nodes(forXPath: ".//*")) ?? []).compactMap { $0 as? XMLElement }
        for element in [root] + descendants {
            let names = element.attributes?.compactMap(\.name) ?? []

            for name in names where shouldRemoveAttribute(named: name) {
                element.removeAttribute(forName: name)
            }
            
            // Check each attribute for outside addresses
            for attribute in element.attributes ?? [] {
                let attributeName = attribute.name ?? ""
                let attributeValue = attribute.stringValue ?? ""
                
                // Skip href attributes on anchor elements
                if element.name?.lowercased() == "a" && attributeName.lowercased() == "href" {
                    continue
                }
                
                if isOutsideAddress(attributeValue) {
                    element.removeAttribute(forName: attributeName)
                }
            }
        }
    }

    /// Returns true if the attribute should be removed based on its name.
    private static func shouldRemoveAttribute(named name: String) -> Bool {
        let lowercasedName = name.lowercased()

        // Remove attributes that start with "on"
        if lowercasedName.hasPrefix("on") {
            return true
        }

        // Remove specific attribute names
        switch lowercasedName {
        case "srcset", "background", "poster", "lowsrc", "dynsrc":
            return true
        default:
            return false
        }
    }
    
    /// Returns true when `value`, trimmed of `.whitespacesAndNewlines` and lowercased, starts with `"http:"`, `"https:"`, `"ftp:"`, `"file:"` or `"//"`.
    private static func isOutsideAddress(_ value: String) -> Bool {
        let trimmedValue = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmedValue.hasPrefix("http:") || 
               trimmedValue.hasPrefix("https:") || 
               trimmedValue.hasPrefix("ftp:") || 
               trimmedValue.hasPrefix("file:") ||
               trimmedValue.hasPrefix("//")
    }

    /// In every `style` attribute and `style` element of `root`, puts `none` in place of each `url(...)` that
    /// is not `data:`, removes each `@import` line, writes out CSS escapes, and removes image sets.
    public static func cleanStyles(in root: XMLElement) {
        // Clean style attributes
        let styleNodes = (try? root.nodes(forXPath: ".//*[@style]")) ?? []
        for node in styleNodes {
            if let element = node as? XMLElement,
               let styleAttribute = element.attribute(forName: "style"),
               let oldValue = styleAttribute.stringValue {
                let newValue = cleanStyle(oldValue)
                styleAttribute.stringValue = newValue
            }
        }

        // Clean style elements
        let styleElements = (try? root.nodes(forXPath: ".//style")) ?? []
        for node in styleElements {
            if let stringValue = node.stringValue {
                node.stringValue = cleanStyle(stringValue)
            }
        }
    }

    /// Cleans CSS by removing @import rules, writing out CSS escapes, replacing non-data urls with "none",
    /// and removing image sets.
    private static func cleanStyle(_ css: String) -> String {
        // Decode CSS escapes first
        let decodedCSS = decodeEscapes(css)
        
        // Remove every @import rule
        guard let regex1 = try? NSRegularExpression(pattern: "@import[^;]*;?", options: .caseInsensitive) else {
            return decodedCSS
        }
        var result = regex1.stringByReplacingMatches(in: decodedCSS, range: NSRange(decodedCSS.startIndex..., in: decodedCSS), withTemplate: "")

        // Replace every url(...) that is not data: with none
        guard let regex2 = try? NSRegularExpression(pattern: #"url\(\s*['"]?(?!data:)[^)]*\)"#, options: .caseInsensitive) else {
            return result
        }
        result = regex2.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: "none")

        // Remove image sets
        guard let regex3 = try? NSRegularExpression(pattern: "(?:-webkit-)?image-set\\([^()]*(?:\\([^()]*\\)[^()]*)*\\)", options: .caseInsensitive) else {
            return result
        }
        result = regex3.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: "none")

        return result
    }
    
    /// `css` with each escape written out: a backslash and 1 to 6 hex digits, with one space, tab or line break after them, is that character; a backslash and any other character is that character.
    private static func decodeEscapes(_ css: String) -> String {
        var result = ""
        var rest = Substring(css)
        while let slash = rest.firstIndex(of: "\\") {
            result += rest[..<slash]
            rest = rest[rest.index(after: slash)...]
            let digits = rest.prefix(6).prefix { $0.isHexDigit }
            if !digits.isEmpty {
                if let code = UInt32(digits, radix: 16), let scalar = Unicode.Scalar(code) {
                    result.unicodeScalars.append(scalar)
                }
                rest = rest.dropFirst(digits.count)
                if let next = rest.first, next == " " || next == "\t" || next == "\n" {
                    rest = rest.dropFirst()
                }
            } else if let next = rest.first {
                result.append(next)
                rest = rest.dropFirst()
            }
        }
        return result + rest
    }
}
