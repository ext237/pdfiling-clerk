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
        let root = MIMEPart.parse(data)
        
        // Return nil when From and Subject headers are both missing
        guard 
            MIMEHeaders.value("From", in: root.headers) != nil || 
            MIMEHeaders.value("Subject", in: root.headers) != nil 
        else {
            return nil
        }
        
        let from = MIMEHeaders.decodeWords(MIMEHeaders.value("From", in: root.headers) ?? "")
        let to = MIMEHeaders.decodeWords(MIMEHeaders.value("To", in: root.headers) ?? "")
        let cc = MIMEHeaders.decodeWords(MIMEHeaders.value("Cc", in: root.headers) ?? "")
        let date = MIMEHeaders.value("Date", in: root.headers) ?? ""
        let subject = MIMEHeaders.decodeWords(MIMEHeaders.value("Subject", in: root.headers) ?? "")
        
        var html: String? = nil
        var text: String? = nil
        var pictures: [InlinePicture] = []
        var attachments: [String] = []
        
        // Collect leaf parts - either from root.parts or the root itself if it's a leaf
        let leafParts = collectLeafParts(root.parts.isEmpty ? [root] : root.parts)
        
        for leaf in leafParts {
            let disposition = MIMEHeaders.value("Content-Disposition", in: leaf.headers) ?? ""
            let typeValue = MIMEHeaders.value("Content-Type", in: leaf.headers) ?? ""
            let contentID = MIMEHeaders.value("Content-ID", in: leaf.headers)?.trimmingCharacters(in: CharacterSet(charactersIn: "<>")) ?? ""
            
            // Determine file name
            let fileName = MIMEHeaders.parameter("filename", in: disposition) ??
                MIMEHeaders.parameter("name", in: typeValue)
            
            // Check if it's an attachment
            let isAttachment = disposition.lowercased().starts(with: "attachment") ||
                (fileName != nil && contentID.isEmpty)
            
            if isAttachment {
                let name = fileName.map { MIMEHeaders.decodeWords($0) } ?? "Unnamed attachment"
                attachments.append(name)
            } else if leaf.contentType.starts(with: "image/") && !contentID.isEmpty {
                // It's an inline picture
                pictures.append(InlinePicture(contentID: contentID, mimeType: leaf.contentType, data: leaf.body))
            } else if leaf.contentType == "text/html" && html == nil {
                // First HTML part that is not an attachment
                html = MIMEDecoding.string(leaf.body, charset: MIMEHeaders.parameter("charset", in: typeValue))
            } else if leaf.contentType == "text/plain" && text == nil {
                // First plain text part that is not an attachment
                text = MIMEDecoding.string(leaf.body, charset: MIMEHeaders.parameter("charset", in: typeValue))
            }
        }
        
        return EmailMessage(
            from: from,
            to: to,
            cc: cc,
            date: date,
            subject: subject,
            html: html,
            text: text,
            pictures: pictures,
            attachments: attachments
        )
    }
    
    /// Collects all leaf parts (parts with no children) in depth-first order.
    private static func collectLeafParts(_ parts: [MIMEPart]) -> [MIMEPart] {
        var result: [MIMEPart] = []
        
        for part in parts {
            if part.parts.isEmpty {
                result.append(part)
            } else {
                result.append(contentsOf: collectLeafParts(part.parts))
            }
        }
        
        return result
    }
}
