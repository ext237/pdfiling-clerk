import ClerkClassify
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation

/// The settings and folders of the profile that processes a PDF.
public struct PipelineProfile: Sendable {
    /// The top ingest folder.
    public let ingestFolder: URL
    /// The archive root.
    public let archiveRoot: URL
    /// The categories of the profile.
    public let categories: [FilingCategory]
    /// The ingest folders and archive roots of the other profiles.
    public let otherProfileFolders: [URL]
    /// The OCR page limit.
    public let ocrPageLimit: Int
    /// The number of first pages in the text sample.
    public let firstPages: Int
    /// False when filed PDFs keep their filenames. CLERK-004-R38.
    public let renameFiles: Bool

    /// Makes a pipeline profile.
    public init(
        ingestFolder: URL,
        archiveRoot: URL,
        categories: [FilingCategory],
        otherProfileFolders: [URL],
        ocrPageLimit: Int,
        firstPages: Int,
        renameFiles: Bool = true
    ) {
        self.ingestFolder = ingestFolder
        self.archiveRoot = archiveRoot
        self.categories = categories
        self.otherProfileFolders = otherProfileFolders
        self.ocrPageLimit = ocrPageLimit
        self.firstPages = firstPages
        self.renameFiles = renameFiles
    }
}

/// What happened to one PDF.
public struct PipelineResult: Equatable, Sendable {
    /// Where the PDF is now.
    public let destination: URL
    /// The place, the outcome and the reason.
    public let decision: FilingDecision
    /// The name of a new category that the profile must add, checked (CLERK-007-R11), or nil.
    public let newCategory: String?

    /// Makes a result.
    public init(destination: URL, decision: FilingDecision, newCategory: String?) {
        self.destination = destination
        self.decision = decision
        self.newCategory = newCategory
    }
}

/// Processes one PDF: text, classification, routing, name, destination check, and the staged move.
/// CLERK-004-R12, R13, R14, R17.
public struct FilingPipeline: Sendable {
    /// Reads the text of the PDF.
    public let preparation: TextPreparation
    /// Classifies the text sample.
    public let classifier: Classifier
    /// The log of the top ingest folder.
    public let log: FilingLog
    /// The time zone of dates.
    public let timeZone: TimeZone
    /// The archive index, or nil to file with no index and no duplicate check.
    public let index: ArchiveIndex?
    /// The profile of the index entries.
    public let profileID: UUID?

    /// Makes a pipeline.
    public init(
        preparation: TextPreparation,
        classifier: Classifier,
        log: FilingLog,
        timeZone: TimeZone = .current,
        index: ArchiveIndex? = nil,
        profileID: UUID? = nil
    ) {
        self.preparation = preparation
        self.classifier = classifier
        self.log = log
        self.timeZone = timeZone
        self.index = index
        self.profileID = profileID
    }

