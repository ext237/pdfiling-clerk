import Foundation

/// One way to break the folder rule between profiles (CLERK-001-R36).
public enum FolderLayoutRule: String, Equatable, Sendable {
    /// The ingest folder is the same folder as the ingest folder of the other profile.
    case ingestSameAsIngest = "ingest_same_as_ingest"
    /// The ingest folder is in the archive root of the other profile.
    case ingestInsideArchive = "ingest_inside_archive"
    /// The archive root is the same folder as the archive root of the other profile.
    case archiveSameAsArchive = "archive_same_as_archive"
    /// The archive root is inside the archive root of the other profile.
    case archiveInsideArchive = "archive_inside_archive"
}

/// A save that the folder rule blocks, with the other profile.
public struct FolderLayoutBlock: Equatable, Sendable {
    /// The broken rule.
    public var rule: FolderLayoutRule
    /// True when the rule applies with the two profiles changed: a folder of the checked profile contains a folder of the other profile.
    public var isReversed: Bool
    /// The ID of the other profile.
    public var otherProfileID: UUID
    /// The name of the other profile.
    public var otherProfileName: String

    /// Makes a block.
    public init(rule: FolderLayoutRule, isReversed: Bool, otherProfileID: UUID, otherProfileName: String) {
        self.rule = rule
        self.isReversed = isReversed
        self.otherProfileID = otherProfileID
        self.otherProfileName = otherProfileName
    }

    /// The text that tells the user the rule and the other profile (CLERK-001-R11).
    public var message: String {
        switch rule {
        case .ingestSameAsIngest:
            return
                "The ingest folder is the same folder as the ingest folder of \(otherProfileName). Choose another folder."
        case .ingestInsideArchive:
            return isReversed
                ? "The archive root contains the ingest folder of \(otherProfileName). Choose another folder."
                : "The ingest folder is inside the archive root of \(otherProfileName). Choose another folder."
        case .archiveSameAsArchive:
            return
                "The archive root is the same folder as the archive root of \(otherProfileName). Choose another folder."
        case .archiveInsideArchive:
            return isReversed
                ? "The archive root contains the archive root of \(otherProfileName). Choose another folder."
                : "The archive root is inside the archive root of \(otherProfileName). Choose another folder."
        }
    }
}

/// The folder rule between profiles (CLERK-001-R36). No I/O.
public enum FolderLayout {
    /// Gives one block for each profile in `others` whose folders block the folders of `profile`.
    public static func check(_ profile: Profile, against others: [Profile]) -> [FolderLayoutBlock] {
        let checked = comparisonFolders(profile)
        return others.compactMap { other in
            guard other.profileID != profile.profileID,
                let (rule, isReversed) = blockingRule(checked, against: comparisonFolders(other))
            else {
                return nil
            }
            return FolderLayoutBlock(
                rule: rule,
                isReversed: isReversed,
                otherProfileID: other.profileID,
                otherProfileName: other.name
            )
        }
    }

    /// The path components that the check compares.
    public static func comparisonComponents(_ path: String) -> [String] {
        let comparablePath = path.hasPrefix("/System/Volumes/Data/") ? String(path.dropFirst(20)) : path
        return comparablePath.precomposedStringWithCanonicalMapping.lowercased()
            .split(separator: "/").map(String.init)
    }

    /// The compared folders of one profile.
    private struct ComparisonFolders {
        let ingest: [String]
        let archiveRoot: [String]
        let archive: [String]?
    }

    /// Only a profile with separate folders has an archive part. Test 2 compares the archive roots.
    private static func comparisonFolders(_ profile: Profile) -> ComparisonFolders {
        let ingest = comparisonComponents(profile.ingestFolderPath)
        let archiveRoot = comparisonComponents(profile.archiveRootPath)
        return ComparisonFolders(
            ingest: ingest,
            archiveRoot: archiveRoot,
            archive: isSame(ingest, archiveRoot) ? nil : archiveRoot
        )
    }

    /// Returns the first broken rule, in the order of the six tests.
    private static func blockingRule(
        _ checked: ComparisonFolders,
        against other: ComparisonFolders
    ) -> (FolderLayoutRule, Bool)? {
        if isSame(checked.ingest, other.ingest) {
            return (.ingestSameAsIngest, false)
        }
        if isSame(checked.archiveRoot, other.archiveRoot) {
            return (.archiveSameAsArchive, false)
        }
        if let otherArchive = other.archive, isSameOrInside(checked.ingest, otherArchive) {
            return (.ingestInsideArchive, false)
        }
        if let archive = checked.archive, let otherArchive = other.archive, isSameOrInside(archive, otherArchive) {
            return (.archiveInsideArchive, false)
        }
        if let archive = checked.archive, isSameOrInside(other.ingest, archive) {
            return (.ingestInsideArchive, true)
        }
        if let archive = checked.archive, let otherArchive = other.archive, isSameOrInside(otherArchive, archive) {
            return (.archiveInsideArchive, true)
        }
        return nil
    }

    /// Compares canonical path components without treating sibling name prefixes as containment.
    private static func isSame(_ first: [String], _ second: [String]) -> Bool {
        first == second
    }

    /// Includes equality because intake at another archive root is also blocked.
    private static func isSameOrInside(_ inner: [String], _ outer: [String]) -> Bool {
        inner.starts(with: outer)
    }
}
