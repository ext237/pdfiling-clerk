import Foundation

/// How exact the document date of a result is.
public enum DatePrecision: String, Codable, Equatable, Sendable {
    /// A full date, `YYYY-MM-DD`.
    case day
    /// A year and a month, `YYYY-MM`.
    case month
    /// A year, `YYYY`.
    case year
    /// No date.
    case none
}

/// One classification of a PDF: the `classification_result` entity of CLERK-003.
/// A model gives every field except `providerAndModel`, which the app sets.
public struct ClassificationResult: Codable, Equatable, Sendable {
    /// `YYYY-MM-DD`, `YYYY-MM` or `YYYY`, as `datePrecision` says. Nil for `none`.
    public var documentDate: String?
    /// How exact `documentDate` is.
    public var datePrecision: DatePrecision
    /// The text that gives the date. Required unless `datePrecision` is `none`.
    public var dateEvidence: String?
    /// The issuer of the document, or nil.
    public var entity: String?
    /// The kind of document, or nil.
    public var documentType: String?
    /// The category name.
    public var category: String
    /// One sentence that says why the document goes to the category.
    public var filingReason: String
    /// Up to 10 tags.
    public var tags: [String]
    /// The provider and the model, or `local_rules` and the rule ID. Set by the app.
    public var providerAndModel: String

    /// Makes a result.
    public init(
        documentDate: String?,
        datePrecision: DatePrecision,
        dateEvidence: String?,
        entity: String?,
        documentType: String?,
        category: String,
        filingReason: String,
        tags: [String],
        providerAndModel: String
    ) {
        self.documentDate = documentDate
        self.datePrecision = datePrecision
        self.dateEvidence = dateEvidence
        self.entity = entity
        self.documentType = documentType
        self.category = category
        self.filingReason = filingReason
        self.tags = tags
        self.providerAndModel = providerAndModel
    }

    private enum CodingKeys: String, CodingKey {
        case documentDate = "document_date"
        case datePrecision = "date_precision"
        case dateEvidence = "date_evidence"
        case entity
        case documentType = "document_type"
        case category
        case filingReason = "filing_reason"
        case tags
        case providerAndModel = "provider_and_model"
    }
}