    /// Processes the PDF at `pdf` for `profile`, and returns where it went.
    /// Throws `StagedMoveError` when the PDF stays in place, and a model error (such as `OllamaError`) as it is.
    public func process(_ pdf: URL, profile: PipelineProfile) async throws -> PipelineResult {
        // Step 1: Get fingerprint
        guard let fingerprint = FileSteps.sha256(of: pdf) else {
            throw StagedMoveError.fileStep(reason: "The PDF cannot be read.")
        }

        // CLERK-005-R03, CLERK-004-R12: refresh the index, then the duplicate check, before OCR or a model request.
        if let match = findDuplicate(of: pdf, fingerprint: fingerprint, profile: profile) {
            return try moveDuplicate(pdf, fingerprint: fingerprint, of: match, profile: profile)
        }

        // Step 2: Prepare text
        let prepared = await preparation.prepare(fileAt: pdf, ocrPageLimit: profile.ocrPageLimit, firstPages: profile.firstPages)

        // Step 3: Classify if text is ready
        let classification: ClassificationOutcome?
        switch prepared {
        case .textReady(_, let sample):
            let text = sample.compactMap(\.text).joined(separator: "\n\n")
            classification = try await classifier.classify(
                sampleText: text,
                categories: profile.categories,
                entityNames: [],
                documentTypes: [],
                filingDate: Date(),
                timeZone: timeZone
            )
        default:
            classification = nil
        }

        // Step 4: Decide where to file
        let decision = FilingRoute.decide(preparation: prepared, classification: classification)

        // Step 5: Determine folder and name based on decision
        let (folder, name) = try determineFolderAndName(
            for: decision,
            classification: classification,
            profile: profile,
            pdf: pdf
        )

        // Step 6: Get new category if needed
        let newCategory = classification.flatMap { outcome in
            if case .classified(_, newCategory: true) = outcome {
                return decision.place.categoryName
            }
            return nil
        }

        // Step 7: Check destination - note that .exists is fine (the move takes the next suffix)
        let destinationCheckResult = DestinationCheck.check(
            folder.appendingPathComponent(name),
            archiveRoot: profile.archiveRoot,
            ingestFolder: profile.ingestFolder,
            categoryNames: profile.categories.map(\.name) + [newCategory].compactMap { $0 },
            otherProfileFolders: profile.otherProfileFolders
        )

        // If the destination check fails (not .exists), throw an error
        if let problem = destinationCheckResult, problem != .exists {
            throw StagedMoveError.fileStep(reason: "The destination is not allowed.")
        }

        // Step 8: Move the file
        let providerAndModel = classification.flatMap { outcome in
            switch outcome {
            case .classified(let result, _):
                return result.providerAndModel
            case .invalidResult:
                return nil
            }
        }

        // CLERK-005-R11, R13: a PDF filed in a category folder gets its tags and the app data.
        var tags: [String] = []
        var appData: ClerkAppData?
        if case .category(let category) = decision.place,
           let size = (try? pdf.resourceValues(forKeys: [.fileSizeKey]))?.fileSize {
            if case .classified(let result, _) = classification {
                tags = result.tags
            }
            appData = ClerkAppData(
                originalFingerprint: fingerprint, originalByteSize: Int64(size),
                filingData: filingData(source: pdf, filedName: nil, category: category, classification: classification))
        }

        let movePlan = MovePlan(
            operationID: UUID(),
            source: pdf,
            sourceFingerprint: fingerprint,
            folder: folder,
            outcome: decision.outcome,
            reason: decision.reason,
            providerAndModel: providerAndModel,
            tags: tags,
            appData: appData
        )

        let destination = try StagedMove(log: log).move(movePlan, name: { suffix in
            return determineName(for: decision, classification: classification, pdf: pdf, suffix: suffix)
        })

        // CLERK-005-R06: a filed PDF is in the index at once.
        if case .category(let category) = decision.place {
            addToIndex(destination, fingerprint: fingerprint, source: pdf, category: category,
                       prepared: prepared, classification: classification, profile: profile)
        }

        // Step 9: Return result
        return PipelineResult(destination: destination, decision: decision, newCategory: newCategory)
    }

    /// Refreshes the index of the archive, and returns the archived PDF that `pdf` duplicates, or nil.
    /// With no index, or when the index fails, there is no duplicate. CLERK-005-R03, R17.
    private func findDuplicate(of pdf: URL, fingerprint: String, profile: PipelineProfile) -> IndexEntry? {
        guard let index, let profileID else {
            return nil
        }
        _ = try? IndexRefresh.refresh(
            index, profileID: profileID, archiveRoot: profile.archiveRoot, skipping: [profile.ingestFolder])
        guard let size = (try? pdf.resourceValues(forKeys: [.fileSizeKey]))?.fileSize else {
            return nil
        }
        return try? DuplicateCheck.match(
            fingerprint: fingerprint, byteSize: Int64(size), profileID: profileID,
            archiveRoot: profile.archiveRoot, in: index)
    }

