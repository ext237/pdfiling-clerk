import ClerkModel
import ClerkStorage
import Foundation

extension SettingsModel {
    /// Creates a profile from a complete draft, with its Sort with choice and model.
    /// Returns the new profile, or nil with `errorMessage` set. CLERK-001-R01, R04.
    public func addProfile(_ draft: NewProfileDraft) async -> UUID? {
        guard draft.isComplete, let ingest = draft.ingest, let archive = draft.archive, let mode = draft.mode else {
            return nil
        }
        var made: UUID?
        _ = await perform {
            let startedIngest = ingest.startAccessingSecurityScopedResource()
            defer { if startedIngest { ingest.stopAccessingSecurityScopedResource() } }
            let startedArchive = archive.startAccessingSecurityScopedResource()
            defer { if startedArchive { archive.stopAccessingSecurityScopedResource() } }

            let profile = try await store.addProfile(ProfileDraft(
                name: draft.name,
                ingestFolder: try bookmarks.folderRef(for: ingest),
                archiveRoot: try bookmarks.folderRef(for: archive),
                linkedProfileID: nil))
            var settings = profile.ownSettings
            settings.mode = mode
            settings.ollamaModel = mode == .offline ? draft.ollamaModel : nil
            _ = try await store.updateOwnSettings(profileID: profile.profileID, to: settings)
            made = profile.profileID
        }
        return made
    }
}
