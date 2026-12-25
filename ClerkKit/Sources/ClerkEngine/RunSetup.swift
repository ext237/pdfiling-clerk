import ClerkClassify
import ClerkModel
import Foundation

/// The profiles of one run, made from the saved profiles.
public struct RunSetup: Sendable {
    /// The enabled profiles whose two folders open, in the saved order.
    public let profiles: [RunProfile]
    /// The Ollama address of each profile of `profiles`, by profile ID.
    public let ollamaAddresses: [UUID: URL]
    /// The names of the enabled profiles whose ingest folder or archive root does not open.
    public let needFolderAccess: [String]

    public init(profiles: [RunProfile], ollamaAddresses: [UUID: URL], needFolderAccess: [String]) {
        self.profiles = profiles
        self.ollamaAddresses = ollamaAddresses
        self.needFolderAccess = needFolderAccess
    }

    /// Makes the run setup of `saved`.
    /// - Parameters:
    ///   - saved: the saved profiles, enabled or not.
    ///   - open: opens a folder bookmark and gives its URL, or nil when the folder does not open.
    public static func make(from saved: [Profile], open: (Data) -> URL?) -> RunSetup {
        var profiles: [RunProfile] = []
        var ollamaAddresses: [UUID: URL] = [:]
        var needFolderAccess: [String] = []

        for profile in saved where profile.enabled {
            // 1. Open ingest and archive folders
            // If either folder doesn't open, add to needFolderAccess and continue
            guard let ingest = open(profile.ingestFolder), let archive = open(profile.archiveRoot) else {
                needFolderAccess.append(profile.name)
                continue
            }

            // 2. Get effective settings
            let settings = ProfileLinks.effectiveSettings(of: profile, in: saved)

            // 3. Build list of other profile folders
            var others: [URL] = []
            for other in saved where other.profileID != profile.profileID {
                others.append(URL(fileURLWithPath: other.ingestFolderPath))
                others.append(URL(fileURLWithPath: other.archiveRootPath))
            }

            // 4. Create and append RunProfile
            var pipelineProfile = PipelineProfile(
                ingestFolder: ingest,
                archiveRoot: archive,
                categories: settings.categories,
                otherProfileFolders: others,
                ocrPageLimit: settings.text.ocrPageLimit,
                firstPages: settings.text.firstPages,
                renameFiles: settings.renamesFiles,
                mode: settings.mode,
                ruleOwnerID: profile.linkedProfileID ?? profile.profileID
            )
            pipelineProfile.compression = settings.compressionSettings
            pipelineProfile.conversion = settings.conversionSettings
            let runProfile = RunProfile(
                name: profile.name,
                // Local Rules mode uses no model, so none is loaded. CLERK-008-R14.
                modelName: settings.mode == .localRules ? "" : settings.ollamaModel ?? "",
                scan: ScanProfile(
                    profileID: profile.profileID, ingestFolder: ingest, archiveRoot: archive,
                    extensions: settings.conversionSettings.extensions.union(["pdf"])),
                pipeline: pipelineProfile
            )

            profiles.append(runProfile)

            // 5. Check and store Ollama address if valid
            if let url = OllamaAddress.check(settings.ollamaAddress) {
                ollamaAddresses[profile.profileID] = url
            }
        }

        return RunSetup(profiles: profiles, ollamaAddresses: ollamaAddresses, needFolderAccess: needFolderAccess)
    }
}
