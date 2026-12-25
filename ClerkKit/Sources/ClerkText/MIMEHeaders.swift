import Foundation

/// One header line of an email or email part.
public struct MIMEHeaderField: Equatable, Sendable {
    /// The name, with its case, such as `Content-Type`.
    public let name: String
    /// The value, with folded lines joined and leading spaces removed, not decoded.
    public let value: String

    /// Makes a field.
    public init(name: String, value: String) {
        self.name = name
        self.value = value
    }
}

/// Reads the header block of an email or email part. CLERK-015-R06.
public enum MIMEHeaders {
    /// Splits a header block into fields, in order. A line that starts with a space or a tab continues the
    /// field before it. Lines with no colon are skipped. Line breaks may be CRLF or LF.
    public static func parse(_ block: String) -> [MIMEHeaderField] {
        var fields: [MIMEHeaderField] = []
        var currentField: MIMEHeaderField?
        
        let lines = block.components(separatedBy: "\n")
        
        for line in lines {
            // Drop a final "\r" from the line if present
            var processedLine = line
            if processedLine.hasSuffix("\r") {
                processedLine = String(processedLine.dropLast())
            }
            
            // If line starts with space or tab, append to previous field's value
            if processedLine.first == " " || processedLine.first == "\t" {
                if let field = currentField {
                    // Remove leading spaces and tabs from the line
                    let trimmedLine = processedLine.trimmingPrefix { $0 == " " || $0 == "\t" }
                    currentField = MIMEHeaderField(name: field.name, value: field.value + " " + trimmedLine)
                }
            } else {
                // If this is a new field (not continuation)
                if let field = currentField {
                    fields.append(field)
                }
                currentField = nil

                // Check if this line contains a colon to start a new field
                if let colonIndex = processedLine.firstIndex(of: ":") {
                    let name = String(processedLine[..<colonIndex]).trimmingCharacters(in: .whitespaces)
                    let value = String(processedLine[processedLine.index(after: colonIndex)...]).trimmingCharacters(in: .whitespaces)
                    
                    currentField = MIMEHeaderField(name: name, value: value)
                }
                // Lines without colon are skipped
            }
        }
        
        // Add the last field if it exists
        if let field = currentField {
            fields.append(field)
        }
        
        return fields
    }

    /// The value of the first field named `name`, ignoring case, or nil.
    public static func value(_ name: String, in fields: [MIMEHeaderField]) -> String? {
        for field in fields {
            if field.name.caseInsensitiveCompare(name) == .orderedSame {
                return field.value
            }
        }
        return nil
    }

    /// A parameter of a header value, ignoring the case of its name, such as `boundary` in
    /// `multipart/mixed; boundary="abc"`, without the quotes. Nil when the value has no such parameter.
    public static func parameter(_ name: String, in value: String) -> String? {
        let parts = value.split(separator: ";")
        
        // Skip the first part (the main value)
        for part in parts.dropFirst() {
            let trimmedPart = part.trimmingCharacters(in: .whitespaces)
            if let equalsIndex = trimmedPart.firstIndex(of: "=") {
                let paramName = String(trimmedPart[..<equalsIndex]).trimmingCharacters(in: .whitespaces)
                let paramValue = String(trimmedPart[trimmedPart.index(after: equalsIndex)...]).trimmingCharacters(in: .whitespaces)
                
                // Check if parameter name matches (case insensitive)
                if paramName.caseInsensitiveCompare(name) == .orderedSame {
                    // Remove surrounding double quotes if present
                    var result = paramValue
                    if result.hasPrefix("\"") && result.hasSuffix("\"") && result.count >= 2 {
                        result = String(result.dropFirst().dropLast())
                    }
                    return result
                }
            }
        }
        
        return nil
    }

    /// Decodes the encoded words of a header value, such as `=?utf-8?B?SGVsbG8=?=` or `=?iso-8859-1?Q?Caf=E9?=`.
    /// In Q words an underscore is a space. Spaces between two encoded words are removed. Other text is kept.
    public static func decodeWords(_ value: String) -> String {
        let pattern = "=\\?([^?]+)\\?([bBqQ])\\?([^?]*)\\?="
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return value }
        
        let nsValue = value as NSString
        let matches = regex.matches(in: value, range: NSRange(location: 0, length: nsValue.length))
        
        if matches.isEmpty {
            return value
        }
        
        var result = ""
        var lastEnd = 0
        var hadMatch = false
        
        for match in matches {
            // Append text before this match
            if match.range.location > lastEnd {
                let range = NSRange(location: lastEnd, length: match.range.location - lastEnd)
                let textBefore = nsValue.substring(with: range)
                
                // Only append if it's not only spaces and tabs (and there was a previous match)
                if !textBefore.trimmingCharacters(in: .whitespaces).isEmpty || !hadMatch {
                    result += textBefore
                }
            }
            
            // Extract the charset, encoding type, and encoded text from the match
            let charset = nsValue.substring(with: match.range(at: 1))
            let encodingType = nsValue.substring(with: match.range(at: 2))
            let encodedText = nsValue.substring(with: match.range(at: 3))
            
            // Decode the word based on encoding type
            var decodedBytes: Data?
            if encodingType.lowercased() == "b" {
                decodedBytes = Data(base64Encoded: encodedText, options: .ignoreUnknownCharacters)
            } else if encodingType.lowercased() == "q" {
                // Replace underscores with spaces
                let quotedPrintableText = encodedText.replacingOccurrences(of: "_", with: " ")
                // Decode quoted-printable
                decodedBytes = MIMEDecoding.decode(Data(quotedPrintableText.utf8), transferEncoding: "quoted-printable")
            }
            
            if let bytes = decodedBytes {
                result += MIMEDecoding.string(bytes, charset: charset)
            } else {
                // If decoding fails, keep the original encoded text
                result += "=?\(charset)?\(encodingType)?\(encodedText)?="
            }
            
            lastEnd = NSMaxRange(match.range)
            hadMatch = true
        }
        
        // Append any remaining text after the last match
        if lastEnd < nsValue.length {
            let range = NSRange(location: lastEnd, length: nsValue.length - lastEnd)
            result += nsValue.substring(with: range)
        }
        
        return result
    }
}
