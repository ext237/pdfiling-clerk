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
    /// It writes no file, it never changes the PDF, and the page text goes only to the caller. CLERK-002-R08, R09, R10, R25.
    public func prepare(fileAt url: URL, ocrPageLimit: Int, firstPages: Int) async -> TextPreparationResult {
        let result = await triage.triage(fileAt: url, ocrPageLimit: ocrPageLimit)
        
        switch result {
        case .unreadable:
            return .unreadable
        case .passwordProtected:
            return .passwordProtected
        case .tooManyOcrPages:
            return .tooManyOcrPages
        case .pages(let pages):
            let numbers = TextSample.pages(count: pages.count, firstPages: firstPages, workable: true)
            let sample = numbers.compactMap { number in pages.first { $0.pageNumber == number } }
            return .textReady(pages: pages, sample: sample)
        }
    }
}
