import ClerkIndex
import ClerkModel
import Foundation

/// Why a staged move stopped.
public enum StagedMoveError: Error, Equatable, Sendable {
    /// The log cannot be written. Each file change stops, and processing turns off. CLERK-004-R25.
    case logUnwritable
    /// The disk is full. The source is kept, and processing turns off. CLERK-004-R35.
    case diskFull
    /// A file step failed. The source is kept, the staged copy is removed, and `error` is logged. CLERK-004-R34.
    case fileStep(reason: String)
    /// The file at the source path has another fingerprint. It is kept, with the published copy. CLERK-004-R27.
    case sourceChanged
}

/// What to move, and what to log.
public struct MovePlan: Sendable {
    /// One ID for the intent, the staged and the result record.
    public let operationID: UUID
    /// The PDF in the ingest folder.
    public let source: URL
    /// The SHA-256 of the source, taken before the move.
    public let sourceFingerprint: String
    /// The destination folder. The move creates it when it is missing.
    public let folder: URL
    /// The outcome of the result record when the move succeeds.
    public let outcome: FilingOutcome
    /// The reason of the result record when the move succeeds.
    public var reason: String
    /// The provider and the model, for a filing by a model.
    public let providerAndModel: String?
    /// The search tags to merge into the keywords of the staged copy.
    public let tags: [String]
    /// The app data for the staged copy. Nil writes no tags, as for a PDF bound for a reserved folder. CLERK-005-R13.
    public let appData: ClerkAppData?
    /// A smaller file to publish in place of a copy of the source. CLERK-014.
    public var replacement: MoveReplacement?

    /// Makes a plan.
    public init(
        operationID: UUID,
        source: URL,
        sourceFingerprint: String,
        folder: URL,
        outcome: FilingOutcome,
        reason: String,
        providerAndModel: String?,
        tags: [String] = [],
        appData: ClerkAppData? = nil,
        replacement: MoveReplacement? = nil
    ) {
        self.operationID = operationID
        self.source = source
        self.sourceFingerprint = sourceFingerprint
        self.folder = folder
        self.outcome = outcome
        self.reason = reason
        self.providerAndModel = providerAndModel
        self.tags = tags
        self.appData = appData
        self.replacement = replacement
    }
}

/// A new file to publish in place of a copy of the source, and what happens to the source. CLERK-014-R11.
public struct MoveReplacement: Sendable {
    /// The new file. It already holds the tags and the app data.
    public let file: URL
    /// What happens to the source after the new file is published.
    public let original: OriginalHandling
    /// The Original Copies folder of the top ingest folder.
    public let originalCopies: URL

    /// Makes a replacement.
    public init(file: URL, original: OriginalHandling, originalCopies: URL) {
        self.file = file
        self.original = original
        self.originalCopies = originalCopies
    }
}

/// Moves one PDF with an intent record, a verified staged copy, a publish with no overwrite,
/// and a result record. CLERK-004-R18, R21, R22, R23, R24, R25, R27, R34, R35.
public struct StagedMove: Sendable {
    /// The log of the top ingest folder.
    public let log: FilingLog

    /// Makes a move that writes to `log`.
    public init(log: FilingLog) {
        self.log = log
    }

    /// The name of the staged copy of `operationID` in the destination folder.
    public static func stagedName(_ operationID: UUID) -> String {
        ".clerk-staging-\(operationID.uuidString).pdf"
    }

    /// Moves the PDF of `plan`. `name(1)` is the planned filename, `name(2)` the next free one, and on.
    /// Returns the published URL.
    public func move(_ plan: MovePlan, name: (Int) -> String?) throws -> URL {
        guard let first = name(1) else {
            throw StagedMoveError.fileStep(reason: "The PDF has no valid filename.")
        }
        try write(record(plan, type: .intent, plannedDestination: plan.folder.appendingPathComponent(first).path))
        let staged = plan.folder.appendingPathComponent(Self.stagedName(plan.operationID))
        var folderCreated = false
        var tagsWritten: Bool?
        do {
            let published = try publishVerified(
                plan, staged: staged, name: name, folderCreated: &folderCreated, tagsWritten: &tagsWritten)
            try finish(plan, published: published, folderCreated: folderCreated, tagsWritten: tagsWritten)
            return published
        } catch let error as StagedMoveError {
            // The log failed, or the source changed: the steps already did what they must.
            throw error
        } catch {
            // CLERK-004-R34, R35: remove the staged copy, keep the source, log `error`.
            try? FileManager.default.removeItem(at: staged)
            let diskFull = Self.isDiskFull(error)
            let reason = diskFull ? "The disk is full." : (error as? StepFailure)?.reason ?? "A file step failed."
            var failed = record(plan, type: .result)
            failed.outcome = .error
            failed.reason = reason
            try write(failed)
            throw diskFull ? StagedMoveError.diskFull : StagedMoveError.fileStep(reason: reason)
        }
    }

