import Foundation

/// The parts of a saved email that its PDF shows. CLERK-015-R06.
public struct EmailMessage: Sendable {
    /// The From header, decoded. Empty when missing.
    public let from: String
    /// The To header, decoded. Empty when missing.
    public let to: String
    /// The Cc header, decoded. Empty when missing.
    public let cc: String
    /// The Date header, as written. Empty when missing.
    public let date: String
    /// The Subject header, decoded. Empty when missing.
    public let subject: String
    /// The first `text/html` part that is not an attachment, as text in its character set.
    public let html: String?
    /// The first `text/plain` part that is not an attachment, as text in its character set.
    public let text: String?
    /// The `image/*` parts that have a Content-ID, in order.
    public let pictures: [InlinePicture]
    /// The file names of the attachments, decoded, in order.
    public let attachments: [String]

    /// Makes a message.
    public init(
        from: String, to: String, cc: String, date: String, subject: String, html: String?, text: String?,
        pictures: [InlinePicture], attachments: [String]
    ) {
        self.from = from
        self.to = to
        self.cc = cc
        self.date = date
        self.subject = subject
        self.html = html
        self.text = text
        self.pictures = pictures
        self.attachments = attachments
    }

    /// Reads a saved email (`.eml`). Nil when the bytes have neither a From nor a Subject header.
    ///
    /// A part is an attachment when its Content-Disposition is `attachment`, or when it has a file name
    /// (the `filename` parameter of Content-Disposition or the `name` parameter of Content-Type) and no
    /// Content-ID. An attachment's name is that file name, or "Unnamed attachment".
    public static func read(_ data: Data) -> EmailMessage? {
        nil
    }
}
