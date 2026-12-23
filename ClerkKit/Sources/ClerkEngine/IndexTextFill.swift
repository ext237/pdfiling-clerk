import ClerkIndex
import ClerkText
import Foundation

/// Reads the page text of archived PDFs that have none, one PDF at a time, with the OCR limit. CLERK-005-R25.
public struct IndexTextFill: Sendable {
    /// The archive index.
    public let index: ArchiveIndex
    /// Reads the pages.
    public let triage: PageTriage

    /// Makes a text fill.
    public init(index: ArchiveIndex, triage: PageTriage = PageTriage()) {
        self.index = index
        self.triage = triage
    }

    /// Reads the text of the oldest entry with no text of the first profile that has one.
    /// A PDF that does not open, or needs more OCR than the limit, gets no text and is not read again.
    /// Returns false when no entry needs text, or the index cannot be written.
    public func fillOne(profiles: [RunProfile]) async -> Bool {
        for profile in profiles {
            let profileID = profile.scan.profileID
            guard let entry = (try? index.entriesWithoutText(profileID: profileID))?.first else {
                continue
            }
            let url = profile.pipeline.archiveRoot.appendingPathComponent(entry.archivePath)
            var texts: [String] = []
            if case .pages(let pages) = await triage.triage(fileAt: url, ocrPageLimit: profile.pipeline.ocrPageLimit) {
                texts = pages.map { $0.text ?? "" }
            }
            do {
                try index.setPageTexts(texts, profileID: profileID, path: entry.archivePath)
            } catch {
                return false
            }
            return true
        }
        return false
    }
}
