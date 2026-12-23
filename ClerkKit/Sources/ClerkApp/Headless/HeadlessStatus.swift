import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkStorage
import Foundation

extension HeadlessRunner {
    /// CLERK-011-R21: the processing state, the run lock holder, the waiting PDFs of each profile, the last summary.
    static func status(containerURL: URL, output: HeadlessOutput) async -> Int32 {
        let shared = SharedState(containerURL: containerURL)
        let values = shared.read()
        output.line("App: \(shared.isAppRunning() ? "open" : "closed"). Processing: \(values.state.rawValue).")
        if let holder = lockHolder(containerURL) {
            output.line("Run lock: held by \(holder.holder) since \(holder.startedAt.formatted(.iso8601)).")
        } else {
            output.line("Run lock: free.")
        }
        guard let enabled = enabledProfiles(containerURL: containerURL, output: output) else {
            return ClerkExitCode.folderOrLogFailed
        }
        let session = FolderAccessSession()
        defer { session.close() }
        for profile in enabled {
            let watching = profile.ownSettings.watchInBackground ? ", watched in the background" : ""
            guard let ingest = session.open(profile.ingestFolder), let archive = session.open(profile.archiveRoot) else {
                output.line("\(profile.name): the folders cannot be opened. Choose them again in Settings.")
                continue
            }
            let scan = ScanProfile(profileID: profile.profileID, ingestFolder: ingest, archiveRoot: archive)
            let waiting = IntakeScan.scan([scan], skipPaths: [], now: Date()).count
            output.line("\(profile.name): \(waiting) PDF\(waiting == 1 ? "" : "s") waiting\(watching).")
        }
        if enabled.isEmpty {
            output.line("No profile is enabled.")
        }
        output.line("Last run: \(values.lastSummary ?? "none").")
        return ClerkExitCode.success
    }

    /// CLERK-011-R32: tests the model of each enabled profile.
    static func checkConnection(containerURL: URL, output: HeadlessOutput) async -> Int32 {
        guard let saved = try? SettingsReader(containerURL: containerURL).profiles() else {
            output.problem("clerk: the settings cannot be read. Open PDFiling Clerk once, then try again.")
            return ClerkExitCode.folderOrLogFailed
        }
        var code = ClerkExitCode.success
        for profile in saved where profile.enabled {
            let settings = ProfileLinks.effectiveSettings(of: profile, in: saved)
            let text = settings.ollamaAddress.isEmpty ? OllamaAddress.defaultAddress : settings.ollamaAddress
            guard let address = OllamaAddress.check(text) else {
                output.line("\(profile.name): \(OllamaStatus.notLocal)")
                code = ClerkExitCode.modelNotAvailable
                continue
            }
            guard let model = settings.ollamaModel, !model.isEmpty else {
                output.line("\(profile.name): no model is chosen. Choose one in Settings.")
                code = ClerkExitCode.modelNotAvailable
                continue
            }
            do {
                try await OllamaClient(address: address).checkConnection(model: model)
                output.line("\(profile.name): \(model) answers at \(text).")
            } catch {
                output.line("\(profile.name): \(model) does not answer at \(text).")
                code = ClerkExitCode.modelNotAvailable
            }
        }
        return code
    }
}
