import AppKit
import ClerkIndex
import ClerkModel
import ClerkStorage
import Foundation
import UniformTypeIdentifiers

/// Export and restore of a settings backup. CLERK-012-R01, R02, R07, R08, R09, R10, R15, R16.
extension SettingsModel {
    /// The text of the save panel. CLERK-012-R02.
    public static let exportPanelMessage =
        "The backup holds your folder paths, category names, and rules. It holds no API keys."
    /// The message when a run holds the lock. CLERK-012-R10.
    public static let restoreWaitMessage = "Wait until the current run ends, then restore."

    /// Writes a backup of the saved profiles to `url` in one step, so a failure leaves no partial file.
    public func exportBackup(to url: URL) -> Bool {
        do {
            var backup = SettingsBackup.make(from: profiles, now: Date())
            backup.rules = (try? rulesStore().rules(profileID: nil)) ?? []
            let data = try backup.encoded()
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            errorMessage = "The backup could not be saved: \(error.localizedDescription)"
            return false
        }
    }

    /// The learned rules in the container.
    func rulesStore() throws -> RuleStore {
        try RuleStore(url: containerURL.appendingPathComponent(RuleStore.fileName))
    }

    /// Reads and checks the backup at `url`, or sets `errorMessage` and returns nil.
    public func readBackup(at url: URL) -> SettingsBackup? {
        do {
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            guard size <= SettingsBackup.maxBytes else {
                throw BackupError.tooLarge
            }
            let data = (try? Data(contentsOf: url)) ?? Data()
            return try SettingsBackup.decode(data)
        } catch let error as BackupError {
            errorMessage = error.message
        } catch {
            errorMessage = BackupError.unreadable.message
        }
        return nil
    }

    /// What a restore of `backup` replaces. CLERK-012-R09.
    public func restoreSummary(_ backup: SettingsBackup) -> String {
        let kept = Set(backup.profiles.map(\.profileID))
        let removed = profiles.filter { !kept.contains($0.profileID) }.count
        return "Restore replaces all profiles, categories, and rules. \(backup.profiles.count) profiles in the backup. "
            + "\(removed) current profiles that are not in the backup will be removed."
    }

    /// The message when the profiles were restored but the rules could not be saved.
    static let rulesNotRestoredMessage =
        "The profiles were restored, but the sorting rules could not be saved. Restore the backup again to try once more."

    /// Replaces the settings with `backup`, unless a run holds the lock. CLERK-012-R10, R16, R17.
    public func restore(_ backup: SettingsBackup) async -> Bool {
        let lock = RunLock(containerURL: containerURL)
        guard (try? lock.acquire(holder: "app")) != nil else {
            errorMessage = Self.restoreWaitMessage
            return false
        }
        defer { lock.release() }
        let restored = await perform {
            try await store.replaceAll(with: Self.keepingAccess(backup.restoredProfiles(), from: profiles))
        }
        if restored {
            do {
                try rulesStore().replaceAll(backup.restoredRules())
            } catch {
                errorMessage = Self.rulesNotRestoredMessage
            }
        }
        // CLERK-012-R12: a restore turns watching off, so the background job is removed.
        syncBackgroundJob()
        return restored
    }

    /// Asks where to save a backup, and saves it there.
    public func chooseExportLocation() {
        let panel = NSSavePanel()
        panel.message = Self.exportPanelMessage
        panel.nameFieldStringValue = "PDFiling Clerk Settings.json"
        panel.allowedContentTypes = [.json]
        if panel.runModal() == .OK, let url = panel.url {
            _ = exportBackup(to: url)
        }
    }

    /// Asks for a backup to restore, and returns it when it is valid.
    public func chooseBackup() -> SettingsBackup? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else {
            return nil
        }
        return readBackup(at: url)
    }

    /// `restored` with the folder access that `current` already has for the same folder paths.
    /// A backup holds no folder access, so on this Mac a restored folder that the app can open keeps that access;
    /// a folder that is new, or on another Mac, still asks for access. CLERK-012-R03.
    static func keepingAccess(_ restored: [Profile], from current: [Profile]) -> [Profile] {
        var known: [String: Data] = [:]
        for profile in current {
            if profile.ingestAccess == .ready { known[profile.ingestFolderPath] = profile.ingestFolder }
            if profile.archiveAccess == .ready { known[profile.archiveRootPath] = profile.archiveRoot }
        }
        return restored.map { profile in
            var copy = profile
            if let bookmark = known[profile.ingestFolderPath] {
                copy.ingestFolder = bookmark
                copy.ingestAccess = .ready
            }
            if let bookmark = known[profile.archiveRootPath] {
                copy.archiveRoot = bookmark
                copy.archiveAccess = .ready
            }
            return copy
        }
    }
}
