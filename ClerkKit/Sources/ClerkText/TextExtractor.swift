import Foundation

// Scaffold of CLERK-002-T01. The developer replaces the body of `extract(fileAt:)`.

/// Where the text of a page comes from. CLERK-002 feature, entity `page_text`.
public enum TextSource: String, Equatable, Sendable {
    case embedded
    case ocr
    case blank
    case none
}

/// The text of one page of a PDF.
public struct PageText: Equatable, Sendable {

    /// The page number. The first page is 1.
    public let pageNumber: Int

    /// The page text, or nil when the page has no text.
    public let text: String?

    /// Where the text comes from.
    public let textSource: TextSource

    public init(pageNumber: Int, text: String?, textSource: TextSource) {
        self.pageNumber = pageNumber
        self.text = text
        self.textSource = textSource
    }
}

/// The result of the embedded text extraction of one PDF.
public enum ExtractionResult: Equatable, Sendable {
    case pages([PageText])
    case unreadable
    case passwordProtected
}

/// Reads the embedded text of each page of a PDF with PDFKit.
public struct TextExtractor: Sendable {

    public init() {}

    /// Returns the text of each page, or the reason that the PDF has no text.
    public func extract(fileAt url: URL) -> ExtractionResult {
        .pages([])
    }
}
