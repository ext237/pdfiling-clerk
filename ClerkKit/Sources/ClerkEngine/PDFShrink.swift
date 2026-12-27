import ClerkIndex
import ClerkModel
import ClerkText
import Foundation
import PDFKit

/// A PDF that the app made smaller or searchable, ready to publish in place of a copy of the source.
public struct ShrinkResult: Equatable, Sendable {
    /// The new file, in the temporary folder. It holds the tags and the app data with the mark.
    public let file: URL
    /// The byte size of the source.
    public let sizeBefore: Int64
    /// The byte size of the new file.
    public let sizeAfter: Int64

    /// The words at the end of the Filing Log reason. CLERK-014-R13.
    public var reasonSuffix: String {
        let style = ByteCountFormatter()
        style.countStyle = .file
        return "Made smaller: \(style.string(fromByteCount: sizeBefore)) to \(style.string(fromByteCount: sizeAfter))."
    }
}

/// Makes a PDF smaller and its scanned pages searchable, before the staged move. CLERK-014-R04 to R10, R14.
public enum PDFShrink {
    /// What the steps did with `source`: the new file, unchanged, or failed with the Filing Log reason.
    /// The arguments are those of `shrink`. CLERK-014-R09, R14.
    public static func attempt(
        _ source: URL,
        settings: CompressionSettings,
        tags: [String],
        appData: ClerkAppData,
        qpdf: BundledQPDF?,
        recognizer: any PageLineRecognizer = VisionLineRecognizer(),
        timeLimit: TimeInterval = 120
    ) async -> ShrinkOutcome {
        guard settings.changesFiles,
              let sizeBefore = byteSize(source),
              PDFFacts.read(source).appData?.compression == nil,
              let document = PDFDocument(url: source), !PDFTagWriter.isProtected(document) else {
            return .unchanged
        }
        let started = Date()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("clerk-shrink-\(UUID().uuidString)")
        guard (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else {
            return .unchanged
        }
        // Every outcome but a smaller file removes the temporary folder.
        func discard(_ outcome: ShrinkOutcome) -> ShrinkOutcome {
            try? FileManager.default.removeItem(at: folder)
            return outcome
        }
        let originalTexts = pageTexts(document)
        guard let rebuilt = rebuildPages(document, settings: settings, recognizer: recognizer, deadline: started + timeLimit) else {
            return discard(.failed(reason: ShrinkOutcome.timedOut))
        }
        var steps = rebuilt.steps
        let tagged = folder.appendingPathComponent("tagged.pdf")
        var mark = appData
        mark.compression = CompressionMark(
            date: ISO8601DateFormatter().string(from: Date()), steps: [], level: nil, sizeBefore: sizeBefore)
        if settings.lossless, qpdf != nil { steps.append("lossless") }
        mark.compression?.steps = steps
        mark.compression?.level = steps.contains("images") ? settings.level.rawValue : nil
        guard !steps.isEmpty else { return discard(.unchanged) }
        guard document.write(to: tagged), PDFTagWriter.write(tags: tags, appData: mark, to: tagged) else {
            return discard(.failed(reason: ShrinkOutcome.unwritable))
        }
        let final = await lossless(tagged, in: folder, qpdf: settings.lossless ? qpdf : nil,
                                   timeLimit: timeLimit - Date().timeIntervalSince(started))
        // Without a page change, the file is only worth keeping when qpdf rewrote it.
        guard final != tagged || !rebuilt.steps.isEmpty else { return discard(.unchanged) }
        guard let sizeAfter = byteSize(final), checks(final, pageCount: document.pageCount, texts: originalTexts) else {
            return discard(.failed(reason: ShrinkOutcome.failedCheck))
        }
        guard sizeAfter < sizeBefore || steps.contains("searchable") else { return discard(.unchanged) }
        return .smaller(ShrinkResult(file: final, sizeBefore: sizeBefore, sizeAfter: sizeAfter))
    }

    /// The new file for `source`, with `tags` and `appData` written into it, or nil when the source is filed as it is:
    /// no step applies, the PDF is protected or has the mark, a check fails, the file is not smaller, or the steps
    /// take longer than `timeLimit` seconds. `attempt` also gives the reason.
    public static func shrink(
        _ source: URL,
        settings: CompressionSettings,
        tags: [String],
        appData: ClerkAppData,
        qpdf: BundledQPDF?,
        recognizer: any PageLineRecognizer = VisionLineRecognizer(),
        timeLimit: TimeInterval = 120
    ) async -> ShrinkResult? {
        await attempt(
            source, settings: settings, tags: tags, appData: appData, qpdf: qpdf, recognizer: recognizer,
            timeLimit: timeLimit).result
    }

    /// The pages after the image and text steps, and the steps that changed a page. Nil when the time ran out.
    private static func rebuildPages(
        _ document: PDFDocument, settings: CompressionSettings, recognizer: any PageLineRecognizer, deadline: Date
    ) -> (steps: [String], changed: Int)? {
        guard settings.compressImages || settings.grayscale || settings.searchable else { return ([], 0) }
        var steps: Set<String> = []
        var changed = 0
        for index in 0..<document.pageCount {
            guard Date() < deadline else { return nil }
            guard let page = document.page(at: index), let facts = ScannedPageCheck.facts(of: page) else { continue }
            // CLERK-014-R04: a page at or below the level's resolution keeps its image.
            let shrinkImage = settings.compressImages && facts.imageDPI > settings.level.dpi + 1
            // Grayscale on its own redraws a colour page at its own resolution, up to the level's.
            let grayOnly = !shrinkImage && settings.grayscale && facts.hasColor
            let compress = shrinkImage || grayOnly
            let level = settings.compressImages ? settings.level : .high
            // A page that already has text is searchable; it is only redrawn to make it smaller.
            let addText = settings.searchable && !facts.hasText
            guard compress || addText else { continue }
            let options = RebuildOptions(
                compress: compress, level: level, grayscale: settings.grayscale, searchable: addText,
                dpi: grayOnly ? min(facts.imageDPI, level.dpi) : nil)
            guard let data = ScannedPageRebuild.rebuild(page, facts: facts, options: options, recognizer: recognizer),
                  let newPage = PDFDocument(data: data)?.page(at: 0) else { continue }
            document.removePage(at: index)
            document.insert(newPage, at: index)
            if shrinkImage { steps.insert("images") }
            if grayOnly { steps.insert("grayscale") }
            if addText { steps.insert("searchable") }
            changed += 1
        }
        return (steps.sorted(), changed)
    }

    /// The lossless rewrite of `file`, or `file` itself when qpdf is off, missing or fails.
    private static func lossless(_ file: URL, in folder: URL, qpdf: BundledQPDF?, timeLimit: TimeInterval) async -> URL {
        guard let qpdf, timeLimit > 1 else { return file }
        let output = folder.appendingPathComponent("lossless.pdf")
        do {
            try await qpdf.rewriteLossless(file, to: output, timeLimit: timeLimit)
            return output
        } catch {
            return file
        }
    }

    /// CLERK-014-R09: the new file opens, has the same page count, and keeps every character of the embedded text
    /// of each page; only spaces and line breaks may differ.
    public static func checks(_ file: URL, pageCount: Int, texts: [Int]) -> Bool {
        guard let document = PDFDocument(url: file), document.pageCount == pageCount else { return false }
        let newTexts = pageTexts(document)
        return zip(texts, newTexts).allSatisfy { old, new in new >= old }
    }

    /// The number of characters on each page that are not spaces or line breaks.
    public static func pageTexts(_ document: PDFDocument) -> [Int] {
        (0..<document.pageCount).map { index in
            let pageString = document.page(at: index)?.string ?? ""
            return pageString.filter { !$0.isWhitespace && !$0.isNewline }.count
        }
    }

    private static func byteSize(_ url: URL) -> Int64? {
        (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize.map(Int64.init)
    }
}
