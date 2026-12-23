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

/// The index work of a run while no PDF waits: one refresh of each archive after PDFs were filed, then the text
/// of archived PDFs, one at a time. A refresh no longer runs before each PDF (the duplicate check was removed).
public final class IndexIdleWork: @unchecked Sendable {
    private let lock = NSLock()
    private var needsRefresh = true
    private let index: ArchiveIndex
    private let fill: IndexTextFill

    /// Makes the idle work of `index`.
    public init(index: ArchiveIndex, triage: PageTriage = PageTriage()) {
        self.index = index
        self.fill = IndexTextFill(index: index, triage: triage)
    }

    /// Asks for a refresh at the next idle time, as after a PDF was filed.
    public func markChanged() {
        lock.withLock { needsRefresh = true }
    }

    /// Does one job. Returns false when there is nothing to do.
    public func runOne(profiles: [RunProfile]) async -> Bool {
        let refresh = lock.withLock {
            let value = needsRefresh
            needsRefresh = false
            return value
        }
        if refresh {
            for profile in profiles {
                _ = try? IndexRefresh.refresh(
                    index, profileID: profile.scan.profileID, archiveRoot: profile.pipeline.archiveRoot,
                    skipping: [profile.pipeline.ingestFolder])
            }
            return true
        }
        return await fill.fillOne(profiles: profiles)
    }
}
