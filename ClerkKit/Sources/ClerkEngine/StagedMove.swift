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
    public let reason: String
    /// The provider and the model, for a filing by a model.
    public let providerAndModel: String?

    /// Makes a plan.
    public init(
        operationID: UUID,
        source: URL,
        sourceFingerprint: String,
        folder: URL,
        outcome: FilingOutcome,
        reason: String,
        providerAndModel: String?
    ) {
        self.operationID = operationID
        self.source = source
        self.sourceFingerprint = sourceFingerprint
        self.folder = folder
        self.outcome = outcome
        self.reason = reason
        self.providerAndModel = providerAndModel
    }
}

/// Moves one PDF with an intent record, a verified staged copy, a publish with no overwrite,
/// and a result record. CLERK-004-R18, R21, R22, R23, R24, R25, R27, R34, R35.
public struct StagedMove {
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
        throw StagedMoveError.fileStep(reason: "not built")
    }
}
