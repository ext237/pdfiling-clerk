import Foundation

/// Who holds the run lock, from `run.lock.json`. Only for display: the `flock` lock decides.
public struct RunLockHolder: Codable, Equatable, Sendable {
    /// `app`, `clerk`, or `background`.
    public let holder: String
    /// The process of the holder.
    public let processID: Int32
    /// When the holder took the lock.
    public let startedAt: Date

    /// Makes a holder.
    public init(holder: String, processID: Int32, startedAt: Date) {
        self.holder = holder
        self.processID = processID
        self.startedAt = startedAt
    }

    private enum CodingKeys: String, CodingKey {
        case holder
        case processID = "process_id"
        case startedAt = "started_at"
    }
}

/// Why the run lock was not taken.
public enum RunLockError: Error, Equatable, Sendable {
    /// Another run holds the lock. The holder is nil when `run.lock.json` cannot be read.
    case held(RunLockHolder?)
    /// The lock file cannot be opened.
    case cannotOpen(errno: Int32)
}

/// One run at a time across the app, `clerk`, and the background check: a `flock` lock on `run.lock`.
/// CLERK-011-R16, R17, R30.
public final class RunLock {
    /// The lock file.
    public static let fileName = "run.lock"
    /// The holder file.
    public static let holderFileName = "run.lock.json"

    private let containerURL: URL
    private var descriptor: Int32 = -1

    /// Makes a run lock in `containerURL`. It holds nothing yet.
    public init(containerURL: URL) {
        self.containerURL = containerURL
    }

    deinit {
        release()
    }

    private static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    /// Takes the lock without waiting, and writes the holder file.
    /// Returns true when the holder file of an earlier run was still there: that run stopped early, and recovery must run.
    /// Throws `RunLockError.held` with the holder when another run holds the lock.
    public func acquire(holder: String, processID: Int32 = getpid(), now: Date = Date()) throws -> Bool {
        if descriptor >= 0 {
            throw RunLockError.held(Self.currentHolder(containerURL: containerURL))
        }

        let lockFileURL = containerURL.appendingPathComponent(Self.fileName)
        let lockDescriptor = open(lockFileURL.path, O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0o600)
        if lockDescriptor < 0 {
            throw RunLockError.cannotOpen(errno: errno)
        }

        if flock(lockDescriptor, LOCK_EX | LOCK_NB) != 0 {
            close(lockDescriptor)
            throw RunLockError.held(Self.currentHolder(containerURL: containerURL))
        }

        descriptor = lockDescriptor

        let recovery = FileManager.default.fileExists(atPath: containerURL.appendingPathComponent(Self.holderFileName).path)

        let holderFileURL = containerURL.appendingPathComponent(Self.holderFileName)
        let holder = RunLockHolder(holder: holder, processID: processID, startedAt: now)
        do {
            let data = try Self.encoder().encode(holder)
            try data.write(to: holderFileURL, options: .atomic)
        } catch {
            release()
            throw RunLockError.cannotOpen(errno: EIO)
        }

        return recovery
    }

    /// Removes the holder file and releases the lock. A second call does nothing.
    public func release() {
        if descriptor < 0 {
            return
        }

        // Remove the holder file
        let holderFileURL = containerURL.appendingPathComponent(Self.holderFileName)
        try? FileManager.default.removeItem(at: holderFileURL)

        flock(descriptor, LOCK_UN)
        close(descriptor)
        descriptor = -1
    }

    /// True when a run holds the lock now. A holder file left by a run that stopped early does not count.
    public static func isHeld(containerURL: URL) -> Bool {
        let path = containerURL.appendingPathComponent(fileName).path
        let probe = open(path, O_RDWR | O_CLOEXEC | O_NOFOLLOW)
        guard probe >= 0 else {
            return false
        }
        defer { close(probe) }
        if flock(probe, LOCK_EX | LOCK_NB) != 0 {
            return true
        }
        flock(probe, LOCK_UN)
        return false
    }

    /// Returns the holder from the holder file, or nil.
    public static func currentHolder(containerURL: URL) -> RunLockHolder? {
        let holderFileURL = containerURL.appendingPathComponent(holderFileName)
        do {
            let data = try Data(contentsOf: holderFileURL)
            return try decoder().decode(RunLockHolder.self, from: data)
        } catch {
            return nil
        }
    }
}
