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
        ""
    }

    /// Reads a part from its bytes: the header block up to the first empty line, then the body. A
    /// `multipart/*` part is split at the lines `--boundary`, up to `--boundary--`, and each piece is read as a
    /// part. Text before the first boundary and after the last is skipped.
    public static func parse(_ data: Data) -> MIMEPart {
        MIMEPart(headers: [], body: data, parts: [])
    }
}
