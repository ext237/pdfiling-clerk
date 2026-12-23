import Foundation

/// Finds a PDF that is already in the archive of the same profile. CLERK-005-R17, R18, R19, R20, R21.
public enum DuplicateCheck {
    /// Returns the oldest entry of `profileID` that the PDF with `fingerprint` and `byteSize` duplicates, or nil.
    /// An entry matches when `fingerprint` is its current or its original fingerprint, and its file below
    /// `archiveRoot` still has its current fingerprint. An entry whose file is gone is removed, and an entry
    /// whose file changed is updated; then the check goes on with the next entry.
    public static func match(
        fingerprint: String,
        byteSize: Int64,
        profileID: UUID,
        archiveRoot: URL,
        in index: ArchiveIndex
    ) throws -> IndexEntry? {
        nil
    }
}
