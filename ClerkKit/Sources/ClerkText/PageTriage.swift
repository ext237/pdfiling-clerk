import CoreGraphics
import Foundation
import PDFKit

// Stub of CLERK-002-T02, added by the task author. The developer replaces each body.

/// Reads the text in the image of one page. CLERK-002-R03.
public protocol PageTextRecognizer: Sendable {
    /// Returns the text that OCR finds in `image`. Throws when OCR fails.
    func recognizeText(in image: CGImage) throws -> String
}

/// Reads page text with Vision OCR, on the Mac, with no network.
public struct VisionTextRecognizer: PageTextRecognizer {
    /// Makes a recognizer. It keeps no state.
    public init() {}

    /// Returns the text that Vision finds in `image`, one line for each text line.
    public func recognizeText(in image: CGImage) throws -> String {
        ""
    }
}

/// The result of the page triage of one PDF.
public enum PageTriageResult: Equatable, Sendable {
    /// One entry for each page, in page order.
    case pages([PageText])
    /// PDFKit cannot open the PDF, or no page has text after OCR.
    case unreadable
    /// The PDF needs a password to open.
    case passwordProtected
    /// More pages need OCR than the OCR page limit. No OCR ran.
    case tooManyOcrPages
}

/// Gives each page of a PDF its embedded text, `blank`, or OCR text. CLERK-002-R03, R06, R07, R22, R23.
public struct PageTriage: Sendable {
    /// The OCR of the triage. Tests give a fake.
    public let recognizer: any PageTextRecognizer

    /// Makes a triage that uses `recognizer` for OCR.
    public init(recognizer: any PageTextRecognizer = VisionTextRecognizer()) {
        self.recognizer = recognizer
    }

    /// Returns the text of each page, or the reason that the PDF has no text.
    public func triage(fileAt url: URL, ocrPageLimit: Int) async -> PageTriageResult {
        .unreadable
    }
}
