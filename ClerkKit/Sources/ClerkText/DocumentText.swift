import AppKit
import Foundation

/// Reads a text document as styled text. CLERK-015-R05, R07.
@MainActor
public enum DocumentText {
    /// The styled text of the document at `url`, by its extension, ignoring case: `doc`, `docx`, `rtf`, `odt`,
    /// `txt`, `html` or `htm`. HTML is cleaned with `HTMLCleaner` before it is read. Plain text is read as UTF-8,
    /// or else in the encoding macOS finds, in the system font at 12 points. Nil when the file cannot be read
    /// or has another extension.
    public static func read(_ url: URL) -> NSAttributedString? {
        switch url.pathExtension.lowercased() {
        case "txt":
            return readPlainText(url)
        case "html", "htm":
            return readHtmlText(url)
        case "docx":
            return readOfficeDocument(url, documentType: .officeOpenXML)
        case "doc":
            return readOfficeDocument(url, documentType: .docFormat)
        case "rtfd":
            return readOfficeDocument(url, documentType: .rtfd)
        case "webarchive":
            return readWebArchive(url)
        case "rtf":
            return readOfficeDocument(url, documentType: .rtf)
        case "odt":
            return readOfficeDocument(url, documentType: .openDocument)
        default:
            return nil
        }
    }

    /// The text of the file: UTF-8, or else the encoding macOS finds, or else ISO Latin 1.
    private static func textContents(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        if let text = String(data: data, encoding: .utf8) { return text }
        var used: UInt = 0
        if let text = try? NSString(contentsOf: url, usedEncoding: &used) { return text as String }
        return String(data: data, encoding: .isoLatin1)
    }

    /// A plain text file in the system font at 12 points.
    private static func readPlainText(_ url: URL) -> NSAttributedString? {
        guard let text = textContents(url) else { return nil }
        return NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 12)])
    }

    /// An HTML file, cleaned of everything that loads from outside before it is read. CLERK-015-R07.
    private static func readHtmlText(_ url: URL) -> NSAttributedString? {
        guard let html = textContents(url) else { return nil }
        return htmlText(html)
    }

    /// A web archive, drawn from its own page and saved pictures only, never by a web view. CLERK-015-R10.
    private static func readWebArchive(_ url: URL) -> NSAttributedString? {
        guard let data = try? Data(contentsOf: url), let archive = WebArchive.read(data) else { return nil }
        return htmlText(WebArchive.inlined(archive))
    }

    /// `html` cleaned of everything that loads from outside, then read as styled text. CLERK-015-R07.
    private static func htmlText(_ html: String) -> NSAttributedString? {
        let clean = HTMLCleaner.clean(html)
        return try? NSAttributedString(
            data: Data(clean.utf8),
            options: [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue,
            ],
            documentAttributes: nil)
    }

    /// A Word, RTF or OpenDocument file.
    private static func readOfficeDocument(_ url: URL, documentType: NSAttributedString.DocumentType) -> NSAttributedString? {
        try? NSAttributedString(url: url, options: [.documentType: documentType], documentAttributes: nil)
    }
}
