import Foundation
import PDFKit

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

    /// Makes the text entry of one page.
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

    /// Makes an extractor. It keeps no state.
    public init() {}

    /// Returns the text of each page, or the reason that the PDF has no text.
    /// The function reads the file only, and never throws. Each mode calls the same function.
    public func extract(fileAt url: URL) -> ExtractionResult {
        let document: PDFDocument
        switch openReadable(url) {
        case .document(let opened):
            document = opened
        case .rejected(let result):
            return result
        }

        // Read the text of each page, in page order.
        let pages = (0..<document.pageCount).map { index in
            pageText(document.page(at: index)?.string ?? "", pageNumber: index + 1)
        }
        return .pages(pages)
    }

    /// The outcome of the open decision: a document to read, or the result to return.
    private enum OpenOutcome {
        case document(PDFDocument)
        case rejected(ExtractionResult)
    }

    /// Decides if the untrusted file goes further: it must open, need no password, and have pages.
    private func openReadable(_ url: URL) -> OpenOutcome {
        guard let document = PDFDocument(url: url) else {
            return .rejected(.unreadable)
        }
        if document.isLocked {
            return .rejected(.passwordProtected)
        }
        if document.pageCount == 0 {
            return .rejected(.unreadable)
        }
        return .document(document)
    }

    /// Makes the entry of one page. Text with only white space counts as no text.
    private func pageText(_ string: String, pageNumber: Int) -> PageText {
        let hasText = string.unicodeScalars.contains {
            !CharacterSet.whitespacesAndNewlines.contains($0)
        }
        if hasText {
            return PageText(pageNumber: pageNumber, text: string, textSource: .embedded)
        }
        return PageText(pageNumber: pageNumber, text: nil, textSource: .none)
    }
}
