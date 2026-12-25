import CoreGraphics
import Foundation
import Vision

/// One line of text that OCR found, and where. CLERK-014-R05.
public struct RecognizedLine: Equatable, Sendable {
    /// The text of the line.
    public let text: String
    /// Where the line is, as parts of the image from 0 to 1, with the origin at the bottom left.
    public let box: CGRect

    /// Makes a line.
    public init(text: String, box: CGRect) {
        self.text = text
        self.box = box
    }
}

/// Reads the lines of text in an image, with their places. CLERK-014-R05.
public protocol PageLineRecognizer: Sendable {
    /// Returns the lines that OCR finds in `image`, top to bottom. Throws when OCR fails.
    func recognizeLines(in image: CGImage) throws -> [RecognizedLine]
}

/// Reads lines with Vision OCR, on the Mac, with no network.
public struct VisionLineRecognizer: PageLineRecognizer {
    /// Makes a recognizer. It keeps no state.
    public init() {}

    /// Returns the lines that Vision finds in `image`.
    public func recognizeLines(in image: CGImage) throws -> [RecognizedLine] {
        let request = VNRecognizeTextRequest { (request, error) in
            // Handle results or error
        }
        
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        try handler.perform([request])
        
        var lines: [RecognizedLine] = []
        
        for observation in request.results ?? [] {
            guard let text = observation.topCandidates(1).first?.string,
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                continue
            }
            
            lines.append(RecognizedLine(text: text, box: observation.boundingBox))
        }
        
        // Sort from top to bottom: higher maxY comes first; when same maxY, lower minX comes first
        lines.sort { (line1, line2) in
            if line1.box.maxY != line2.box.maxY {
                return line1.box.maxY > line2.box.maxY
            } else {
                return line1.box.minX < line2.box.minX
            }
        }
        
        return lines
    }
}
