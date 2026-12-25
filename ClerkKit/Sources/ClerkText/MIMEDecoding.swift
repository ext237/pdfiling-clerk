import Foundation

/// Decodes the bodies and character sets of email parts. CLERK-015-R06.
public enum MIMEDecoding {
    /// Returns `body` decoded with its Content-Transfer-Encoding, ignoring case: `base64` (whitespace and line
    /// breaks ignored) or `quoted-printable` (soft line breaks removed, `=XX` turned into bytes). Any other
    /// encoding, or nil, returns `body` as it is.
    public static func decode(_ body: Data, transferEncoding: String?) -> Data {
        guard let encoding = transferEncoding else {
            return body
        }
        
        let lowercasedEncoding = encoding.lowercased().trimmingCharacters(in: .whitespaces)
        
        switch lowercasedEncoding {
        case "base64":
            return Data(base64Encoded: body, options: .ignoreUnknownCharacters) ?? body
        case "quoted-printable":
            return decodeQuotedPrintable(body)
        default:
            return body
        }
    }

    /// Returns `data` as text in `charset`, an IANA name such as `utf-8` or `iso-8859-1`, ignoring case.
    /// Nil or an unknown name means UTF-8. When the bytes are not valid in the character set, ISO Latin 1 is used.
    public static func string(_ data: Data, charset: String?) -> String {
        let encoding: String.Encoding
        
        if let charset {
            // Convert charset to CFString and then to encoding
            let cfEncoding = CFStringConvertIANACharSetNameToEncoding(charset as CFString)
            
            if cfEncoding == kCFStringEncodingInvalidId {
                encoding = .utf8
            } else {
                let nsEncoding = CFStringConvertEncodingToNSStringEncoding(cfEncoding)
                encoding = String.Encoding(rawValue: nsEncoding)
            }
        } else {
            encoding = .utf8
        }
        
        if let string = String(data: data, encoding: encoding) {
            return string
        } else {
            // Fallback to ISO Latin 1 if the data is not valid in the specified encoding
            return String(data: data, encoding: .isoLatin1) ?? ""
        }
    }
    
    private static func decodeQuotedPrintable(_ body: Data) -> Data {
        // Convert to bytes for processing
        let bytes = [UInt8](body)
        
        var resultBytes: [UInt8] = []
        var index = 0
        
        while index < bytes.count {
            if bytes[index] == UInt8(ascii: "=") && index + 2 < bytes.count {
                // Check if the next two characters are hexadecimal digits
                let hex1 = bytes[index + 1]
                let hex2 = bytes[index + 2]
                
                // Validate that both characters are valid hexadecimal digits
                if isHexDigit(hex1) && isHexDigit(hex2) {
                    // Convert the two hex digits to a byte value
                    let byteValue = (hexDigitValue(hex1) << 4) | hexDigitValue(hex2)
                    resultBytes.append(byteValue)
                    index += 3 // Skip the =XX sequence
                    continue
                }
            }
            
            // Handle soft line breaks (equals sign followed by CRLF or LF)
            if bytes[index] == UInt8(ascii: "=") && index + 1 < bytes.count {
                let nextByte = bytes[index + 1]
                if nextByte == UInt8(ascii: "\n") {
                    index += 2
                    continue
                }
                if nextByte == UInt8(ascii: "\r") {
                    // "=" then CRLF: skip all three bytes
                    let crlf = index + 2 < bytes.count && bytes[index + 2] == UInt8(ascii: "\n")
                    index += crlf ? 3 : 2
                    continue
                }
            }
            
            // Regular byte, add it to result
            resultBytes.append(bytes[index])
            index += 1
        }
        
        return Data(resultBytes)
    }
    
    private static func isHexDigit(_ digit: UInt8) -> Bool {
        return (digit >= UInt8(ascii: "0") && digit <= UInt8(ascii: "9")) ||
               (digit >= UInt8(ascii: "A") && digit <= UInt8(ascii: "F")) ||
               (digit >= UInt8(ascii: "a") && digit <= UInt8(ascii: "f"))
    }
    
    private static func hexDigitValue(_ digit: UInt8) -> UInt8 {
        if digit >= UInt8(ascii: "0") && digit <= UInt8(ascii: "9") {
            return digit - UInt8(ascii: "0")
        } else if digit >= UInt8(ascii: "A") && digit <= UInt8(ascii: "F") {
            return digit - UInt8(ascii: "A") + 10
        } else if digit >= UInt8(ascii: "a") && digit <= UInt8(ascii: "f") {
            return digit - UInt8(ascii: "a") + 10
        }
        return 0
    }
}
