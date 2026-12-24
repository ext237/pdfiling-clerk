// Covers CLERK-012-R03: a backup holds no folder access; a restore keeps the access this Mac already has.

@testable import ClerkApp
import ClerkModel
import Foundation
import Testing

@MainActor @Suite struct RestoreFolderAccessTests {

    private static func profile(_ ingest: String, _ archive: String, access: FolderAccess, data: UInt8) -> Profile {
        let id = UUID()
        return Profile(
            profileID: id, name: "Home", ingestFolder: Data([data]), ingestFolderPath: ingest, ingestAccess: access,
            archiveRoot: Data([data]), archiveRootPath: archive, archiveAccess: access, enabled: true,
            linkedProfileID: nil, ownSettings: .defaults(profileID: id))
    }

    @Test func onlyFoldersThatThisMacCanOpenKeepTheirAccess() {
        let restored = [Self.profile("/In", "/New Archive", access: .needsFolderAccess, data: 0)]
        let current = [
            Self.profile("/In", "/Other", access: .ready, data: 7),
            Self.profile("/X", "/New Archive", access: .needsFolderAccess, data: 9),
        ]

        let result = SettingsModel.keepingAccess(restored, from: current)

        #expect(result.first?.ingestAccess == .ready)
        #expect(result.first?.ingestFolder == Data([7]))
        #expect(result.first?.archiveAccess == .needsFolderAccess)
        #expect(result.first?.archiveRoot == Data([0]))
    }
}
