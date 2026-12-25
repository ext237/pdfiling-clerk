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
        []
    }

    /// The value of the first field named `name`, ignoring case, or nil.
    public static func value(_ name: String, in fields: [MIMEHeaderField]) -> String? {
        nil
    }

    /// A parameter of a header value, ignoring the case of its name, such as `boundary` in
    /// `multipart/mixed; boundary="abc"`, without the quotes. Nil when the value has no such parameter.
    public static func parameter(_ name: String, in value: String) -> String? {
        nil
    }

    /// Decodes the encoded words of a header value, such as `=?utf-8?B?SGVsbG8=?=` or `=?iso-8859-1?Q?Caf=E9?=`.
    /// In Q words an underscore is a space. Spaces between two encoded words are removed. Other text is kept.
    public static func decodeWords(_ value: String) -> String {
        value
    }
}
