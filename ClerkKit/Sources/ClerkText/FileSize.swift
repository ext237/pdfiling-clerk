import Foundation

/// The size of a file on disk. CLERK-015-R09, R11.
public enum FileSize {
    /// The size of the file at `url` in bytes. For a folder document such as `.rtfd`, the total of the files
    /// inside it. 0 when it cannot be read.
    public static func bytes(of url: URL) -> Int {
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .fileSizeKey]
        let values = try? url.resourceValues(forKeys: keys)
        guard values?.isDirectory == true else { return values?.fileSize ?? 0 }
        let items = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys))
        var total = 0
        while let item = items?.nextObject() as? URL {
            let itemValues = try? item.resourceValues(forKeys: keys)
            if itemValues?.isRegularFile == true { total += itemValues?.fileSize ?? 0 }
        }
        return total
    }
}
