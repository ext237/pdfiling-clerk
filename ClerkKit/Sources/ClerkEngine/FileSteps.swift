import CryptoKit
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
        let handle: FileHandle
        do {
            handle = try FileHandle(forReadingFrom: url)
        } catch {
            return nil
        }

        var hasher = SHA256()
        let chunkSize = 1048576 // 1 MB

        // nil or empty data is the end of the file; a thrown error means it cannot be read.
        while true {
            let chunk: Data?
            do {
                chunk = try handle.read(upToCount: chunkSize)
            } catch {
                try? handle.close()
                return nil
            }
            guard let data = chunk, !data.isEmpty else {
                break
            }
            hasher.update(data: data)
        }

        handle.closeFile()

        let digest = hasher.finalize()
        // Convert each byte to two hex characters
        var result = ""
        for byte in digest {
            result += String(format: "%02x", byte)
        }
        return result
    }

    /// Returns the page count of the PDF at `url`, or nil when PDFKit cannot open it or it is locked.
    public static func pageCount(of url: URL) -> Int? {
        guard let document = PDFDocument(url: url), !document.isLocked else { return nil }
        return document.pageCount
    }

    /// Renames `staged` to the first free name in `folder`, with no overwrite. `name(1)`, then `name(2)`, and on.
    /// Returns the published URL. Throws `FileStepError` when `name` gives nil, or a rename fails for another reason.
    public static func publish(_ staged: URL, in folder: URL, name: (Int) -> String?) throws -> URL {
        for suffix in 1...9999 {
            guard let file = name(suffix) else { throw FileStepError(code: EEXIST) }

            let target = folder.appendingPathComponent(file)

            if renamex_np(staged.path, target.path, UInt32(RENAME_EXCL)) == 0 {
                return target
            }

            let savedErrno = errno
            if savedErrno != EEXIST {
                throw FileStepError(code: savedErrno)
            }
        }

        throw FileStepError(code: EEXIST)
    }

    /// Writes the file or the folder at `url` to the disk. Throws `FileStepError` on a failure.
    public static func syncToDisk(_ url: URL) throws {
        let descriptor = open(url.path, O_RDONLY | O_CLOEXEC)
        if descriptor < 0 {
            throw FileStepError(code: errno)
        }

        defer {
            close(descriptor)
        }

        if fcntl(descriptor, F_FULLFSYNC) == -1 && fsync(descriptor) == -1 {
            throw FileStepError(code: errno)
        }
    }
}
