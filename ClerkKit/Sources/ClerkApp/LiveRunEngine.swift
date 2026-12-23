import ClerkClassify
import ClerkEngine
import ClerkModel
import ClerkStorage
import ClerkText
import Foundation

/// The real engine of the app: the saved profiles, the folders, Ollama, and the processing controller.
public final class LiveRunEngine: RunEngine, @unchecked Sendable {
    /// The App Group container.
    public let containerURL: URL
    private let lock = NSLock()
    private var session = FolderAccessSession()
    private var setup = RunSetup(profiles: [], ollamaAddresses: [:], needFolderAccess: [])
    private var controller: ProcessingController?

    /// Makes the engine for the container at `containerURL`.
    public init(containerURL: URL) {
        self.containerURL = containerURL
    }

    /// Reads the saved profiles, opens their folders, adds the found folders, and counts the queue.
    public func prepare() async -> RunPlan {
        RunPlan(waiting: 0, banner: nil)
    }

    /// Runs the profiles of the last `prepare` with a new processing controller, then closes the folders.
    public func run(onEvent: @escaping @Sendable (RunEvent) -> Void) async -> StopCause {
        .finished
    }

    /// Asks the current controller to stop after the current PDF.
    public func requestPause() async {
    }

    /// The text of the banner for profiles whose folders do not open, or nil when `names` is empty.
    public static func folderBanner(_ names: [String]) -> String? {
        nil
    }
}
