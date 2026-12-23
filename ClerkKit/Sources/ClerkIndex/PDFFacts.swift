import CryptoKit
import Foundation
import PDFKit

/// What the index reads from one PDF file. It never changes the file.
public struct PDFFacts: Equatable, Sendable {
    /// The key of the app data in the PDF document attributes. CLERK-005-R13.
    public static let appDataKey = "PDFilingClerk"

    /// 0 when the PDF does not open, else the page count.
    public let pageCount: Int
    /// The embedded keywords, split at `,` and `;`, trimmed, with no empty one.
    public let keywords: [String]
    /// The app data, when the app wrote it.
    public let appData: ClerkAppData?

    /// Makes facts.
    public init(pageCount: Int, keywords: [String], appData: ClerkAppData?) {
        self.pageCount = pageCount
        self.keywords = keywords
        self.appData = appData
    }

    /// Reads the facts of the PDF at `url`. A PDF that does not open, or is locked, gives 0 pages and nothing else.
    public static func read(_ url: URL) -> PDFFacts {
        guard let document = PDFDocument(url: url), !document.isLocked else {
            return PDFFacts(pageCount: 0, keywords: [], appData: nil)
        }
        let attributes = document.documentAttributes ?? [:]
        let keywords = splitKeywords(attributes[PDFDocumentAttribute.keywordsAttribute])
        var appData: ClerkAppData?
        if let json = attributes[appDataKey] as? String {
            appData = try? JSONDecoder().decode(ClerkAppData.self, from: Data(json.utf8))
        }
        return PDFFacts(pageCount: document.pageCount, keywords: keywords, appData: appData)
    }

    /// Splits a keywords attribute, a string or a list of strings, at `,` and `;`.
    public static func splitKeywords(_ value: Any?) -> [String] {
        let parts: [String]
        if let list = value as? [String] {
            parts = list
        } else if let text = value as? String {
            parts = [text]
        } else {
            parts = []
        }
        return parts
            .flatMap { $0.split(whereSeparator: { $0 == "," || $0 == ";" }) }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    /// The SHA-256 of the file at `url` as lowercase hex, or nil when it cannot be read.
    public static func sha256(of url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else {
            return nil
        }
        defer { try? handle.close() }
        var hasher = SHA256()
        do {
            // `read(upToCount:)` gives nil or empty data at the end of the file, and throws on a read error.
            while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty {
                hasher.update(data: chunk)
            }
        } catch {
            return nil
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
