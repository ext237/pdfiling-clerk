import Foundation

/// A kind of file that the app can turn into a PDF. CLERK-015-R01, R03.
public enum ConvertibleKind: String, Codable, CaseIterable, Sendable {
    /// Photos and other pictures.
    case image
    /// Word, RTF, RTFD, OpenDocument, plain text, HTML and web archive files.
    case document
    /// Saved emails.
    case email

    /// The file extensions of the kind, in lowercase.
    public var extensions: Set<String> {
        switch self {
        case .image: ["jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "gif", "bmp", "webp"]
        case .document: ["doc", "docx", "rtf", "rtfd", "odt", "txt", "html", "htm", "webarchive"]
        case .email: ["eml"]
        }
    }

    /// The extensions of documents that macOS keeps as a folder shown as one file. CLERK-015-R11.
    public static let packageExtensions: Set<String> = ["rtfd"]

    /// The words of the Filing Log reason, as in "Converted to PDF from a text document file." CLERK-015-R08.
    public var logName: String {
        switch self {
        case .image: "image"
        case .document: "text document"
        case .email: "email"
        }
    }

    /// The kind of a file with `fileExtension`, ignoring case, or nil for a PDF and other files.
    public static func kind(ofExtension fileExtension: String) -> ConvertibleKind? {
        let lower = fileExtension.lowercased()
        return allCases.first { $0.extensions.contains(lower) }
    }
}

/// The Convert to PDF settings of a profile. CLERK-015-R01.
public struct ConversionSettings: Codable, Equatable, Sendable {
    /// Turn images into PDFs.
    public var images: Bool
    /// Turn text documents into PDFs.
    public var documents: Bool
    /// Turn saved emails into PDFs.
    public var emails: Bool

    /// The defaults of CLERK-015-R01: nothing is converted.
    public static let off = ConversionSettings(images: false, documents: false, emails: false)

    /// Makes conversion settings.
    public init(images: Bool, documents: Bool, emails: Bool) {
        self.images = images
        self.documents = documents
        self.emails = emails
    }

    /// True when files of `kind` are converted.
    public func isOn(_ kind: ConvertibleKind) -> Bool {
        switch kind {
        case .image: images
        case .document: documents
        case .email: emails
        }
    }

    /// True when any kind is converted.
    public var anyOn: Bool { images || documents || emails }

    /// The extensions that the scan queues besides `pdf`. CLERK-015-R03.
    public var extensions: Set<String> {
        ConvertibleKind.allCases.filter(isOn).reduce(into: Set<String>()) { $0.formUnion($1.extensions) }
    }
}
