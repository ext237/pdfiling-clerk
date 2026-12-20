// Scaffold from the task author of CLERK-011-T01. The developer replaces the bodies.

/// The commands of the command-line tool.
enum ClerkCommand: String, CaseIterable, Sendable {
    case run
    case resume
    case status
    case checkConnection = "check-connection"
}

/// The stream that gets the output text.
enum ClerkOutputStream: Sendable {
    case standardOutput
    case standardError
}

/// The exit codes of the Exit code table in CLERK-011-R24.
enum ClerkExitCode {
    static let success: Int32 = 0
    static let wrongUsage: Int32 = 1
    static let runLockHeld: Int32 = 2
    static let undoLockHeld: Int32 = 3
    static let modelNotAvailable: Int32 = 4
    static let folderOrLogFailed: Int32 = 5
}

/// The result of one parse: the command to run, or the text to show and the exit code.
struct ClerkCommandResult: Equatable, Sendable {
    let command: ClerkCommand?
    let output: String
    let stream: ClerkOutputStream
    let exitCode: Int32
}

/// Reads the arguments of the tool. It prints nothing and never stops the process.
enum ClerkCommandLine {
    static let helpText = ""

    static func parse(_ arguments: [String]) -> ClerkCommandResult {
        ClerkCommandResult(command: nil, output: "", stream: .standardOutput, exitCode: -1)
    }
}
