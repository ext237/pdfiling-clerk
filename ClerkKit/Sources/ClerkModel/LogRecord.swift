import Foundation

// Types of CLERK-004-T01, added by the task author. They are complete. The developer keeps each name.

/// The kind of one record of the filing log. CLERK-004 entity `log_record`.
public enum LogRecordType: String, Codable, Equatable, Sendable {
    case intent
    case staged
    case result
}

/// The outcome of one filing operation. CLERK-004 entity `log_record`.
public enum FilingOutcome: String, Codable, Equatable, Sendable {
    case filed
    case possibleDuplicate = "possible_duplicate"
    case passwordProtected = "password_protected"
    case needsReview = "needs_review"
    case error
    case undone
}

/// One line of `pdf-sort-log.jsonl`. The properties are the fields of the CLERK-004 **Data** section.
/// The type has no field for extracted text or a credential (CLERK-004-R31).
public struct LogRecord: Codable, Equatable, Sendable {
    public var operationID: UUID
    public var timestamp: Date
    public var recordType: LogRecordType
    public var sourcePath: String
    public var sourceFingerprint: String
    public var stagedFingerprint: String?
    public var plannedDestination: String?
    public var finalDestination: String?
    public var outcome: FilingOutcome?
    public var reason: String?
    public var folderCreated: Bool?
    public var providerAndModel: String?
    public var ruleID: String?
    public var duplicateOf: String?
    public var tagsWritten: Bool?

    /// Makes a record. Each optional field is nil when not given.
    public init(
        operationID: UUID,
        timestamp: Date,
        recordType: LogRecordType,
        sourcePath: String,
        sourceFingerprint: String,
        stagedFingerprint: String? = nil,
        plannedDestination: String? = nil,
        finalDestination: String? = nil,
        outcome: FilingOutcome? = nil,
        reason: String? = nil,
        folderCreated: Bool? = nil,
        providerAndModel: String? = nil,
        ruleID: String? = nil,
        duplicateOf: String? = nil,
        tagsWritten: Bool? = nil
    ) {
        self.operationID = operationID
        self.timestamp = timestamp
        self.recordType = recordType
        self.sourcePath = sourcePath
        self.sourceFingerprint = sourceFingerprint
        self.stagedFingerprint = stagedFingerprint
        self.plannedDestination = plannedDestination
        self.finalDestination = finalDestination
        self.outcome = outcome
        self.reason = reason
        self.folderCreated = folderCreated
        self.providerAndModel = providerAndModel
        self.ruleID = ruleID
        self.duplicateOf = duplicateOf
        self.tagsWritten = tagsWritten
    }

    // The JSON keys are explicit, as in `Profile`.
    private enum CodingKeys: String, CodingKey {
        case operationID = "operation_id"
        case timestamp
        case recordType = "record_type"
        case sourcePath = "source_path"
        case sourceFingerprint = "source_fingerprint"
        case stagedFingerprint = "staged_fingerprint"
        case plannedDestination = "planned_destination"
        case finalDestination = "final_destination"
        case outcome
        case reason
        case folderCreated = "folder_created"
        case providerAndModel = "provider_and_model"
        case ruleID = "rule_id"
        case duplicateOf = "duplicate_of"
        case tagsWritten = "tags_written"
    }
}
