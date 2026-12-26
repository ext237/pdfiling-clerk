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
    /// For a folder, the fingerprint covers the path and bytes of each file inside it.
    public static func sha256(of url: URL) -> String? {
        var hasher = SHA256()
        
        do {
            let resourceValues = try url.resourceValues(forKeys: [.isDirectoryKey])
            if resourceValues.isDirectory == true {
                return add(folderAt: url, to: &hasher) ? hasher.finalize().map { String(format: "%02x", $0) }.joined() : nil
            } else {
                return add(fileAt: url, to: &hasher) ? hasher.finalize().map { String(format: "%02x", $0) }.joined() : nil
            }
        } catch {
            return nil
        }
    }

    /// Reads the file at `url` and adds its contents to the hasher.
    /// Returns false if the file cannot be opened or read.
    private static func add(fileAt url: URL, to hasher: inout SHA256) -> Bool {
        let handle: FileHandle
        do {
            handle = try FileHandle(forReadingFrom: url)
        } catch {
            return false
        }

        let chunkSize = 1048576 // 1 MB

        // nil or empty data is the end of the file; a thrown error means it cannot be read.
        while true {
            let chunk: Data?
            do {
                chunk = try handle.read(upToCount: chunkSize)
            } catch {
                try? handle.close()
                return false
            }
            guard let data = chunk, !data.isEmpty else {
                break
            }
            hasher.update(data: data)
        }

        handle.closeFile()
        return true
    }

    /// Reads all files in the folder at `folder` and adds their paths and contents to the hasher.
    /// Returns false if any file cannot be read or if the folder cannot be enumerated.
    private static func add(folderAt folder: URL, to hasher: inout SHA256) -> Bool {
        let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isRegularFileKey])
        
        var files: [URL] = []
        
        while let file = enumerator?.nextObject() as? URL {
            do {
                let resourceValues = try file.resourceValues(forKeys: [.isRegularFileKey])
                if resourceValues.isRegularFile == true {
                    files.append(file)
                }
            } catch {
                return false
            }
        }
        
        // Sort files by their path inside the folder
        files.sort { file1, file2 in
            let path1 = String(file1.standardizedFileURL.path.dropFirst(folder.standardizedFileURL.path.count + 1))
            let path2 = String(file2.standardizedFileURL.path.dropFirst(folder.standardizedFileURL.path.count + 1))
            return path1 < path2
        }
        
        for file in files {
            // Add the relative path to the hasher
            let relativePath = String(file.standardizedFileURL.path.dropFirst(folder.standardizedFileURL.path.count + 1))
            hasher.update(data: Data(relativePath.utf8))
            hasher.update(data: Data([0])) // Null terminator
            
            // Add the file contents to the hasher
            if !add(fileAt: file, to: &hasher) {
                return false
            }
        }
        
        return true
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
