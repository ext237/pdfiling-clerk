import ClerkIndex
import ClerkModel
import Foundation

extension HistoryEntry {
    /// The entry for a PDF that a run moved from `source` to `result.destination`. CLERK-009-R31.
    public static func moved(from source: URL, result: PipelineResult, profile: RunProfile, now: Date) -> HistoryEntry {
        HistoryEntry(
            time: now.timeIntervalSince1970,
            profileID: profile.scan.profileID,
            profileName: profile.name,
            oldName: source.lastPathComponent,
            newLocation: location(of: result.destination, profile: profile.pipeline),
            path: result.destination.path,
            outcome: result.decision.outcome,
            // The same redaction as the move log: no account numbers or amounts. CLERK-004-R32.
            reason: String(LogRedaction.redact(result.decision.reason).prefix(1000)),
            filedBy: result.filedBy)
    }

    /// The path of `file` under the archive root, else under the ingest folder, else its name.
    public static func location(of file: URL, profile: PipelineProfile) -> String {
        let path = file.standardizedFileURL.path
        for root in [profile.archiveRoot, profile.ingestFolder] {
            let prefix = root.standardizedFileURL.path + "/"
            if path.hasPrefix(prefix) {
                return String(path.dropFirst(prefix.count))
            }
        }
        return file.lastPathComponent
    }
}
