import Foundation

/// The result of the text preparation of one PDF.
public enum TextPreparationResult: Equatable, Sendable {
    /// Every page in page order, and the sample pages in sample order.
    case textReady(pages: [PageText], sample: [PageText])
    /// PDFKit cannot open the PDF, or no page has text after OCR.
    case unreadable
    /// The PDF needs a password to open.
    case passwordProtected
    /// More pages need OCR than the OCR page limit. No OCR ran.
    case tooManyOcrPages
}

/// Prepares the page texts and the text sample of one PDF.
public struct TextPreparation: Sendable {
    /// The page triage that reads each page.
    public let triage: PageTriage

    /// Makes a preparation that uses `triage`.
    public init(triage: PageTriage = PageTriage()) {
        self.triage = triage
    }

    /// Returns the page texts and the text sample of the PDF at `url`, or the triage outcome.
    public func prepare(fileAt url: URL, ocrPageLimit: Int, firstPages: Int) async -> TextPreparationResult {
        .unreadable
    }
}