    /// Moves `pdf` to `Possible Duplicates` with its own name, and names the match in the log. CLERK-004-R13.
    private func moveDuplicate(_ pdf: URL, fingerprint: String, of match: IndexEntry, profile: PipelineProfile) throws -> PipelineResult {
        let decision = FilingDecision(
            place: .reserved(FilingRoute.duplicatesFolder), outcome: .possibleDuplicate,
            reason: "The same PDF is already in the archive.")
        let plan = MovePlan(
            operationID: UUID(), source: pdf, sourceFingerprint: fingerprint,
            folder: profile.ingestFolder.appendingPathComponent(FilingRoute.duplicatesFolder),
            outcome: decision.outcome, reason: decision.reason, providerAndModel: nil,
            duplicateOf: profile.archiveRoot.appendingPathComponent(match.archivePath).path)
        let destination = try StagedMove(log: log).move(plan, name: { suffix in
            determineName(for: decision, classification: nil, pdf: pdf, suffix: suffix)
        })
        return PipelineResult(destination: destination, decision: decision, newCategory: nil)
    }

    /// Adds the filed PDF at `destination` to the index, with its filing data and page text.
    /// A failure leaves the index as it was; the next refresh adds the PDF. CLERK-005-R06.
    private func addToIndex(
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
    private func filingData(source: URL, filedName: String?, category: String, classification: ClassificationOutcome?) -> FilingData {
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

    /// Helper to determine folder and name based on the filing decision
    private func determineFolderAndName(
        for decision: FilingDecision,
        classification: ClassificationOutcome?,
        profile: PipelineProfile,
        pdf: URL
    ) throws -> (folder: URL, name: String) {
        switch decision.place {
        case .category(let categoryName):
            // Find existing category folder or create new one
            let categoryFolder = findOrCreateCategoryFolder(
                categoryName: categoryName,
                archiveRoot: profile.archiveRoot
            )

            // Get the name for the file - we'll let the move operation handle suffixing
            guard let fileName = determineName(for: decision, classification: classification, pdf: pdf, suffix: 1) else {
                throw StagedMoveError.fileStep(reason: "The filename cannot be made.")
            }

            return (folder: categoryFolder, name: fileName)

        case .reserved(let folderName):
            // Reserved folders are in the ingest folder
            let reservedFolder = profile.ingestFolder.appendingPathComponent(folderName)
            // For reserved folders, we'll let the move operation handle suffixing properly
            guard let fileName = determineName(for: decision, classification: classification, pdf: pdf, suffix: 1) else {
                throw StagedMoveError.fileStep(reason: "The filename cannot be made.")
            }

            return (folder: reservedFolder, name: fileName)
        }
    }

    /// Helper to find an existing category folder or create a new one
    private func findOrCreateCategoryFolder(categoryName: String, archiveRoot: URL) -> URL {
        // List all directories in archive root
        let contents = (try? FileManager.default.contentsOfDirectory(atPath: archiveRoot.path)) ?? []

        // Find matching directory (case insensitive)
        let matchingDirectory = contents.first { directoryName in
            directoryName.caseInsensitiveCompare(categoryName) == .orderedSame
        }

        if let matchingDirectory {
            return archiveRoot.appendingPathComponent(matchingDirectory)
        } else {
            // Create new directory with the category name
            return archiveRoot.appendingPathComponent(categoryName)
        }
    }

    /// Helper to determine the file name based on decision and suffix
    private func determineName(for decision: FilingDecision, classification: ClassificationOutcome?, pdf: URL, suffix: Int) -> String? {
        switch decision.place {
        case .category:
            // For category files, we need to construct the filename from classification data
            if let classified = classification,
               case .classified(let result, _) = classified {
                return FilingName.make(
                    date: result.documentDate ?? "",
                    entity: result.entity ?? "",
                    documentType: result.documentType ?? "",
                    suffix: suffix
                )
            }
            return nil

        case .reserved:
            // For reserved folders, keep the original filename with suffix handling
            if suffix == 1 {
                return pdf.lastPathComponent
            } else {
                let stem = pdf.deletingPathExtension().lastPathComponent
                return "\(stem) (\(suffix)).pdf"
            }
        }
    }
}

/// Extension to get category name from FilingPlace
private extension FilingPlace {
    var categoryName: String? {
        switch self {
        case .category(let name):
            return name
        case .reserved:
            return nil
        }
    }
}
