import Foundation

/// What the app knows about how a PDF was filed. CLERK-010 searches these fields. CLERK-005 Data.
public struct FilingData: Codable, Equatable, Sendable {
    /// The filename in the ingest folder.
    public var originalFilename: String?
    /// The filename in the archive.
    public var filedFilename: String?
    /// The issuer.
    public var entity: String?
    /// The document type.
    public var documentType: String?
    /// The category folder.
    public var category: String?
    /// The document date, as the model gave it.
    public var documentDate: String?
    /// The date precision: day, month, year, or none.
    public var datePrecision: String?
    /// The day the app filed the PDF, as yyyy-MM-dd.
    public var dateFiled: String?

    /// Makes filing data.
    public init(
        originalFilename: String? = nil,
        filedFilename: String? = nil,
        entity: String? = nil,
        documentType: String? = nil,
        category: String? = nil,
        documentDate: String? = nil,
        datePrecision: String? = nil,
        dateFiled: String? = nil
    ) {
        self.originalFilename = originalFilename
        self.filedFilename = filedFilename
        self.entity = entity
        self.documentType = documentType
        self.category = category
        self.documentDate = documentDate
        self.datePrecision = datePrecision
        self.dateFiled = dateFiled
    }

    private enum CodingKeys: String, CodingKey {
        case originalFilename = "original_filename"
        case filedFilename = "filed_filename"
        case entity
        case documentType = "document_type"
        case category
        case documentDate = "document_date"
        case datePrecision = "date_precision"
        case dateFiled = "date_filed"
    }
}

/// The app data that the app writes into a filed PDF, under `PDFFacts.appDataKey`. CLERK-005-R13.
public struct ClerkAppData: Codable, Equatable, Sendable {
    /// The SHA-256 of the PDF before the app wrote tags.
    public var originalFingerprint: String
    /// The byte size before the app wrote tags.
    public var originalByteSize: Int64
    /// How the PDF was filed.
    public var filingData: FilingData
    /// The mark of CLERK-014-R10, when the app made the PDF smaller or searchable.
    public var compression: CompressionMark?

    /// Makes app data.
    public init(
        originalFingerprint: String, originalByteSize: Int64, filingData: FilingData, compression: CompressionMark? = nil
    ) {
        self.originalFingerprint = originalFingerprint
        self.originalByteSize = originalByteSize
        self.filingData = filingData
        self.compression = compression
    }

    private enum CodingKeys: String, CodingKey {
        case originalFingerprint = "original_fingerprint"
        case originalByteSize = "original_byte_size"
        case filingData = "filing_data"
        case compression
    }
}

/// The mark of a PDF that the app made smaller or searchable. A PDF with it is never changed again. CLERK-014-R10.
public struct CompressionMark: Codable, Equatable, Sendable {
    /// When the PDF was changed, as an ISO 8601 date.
    public var date: String
    /// The steps that ran: `lossless`, `images`, `searchable`.
    public var steps: [String]
    /// The image level, when images were compressed.
    public var level: String?
    /// The byte size before the change.
    public var sizeBefore: Int64

    /// Makes a mark.
    public init(date: String, steps: [String], level: String?, sizeBefore: Int64) {
        self.date = date
        self.steps = steps
        self.level = level
        self.sizeBefore = sizeBefore
    }

    private enum CodingKeys: String, CodingKey {
        case date
        case steps
        case level
        case sizeBefore = "size_before"
    }
}

/// One PDF in an archive. CLERK-005 Data, `index_entry`.
public struct IndexEntry: Equatable, Sendable {
    /// The profile of the archive.
    public var profileID: UUID
    /// The path below the archive root, with `/` between folders, such as `Banks/2021-03-31 - Bank - Statement.pdf`.
    public var archivePath: String
    /// The exact size in bytes.
    public var byteSize: Int64
    /// The modification date of the file, in seconds since 1970. A refresh reads the file again only when it changes.
    public var modifiedAt: Double
    /// The SHA-256 of the file on disk, as lowercase hex.
    public var currentFingerprint: String
    /// The SHA-256 of the PDF before the app wrote tags.
    public var originalFingerprint: String?
    /// The byte size before the app wrote tags.
    public var originalByteSize: Int64?
    /// 0 when the PDF does not open, else 1 or more.
    public var pageCount: Int
    /// The embedded PDF keywords.
    public var keywords: [String]
    /// False when the app did not write tags, such as for a signed or locked PDF.
    public var tagsWritten: Bool
    /// How the PDF was filed, when the app knows it.
    public var filingData: FilingData?
    /// True when the page text was read. Set by `ArchiveIndex.setPageTexts`; `upsert` does not change it.
    public var textRead: Bool

    /// Makes an entry.
    public init(
        profileID: UUID,
        archivePath: String,
        byteSize: Int64,
        modifiedAt: Double,
        currentFingerprint: String,
        originalFingerprint: String? = nil,
        originalByteSize: Int64? = nil,
        pageCount: Int,
        keywords: [String] = [],
        tagsWritten: Bool = false,
        filingData: FilingData? = nil,
        textRead: Bool = false
    ) {
        self.profileID = profileID
        self.archivePath = archivePath
        self.byteSize = byteSize
        self.modifiedAt = modifiedAt
        self.currentFingerprint = currentFingerprint
        self.originalFingerprint = originalFingerprint
        self.originalByteSize = originalByteSize
        self.pageCount = pageCount
        self.keywords = keywords
        self.tagsWritten = tagsWritten
        self.filingData = filingData
        self.textRead = textRead
    }
}
