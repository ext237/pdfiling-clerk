import Foundation

/// One part of an email: its headers, and its decoded body or its child parts. CLERK-015-R06.
public struct MIMEPart: Sendable {
    /// The header fields of the part.
    public let headers: [MIMEHeaderField]
    /// The body, decoded with the Content-Transfer-Encoding. Empty for a multipart part.
    public let body: Data
    /// The child parts of a multipart part, in order. Empty for other parts.
    public let parts: [MIMEPart]

    /// Makes a part.
    public init(headers: [MIMEHeaderField], body: Data, parts: [MIMEPart]) {
        self.headers = headers
        self.body = body
        self.parts = parts
    }

    /// The type and subtype of the Content-Type, in lowercase and with no parameters, such as `text/html`.
    /// `text/plain` when the part has no Content-Type.
    public var contentType: String {
        let contentTypeValue = MIMEHeaders.value("Content-Type", in: headers)
        guard let contentTypeValue = contentTypeValue, !contentTypeValue.isEmpty else {
            return "text/plain"
        }
        // Get the text before the first ';', trimmed and lowercased
        let components = contentTypeValue.split(separator: ";")
        return String(components[0]).trimmingCharacters(in: .whitespaces).lowercased()
    }

    /// Reads a part from its bytes: the header block up to the first empty line, then the body. A
    /// `multipart/*` part is split at the lines `--boundary`, up to `--boundary--`, and each piece is read as a
    /// part. Text before the first boundary and after the last is skipped.
    public static func parse(_ data: Data) -> MIMEPart {
        let text = String(data: data, encoding: .isoLatin1) ?? ""
        
        // Find the end of the header block
        let headerEnd: String.Index
        if let range = text.range(of: "\r\n\r\n") {
            headerEnd = range.upperBound
        } else if let range = text.range(of: "\n\n") {
            headerEnd = range.upperBound
        } else {
            // No header separator found, treat the whole text as headers
            return MIMEPart(headers: [], body: Data(), parts: [])
        }
        
        let headerText = String(text[..<headerEnd])
        let bodyText = String(text[headerEnd...])
        
        let headers = MIMEHeaders.parse(headerText)
        
        // Check if this is a multipart part
        let contentTypeValue = MIMEHeaders.value("Content-Type", in: headers)
        if let contentTypeValue = contentTypeValue, contentTypeValue.hasPrefix("multipart/") {
            if let boundary = MIMEHeaders.parameter("boundary", in: contentTypeValue) {
                return parseMultipart(bodyText, boundary: boundary, headers: headers)
            }
        }
        
        // Regular part - decode the body
        let bodyBytes = bodyText.data(using: .isoLatin1) ?? Data()
        let decodedBody = MIMEDecoding.decode(bodyBytes, transferEncoding: MIMEHeaders.value("Content-Transfer-Encoding", in: headers))
        
        return MIMEPart(headers: headers, body: decodedBody, parts: [])
    }
}

private func parseMultipart(_ bodyText: String, boundary: String, headers: [MIMEHeaderField]) -> MIMEPart {
    // Create the boundary patterns we're looking for
    let boundaryLine = "--" + boundary
    let endBoundaryLine = "--" + boundary + "--"
    
    // Split by lines to process them
    var lines = bodyText.components(separatedBy: .newlines)
    
    // Handle CRLF line endings properly
    if bodyText.contains("\r\n") && !bodyText.contains("\n") {
        lines = bodyText.components(separatedBy: "\r\n")
    }
    
    var children: [MIMEPart] = []
    var currentPiece = ""
    var inPiece = false
    
    for line in lines {
        let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Check if this is a boundary line
        if line.hasPrefix("--") && trimmedLine == boundaryLine {
            if inPiece {
                // End of current piece - parse it
                let pieceBytes = currentPiece.data(using: .isoLatin1) ?? Data()
                children.append(MIMEPart.parse(pieceBytes))
                currentPiece = ""
            }
            inPiece = true
        } else if line.hasPrefix("--") && trimmedLine == endBoundaryLine {
            // This is the end boundary - parse the final piece
            if inPiece {
                let pieceBytes = currentPiece.data(using: .isoLatin1) ?? Data()
                children.append(MIMEPart.parse(pieceBytes))
            }
            break
        } else if inPiece {
            // Add line to current piece
            currentPiece += line + "\n"
        }
    }
    
    return MIMEPart(headers: headers, body: Data(), parts: children)
}
