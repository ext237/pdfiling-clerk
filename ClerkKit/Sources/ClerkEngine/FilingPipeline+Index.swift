import ClerkClassify
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation

/// The archive index steps of the pipeline: the tags and the new entry. CLERK-005.
extension FilingPipeline {
    /// Adds the filed PDF at `destination` to the index, with its filing data and page text.
    /// A failure leaves the index as it was; the next refresh adds the PDF. CLERK-005-R06.
    func addToIndex(
        _ destination: URL,
        fingerprint: String,
        source: URL,
        category: String,
        prepared: TextPreparationResult,
        classification: ClassificationOutcome?,
        profile: PipelineProfile
    ) {
        guard let index, let profileID else {
            return
        }
        let root = profile.archiveRoot.standardizedFileURL.path
        let path = destination.standardizedFileURL.path
        guard path.hasPrefix(root + "/") else {
            return
        }
        let values = try? destination.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        let facts = PDFFacts.read(destination)
        let entry = IndexEntry(
            profileID: profileID, archivePath: String(path.dropFirst(root.count + 1)),
            byteSize: Int64(values?.fileSize ?? 0),
            modifiedAt: values?.contentModificationDate?.timeIntervalSince1970 ?? 0,
            currentFingerprint: PDFFacts.sha256(of: destination) ?? fingerprint,
            originalFingerprint: facts.appData?.originalFingerprint, originalByteSize: facts.appData?.originalByteSize,
            pageCount: facts.pageCount, keywords: facts.keywords, tagsWritten: facts.appData != nil,
            filingData: filingData(
                source: source, filedName: destination.lastPathComponent, category: category,
                classification: classification))
        try? index.upsert(entry)
        if case .textReady(let pages, _) = prepared {
            try? index.setPageTexts(pages.map { $0.text ?? "" }, profileID: profileID, path: entry.archivePath)
        }
    }

    /// The filing data of a filed PDF.
    func filingData(source: URL, filedName: String?, category: String, classification: ClassificationOutcome?) -> FilingData {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        var data = FilingData(
            originalFilename: source.lastPathComponent, filedFilename: filedName,
            category: category, dateFiled: formatter.string(from: Date()))
        if case .classified(let result, _) = classification {
            data.entity = result.entity
            data.documentType = result.documentType
            data.documentDate = result.documentDate
            data.datePrecision = result.datePrecision.rawValue
        }
        return data
    }

    /// The move of `pdf`. A PDF filed in a category folder gets its tags and the app data. CLERK-005-R11, R13.
    func movePlan(
        _ pdf: URL,
        fingerprint: String,
        folder: URL,
        decision: FilingDecision,
        classification: ClassificationOutcome?
    ) -> MovePlan {
        var tags: [String] = []
        var providerAndModel: String?
        if case .classified(let result, _) = classification {
            tags = result.tags
            providerAndModel = result.providerAndModel
        }
        var appData: ClerkAppData?
        if case .category(let category) = decision.place {
            // A document kept as a folder (CLERK-015-R11) has no size of its own, so its files are counted.
            let size = FileSize.bytes(of: pdf)
            // CLERK-014-R10: a PDF that the app made smaller before keeps its mark, so it is not made smaller again.
            appData = ClerkAppData(
                originalFingerprint: fingerprint, originalByteSize: Int64(size),
                filingData: filingData(source: pdf, filedName: nil, category: category, classification: classification),
                compression: PDFFacts.read(pdf).appData?.compression)
        }
        return MovePlan(
            operationID: UUID(), source: pdf, sourceFingerprint: fingerprint, folder: folder,
            outcome: decision.outcome, reason: decision.reason, providerAndModel: providerAndModel,
            tags: decision.place.categoryName == nil ? [] : tags, appData: appData)
    }
}
