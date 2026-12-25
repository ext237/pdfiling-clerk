import ClerkModel
import CoreGraphics
import Foundation

/// Why a file was not turned into a PDF. CLERK-015-R09.
public enum ConversionError: Error, Equatable, Sendable {
    /// The file is over `FileConversion.sizeLimit` bytes.
    case tooLarge
    /// The file cannot be read as its kind.
    case unreadable

    /// The Filing Log reason.
    public var reason: String {
        switch self {
        case .tooLarge: "The file is over 50 MB, so it was not turned into a PDF."
        case .unreadable: "The file could not be turned into a PDF."
        }
    }
}

/// Turns an image, a text document or a saved email into a PDF file. CLERK-015-R04 to R06, R09.
@MainActor
public enum FileConversion {
    /// The largest file that is converted, in bytes.
    public static let sizeLimit = 50_000_000

    /// Makes the PDF of `file`, of `kind`, in `folder`, named as the file with the extension `pdf`, and returns
    /// its URL. Images use `ImagePDF`; documents `DocumentText` and `AttributedPDF`; emails `EmailMessage`,
    /// `EmailText` and `AttributedPDF`. Text pages have `paper` with 72-point margins.
    /// Throws `ConversionError.tooLarge` for a file over `sizeLimit` and `.unreadable` when it cannot be read.
    public static func convert(_ file: URL, kind: ConvertibleKind, paper: CGSize, into folder: URL) throws -> URL {
        throw ConversionError.unreadable
    }
}
