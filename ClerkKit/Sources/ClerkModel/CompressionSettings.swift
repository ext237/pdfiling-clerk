import Foundation

/// How much a scanned page image is compressed. CLERK-014-R04.
public enum ImageLevel: String, Codable, CaseIterable, Equatable, Sendable {
    /// 300 dpi, 90% JPEG.
    case high
    /// 200 dpi, 80% JPEG.
    case balanced
    /// 150 dpi, 70% JPEG.
    case small
    /// 150 dpi, 60% JPEG.
    case smallest

    /// The resolution of the new page image.
    public var dpi: Double {
        switch self {
        case .high: 300
        case .balanced: 200
        case .small, .smallest: 150
        }
    }

    /// The JPEG quality, from 0 to 1.
    public var quality: Double {
        switch self {
        case .high: 0.9
        case .balanced: 0.8
        case .small: 0.7
        case .smallest: 0.6
        }
    }
}

/// What happens to the original file of a PDF that the app made smaller. CLERK-014-R11.
public enum OriginalHandling: String, Codable, CaseIterable, Equatable, Sendable {
    /// The original goes to the Trash.
    case trash
    /// The original goes to the Original Copies folder of the top ingest folder.
    case keepCopy = "keep_copy"
    /// The original is deleted.
    case delete
}

/// The compression settings of a profile. CLERK-014-R01.
public struct CompressionSettings: Codable, Equatable, Sendable {
    /// Write the file again without quality loss.
    public var lossless: Bool
    /// Draw scanned pages again as smaller images.
    public var compressImages: Bool
    /// The level of `compressImages`.
    public var level: ImageLevel
    /// Make each scanned page grayscale when `compressImages` is on.
    public var grayscale: Bool
    /// Add the OCR text of scanned pages as invisible text.
    public var searchable: Bool
    /// What happens to the original of a changed PDF.
    public var original: OriginalHandling

    /// The defaults of CLERK-014-R01.
    public static let defaults = CompressionSettings(
        lossless: true, compressImages: false, level: .balanced, grayscale: false, searchable: true, original: .trash)

    /// No step: the PDF is filed as it is.
    public static let off = CompressionSettings(
        lossless: false, compressImages: false, level: .balanced, grayscale: false, searchable: false, original: .trash)

    /// Makes compression settings.
    public init(
        lossless: Bool, compressImages: Bool, level: ImageLevel, grayscale: Bool, searchable: Bool,
        original: OriginalHandling
    ) {
        self.lossless = lossless
        self.compressImages = compressImages
        self.level = level
        self.grayscale = grayscale
        self.searchable = searchable
        self.original = original
    }

    /// True when any step can change a PDF.
    public var changesFiles: Bool {
        lossless || compressImages || grayscale || searchable
    }

    private enum CodingKeys: String, CodingKey {
        case lossless
        case compressImages = "compress_images"
        case level
        case grayscale
        case searchable
        case original
    }
}
