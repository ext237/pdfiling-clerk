import Foundation
import PDFKit

/// A file step failed with this `errno`.
public struct FileStepError: Error, Equatable, Sendable {
    /// The `errno` of the failed call, or `EIO` when the call gave none.
    public let code: Int32

    /// Makes an error.
    public init(code: Int32) {
        self.code = code
    }
}

/// The small file steps of a staged move. CLERK-004-R18, R22, R23.
public enum FileSteps {

    /// Returns the SHA-256 of the file at `url` as 64 lowercase hex digits, or nil when it cannot be read.
    public static func sha256(of url: URL) -> String? {
        nil
    }

    /// Returns the page count of the PDF at `url`, or nil when PDFKit cannot open it or it is locked.
    public static func pageCount(of url: URL) -> Int? {
        nil
    }

    /// Renames `staged` to the first free name in `folder`, with no overwrite. `name(1)`, then `name(2)`, and on.
    /// Returns the published URL. Throws `FileStepError` when `name` gives nil, or a rename fails for another reason.
    public static func publish(_ staged: URL, in folder: URL, name: (Int) -> String?) throws -> URL {
        throw FileStepError(code: EIO)
    }

    /// Writes the file or the folder at `url` to the disk. Throws `FileStepError` on a failure.
    public static func syncToDisk(_ url: URL) throws {
        throw FileStepError(code: EIO)
    }
}