    /// A failed check, with the reason for the log.
    private struct StepFailure: Error {
        let reason: String
    }

    /// A record of `plan` with the fields that each record has.
    private func record(_ plan: MovePlan, type: LogRecordType, plannedDestination: String? = nil) -> LogRecord {
        LogRecord(
            operationID: plan.operationID, timestamp: Date(), recordType: type, sourcePath: plan.source.path,
            sourceFingerprint: plan.sourceFingerprint, plannedDestination: plannedDestination)
    }

    /// Writes and flushes `record`. Any failure is `logUnwritable`. CLERK-004-R25.
    private func write(_ record: LogRecord) throws {
        do {
            try log.append(record)
        } catch {
            throw StagedMoveError.logUnwritable
        }
    }

    /// True when `error` says that the disk is full.
    private static func isDiskFull(_ error: Error) -> Bool {
        if let step = error as? FileStepError {
            return step.code == ENOSPC
        }
        let nsError = error as NSError
        if nsError.domain == NSPOSIXErrorDomain, nsError.code == Int(ENOSPC) {
            return true
        }
        if nsError.domain == NSCocoaErrorDomain, nsError.code == NSFileWriteOutOfSpaceError {
            return true
        }
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError {
            return underlying.domain == NSPOSIXErrorDomain && underlying.code == Int(ENOSPC)
        }
        return false
    }

    /// Steps 3 to 8: the folder, the staged copy and its check, the `staged` record, the publish, and its check.
    /// Throws `StepFailure` for a failed check, and the error of a failed file call as it is.
    private func publishVerified(
        _ plan: MovePlan,
        staged: URL,
        name: (Int) -> String?,
        folderCreated: inout Bool,
        tagsWritten: inout Bool?
    ) throws -> URL {
        if !FileManager.default.fileExists(atPath: plan.folder.path) {
            try FileManager.default.createDirectory(at: plan.folder, withIntermediateDirectories: false)
            folderCreated = true
        }

        // CLERK-014: a smaller file, made from the source, is published in place of a copy of the source.
        let copied = plan.replacement?.file ?? plan.source
        let copiedFingerprint = plan.replacement == nil ? plan.sourceFingerprint : FileSteps.sha256(of: copied)
        try FileManager.default.copyItem(at: copied, to: staged)

        // A damaged or locked PDF (bound for a reserved folder) does not open: then the
        // fingerprint alone verifies the copy. A PDF that opens must keep its page count.
        let sourcePageCount = FileSteps.pageCount(of: plan.source)
        guard copiedFingerprint != nil, FileSteps.sha256(of: staged) == copiedFingerprint,
              sourcePageCount == nil || FileSteps.pageCount(of: staged) == sourcePageCount
        else {
            throw StepFailure(reason: "The staged copy did not verify.")
        }

        // CLERK-005-R11 to R16: the tags and the app data go into the staged copy. A PDF that cannot take
        // them keeps its original bytes, and `tags_written` is false. A replacement already holds them.
        var stagedFingerprint = copiedFingerprint ?? plan.sourceFingerprint
        if plan.replacement != nil {
            tagsWritten = true
        } else if let appData = plan.appData {
            let written = PDFTagWriter.write(tags: plan.tags, appData: appData, to: staged)
            tagsWritten = written
            if written {
                guard let tagged = FileSteps.sha256(of: staged) else {
                    throw StepFailure(reason: "The staged copy did not verify.")
                }
                stagedFingerprint = tagged
            }
        }

        var stagedRecord = record(plan, type: .staged)
        stagedRecord.stagedFingerprint = stagedFingerprint
        try write(stagedRecord)

        let published = try FileSteps.publish(staged, in: plan.folder, name: name)

        guard let publishedFingerprint = FileSteps.sha256(of: published),
              publishedFingerprint == stagedFingerprint
        else {
            throw StepFailure(reason: "The published copy did not verify.")
        }

        try FileSteps.syncToDisk(published)
        try FileSteps.syncToDisk(plan.folder)

        return published
    }

    /// Steps 9 to 11: the source check, the removal of the source, and the `result` record.
    private func finish(_ plan: MovePlan, published: URL, folderCreated: Bool, tagsWritten: Bool?) throws {
        if FileSteps.sha256(of: plan.source) != plan.sourceFingerprint {
            var changed = record(plan, type: .result)
            changed.finalDestination = published.path
            changed.outcome = .error
            changed.reason = "The source changed during the move. Both files were kept."
            try write(changed)
            throw StagedMoveError.sourceChanged
        }

        let note = try OriginalFile.remove(plan.source, as: plan.replacement)

        var done = record(plan, type: .result)
        done.finalDestination = published.path
        done.outcome = plan.outcome
        done.reason = [plan.reason, note].compactMap { $0 }.joined(separator: " ")
        done.folderCreated = folderCreated
        done.providerAndModel = plan.providerAndModel
        done.tagsWritten = tagsWritten
        try write(done)
    }
}
