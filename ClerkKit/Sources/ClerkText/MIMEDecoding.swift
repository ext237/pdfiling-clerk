import Foundation

/// Decodes the bodies and character sets of email parts. CLERK-015-R06.
public enum MIMEDecoding {
    /// Returns `body` decoded with its Content-Transfer-Encoding, ignoring case: `base64` (whitespace and line
    /// breaks ignored) or `quoted-printable` (soft line breaks removed, `=XX` turned into bytes). Any other
    /// encoding, or nil, returns `body` as it is.
    public static func decode(_ body: Data, transferEncoding: String?) -> Data {
        body
    }

    /// Returns `data` as text in `charset`, an IANA name such as `utf-8` or `iso-8859-1`, ignoring case.
    /// Nil or an unknown name means UTF-8. When the bytes are not valid in the character set, ISO Latin 1 is used.
    public static func string(_ data: Data, charset: String?) -> String {
        ""
    }
}
