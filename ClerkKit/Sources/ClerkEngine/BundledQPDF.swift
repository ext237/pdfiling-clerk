import Foundation

/// A failure of the bundled qpdf.
public enum QPDFError: Error, Equatable, Sendable {
    /// The app has no qpdf.
    case missing
    /// qpdf ended with this exit code. 3 means it wrote a file with warnings, which the engine does not use.
    case failed(exitCode: Int32)
    /// qpdf took longer than the time limit and was stopped.
    case timedOut
}

/// The qpdf in the app's Helpers folder (Vendor/qpdf, CLERK-014-T01). It runs in the app's sandbox,
/// so it reads and writes only files in the app's container, such as its temporary folder.
public struct BundledQPDF: Equatable, Sendable {
    /// The qpdf program.
    public let executable: URL

    /// Uses `executable`.
    public init(executable: URL) {
        self.executable = executable
    }

    /// The qpdf of the running app, or nil when the app has none, such as in a test.
    public static func inApp(_ bundle: Bundle = .main) -> BundledQPDF? {
        let url = bundle.bundleURL.appendingPathComponent("Contents/Helpers/qpdf")
        return FileManager.default.isExecutableFile(atPath: url.path) ? BundledQPDF(executable: url) : nil
    }

    /// Writes `input` again to `output` without changing any page: compressed object streams and the best
    /// lossless compression (CLERK-014-R06). Throws when qpdf fails, warns, or takes longer than `timeLimit`.
    public func rewriteLossless(_ input: URL, to output: URL, timeLimit: TimeInterval) async throws {
        try await run([
            "--object-streams=generate", "--recompress-flate", "--compression-level=9",
            "--", input.path, output.path,
        ], timeLimit: timeLimit)
    }

    /// Runs qpdf with `arguments`. Its output is not read.
    public func run(_ arguments: [String], timeLimit: TimeInterval) async throws {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let ended = AsyncStream<Int32> { continuation in
            process.terminationHandler = { finished in
                continuation.yield(finished.terminationStatus)
                continuation.finish()
            }
        }
        do {
            try process.run()
        } catch {
            throw QPDFError.missing
        }
        let timer = Task {
            try await Task.sleep(for: .seconds(timeLimit))
            process.terminate()
        }
        var status: Int32 = -1
        for await code in ended { status = code }
        timer.cancel()
        if process.terminationReason == .uncaughtSignal {
            throw QPDFError.timedOut
        }
        guard status == 0 else {
            throw QPDFError.failed(exitCode: status)
        }
    }
}
