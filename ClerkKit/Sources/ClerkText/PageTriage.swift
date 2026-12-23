import CoreGraphics
import Foundation
import PDFKit
import Vision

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
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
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
        await Task.detached { Self.triageOffMain(url, ocrPageLimit, recognizer) }.value
    }

    private static func triageOffMain(_ url: URL, _ ocrPageLimit: Int, _ recognizer: any PageTextRecognizer) -> PageTriageResult {
        let extraction = TextExtractor().extract(fileAt: url)

        switch extraction {
        case .unreadable:
            return .unreadable
        case .passwordProtected:
            return .passwordProtected
        case .pages(let pageTexts):
            // Open the PDF document to get pages for rendering
            guard let document = PDFDocument(url: url) else {
                return .unreadable
            }

            var resultPages: [PageText] = []
            var ocrCount = 0

            // First pass: determine which pages need OCR and count them
            for pageText in pageTexts {
                let pageNumber = pageText.pageNumber
                // If page is nil, treat as needing OCR with .none text
                guard let page = document.page(at: pageNumber - 1) else {
                    ocrCount += 1
                    resultPages.append(PageText(pageNumber: pageNumber, text: nil, textSource: .none))
                    continue
                }

                // If the page has embedded text and it's not broken, keep it
                if pageText.textSource == .embedded, let text = pageText.text, !BrokenTextCheck.isBroken(text) {
                    resultPages.append(pageText)
                } else if BlankPageCheck.isBlank(page) {
                    // If page is blank, mark as blank
                    resultPages.append(PageText(pageNumber: pageNumber, text: nil, textSource: .blank))
                } else {
                    // Otherwise, this page needs OCR (either broken text or not blank)
                    ocrCount += 1
                    resultPages.append(PageText(pageNumber: pageNumber, text: nil, textSource: .none))
                }
            }

            // Check if we exceed the OCR limit
            if ocrCount > ocrPageLimit {
                return .tooManyOcrPages
            }

            // Second pass: perform OCR on pages that need it
            for index in resultPages.indices {
                let pageText = resultPages[index]

                // Only process pages that need OCR (have .none textSource)
                if pageText.textSource == .none {
                    let pageNumber = pageText.pageNumber
                    // Render and OCR the page in its own pool, so each page image is freed before the next.
                    // A missing page, a page with no image, or a failed OCR gives no text.
                    let ocrText: String? = autoreleasepool {
                        guard let page = document.page(at: pageNumber - 1), let image = render(page) else {
                            return nil
                        }
                        return try? recognizer.recognizeText(in: image)
                    }
                    let trimmed = ocrText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    resultPages[index] = trimmed.isEmpty
                        ? PageText(pageNumber: pageNumber, text: nil, textSource: .none)
                        : PageText(pageNumber: pageNumber, text: ocrText, textSource: .ocr)
                }
            }

            // Check if we have any meaningful text (embedded or OCR)
            let hasMeaningfulText = resultPages.contains { page in
                switch page.textSource {
                case .embedded, .ocr:
                    return !(page.text ?? "").isEmpty
                default:
                    return false
                }
            }

            // If no meaningful text found, return unreadable
            if !hasMeaningfulText {
                return .unreadable
            }

            return .pages(resultPages)
        }
    }

    /// The pages of the second read: the first 2 and the last 2, in order, with no repeat. PROJECT.md, milestone 3 to-do.
    public static func secondReadPages(pageCount: Int) -> [Int] {
        guard pageCount > 0 else { return [] }
        
        var result = Set<Int>()
        
        // Add first two pages
        for pageNum in 1...min(2, pageCount) {
            result.insert(pageNum)
        }
        
        // Add last two pages
        for pageNum in max(1, pageCount - 1)...pageCount {
            result.insert(pageNum)
        }
        
        // Convert back to array and sort
        return Array(result).sorted()
    }

    /// Reads each page of `pageNumbers` that the PDF has with OCR, also a page with embedded text.
    /// Returns the pages that gave text, in the order of `pageNumbers`. A PDF that does not open gives none.
    public func recognize(fileAt url: URL, pageNumbers: [Int]) async -> [PageText] {
        await Task.detached { Self.recognizeOffMain(url, pageNumbers, recognizer) }.value
    }
    
    private static func recognizeOffMain(_ url: URL, _ pageNumbers: [Int], _ recognizer: any PageTextRecognizer) -> [PageText] {
        guard let document = PDFDocument(url: url), !document.isLocked else {
            return []
        }
        
        var result: [PageText] = []
        
        for pageNumber in pageNumbers {
            // Skip if this page number is out of range
            guard pageNumber >= 1, pageNumber <= document.pageCount else {
                continue
            }
            
            // Get the page
            guard let page = document.page(at: pageNumber - 1) else {
                continue
            }
            
            // Render and OCR the page in its own pool
            let text: String? = autoreleasepool {
                guard let image = render(page) else {
                    return nil
                }
                return try? recognizer.recognizeText(in: image)
            }
            
            // Trim the text and add to results if not empty
            let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !trimmed.isEmpty {
                result.append(PageText(pageNumber: pageNumber, text: text, textSource: .ocr))
            }
        }
        
        return result
    }

    private static func render(_ page: PDFPage) -> CGImage? {
        let box = page.bounds(for: .mediaBox)
        // A damaged PDF can have an empty or invalid page box: there is nothing to render.
        guard box.width.isFinite, box.height.isFinite, box.width > 0, box.height > 0 else {
            return nil
        }
        let scale = 2000 / max(box.width, box.height)
        let width = Int((box.width * scale).rounded())
        let height = Int((box.height * scale).rounded())

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        context.setFillColor(CGColor.white)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -box.origin.x, y: -box.origin.y)
        page.draw(with: .mediaBox, to: context)

        return context.makeImage()
    }
}
