import AppKit
import Foundation

/// Lays out a saved email as styled text for its PDF. CLERK-015-R06, R07.
@MainActor
public enum EmailText {
    /// The text of the email's PDF:
    /// - A header block: one line each for "From:", "To:", "Cc:" (only when not empty), "Date:" and "Subject:",
    ///   with the label in bold, then an empty line.
    /// - The body: the HTML, with each `cid:<content ID>` replaced by a `data:` address of that picture and
    ///   cleaned with `HTMLCleaner`, read as HTML; or else the plain text in the system font at 12 points.
    /// - When there are attachments: an empty line, "Attachments:" in bold, and one name on each line.
    public static func attributed(_ message: EmailMessage) -> NSAttributedString {
        let bold = NSFont.boldSystemFont(ofSize: 12)
        let plain = NSFont.systemFont(ofSize: 12)

        let attributedString = NSMutableAttributedString()

        // Header lines
        appendHeaderLine(to: attributedString, label: "From:", value: message.from, font: bold, plainFont: plain)
        appendHeaderLine(to: attributedString, label: "To:", value: message.to, font: bold, plainFont: plain)

        if !message.cc.isEmpty {
            appendHeaderLine(to: attributedString, label: "Cc:", value: message.cc, font: bold, plainFont: plain)
        }

        appendHeaderLine(to: attributedString, label: "Date:", value: message.date, font: bold, plainFont: plain)
        appendHeaderLine(to: attributedString, label: "Subject:", value: message.subject, font: bold, plainFont: plain)

        // Add a blank line after header
        attributedString.append(NSAttributedString(string: "\n", attributes: [.font: plain]))

        // Body
        if let html = message.html {
            appendHTMLBody(to: attributedString, html: html, pictures: message.pictures, plainFont: plain)
        } else if let text = message.text {
            attributedString.append(NSAttributedString(string: text, attributes: [.font: plain]))
        }

        // Attachments
        if !message.attachments.isEmpty {
            // Add a newline if the last character is not a newline
            if attributedString.length > 0,
               let lastChar = attributedString.string.last,
               lastChar != "\n" {
                attributedString.append(NSAttributedString(string: "\n", attributes: [.font: plain]))
            }

            attributedString.append(NSAttributedString(string: "\n", attributes: [.font: plain]))
            attributedString.append(NSAttributedString(string: "Attachments:", attributes: [.font: bold]))

            for name in message.attachments {
                attributedString.append(NSAttributedString(string: "\n\(name)", attributes: [.font: plain]))
            }
        }

        return attributedString
    }

    /// Appends one header line: the label in `font`, then the value in `plainFont`.
    private static func appendHeaderLine(
        to string: NSMutableAttributedString, label: String, value: String, font: NSFont, plainFont: NSFont
    ) {
        string.append(NSAttributedString(string: label, attributes: [.font: font]))
        string.append(NSAttributedString(string: " \(value)\n", attributes: [.font: plainFont]))
    }

    /// Appends the HTML body with its inline pictures, cleaned of everything that loads from outside.
    private static func appendHTMLBody(
        to string: NSMutableAttributedString, html: String, pictures: [InlinePicture], plainFont: NSFont
    ) {
        var cleanHTML = html

        // Replace cid references with data URLs
        for picture in pictures {
            let cidPattern = "cid:\(picture.contentID)"
            let dataURL = "data:\(picture.mimeType);base64,\(picture.data.base64EncodedString())"
            cleanHTML = cleanHTML.replacingOccurrences(of: cidPattern, with: dataURL)
        }

        // Clean the HTML
        cleanHTML = HTMLCleaner.clean(cleanHTML)

        // Convert to attributed string
        if let htmlData = cleanHTML.data(using: .utf8),
           let attributedString = try? NSAttributedString(
            data: htmlData,
            options: [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue
            ],
            documentAttributes: nil
        ) {
            string.append(attributedString)
        } else {
            // Fallback to plain text if HTML conversion fails
            string.append(NSAttributedString(string: cleanHTML, attributes: [.font: plainFont]))
        }
    }
}
