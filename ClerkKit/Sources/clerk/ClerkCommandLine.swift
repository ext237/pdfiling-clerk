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
    static let helpText = """
        Usage: clerk <command>

        Commands:
          run               File the PDFs of the enabled profiles, then stop.
          resume            Continue the last run.
          status            Show the state and the counts.
          check-connection  Test the connection of each profile.

        Options:
          -h, --help        Show this help.

        Exit codes:
          0  Success.
          1  Wrong command or option.
          2  Another run holds the run lock.
          3  The undo lock is held.
          4  A model is not available, or a hosted service has no consent.
          5  A folder or a log cannot be opened or written.

        """

    static func parse(_ arguments: [String]) -> ClerkCommandResult {
        // Rule 1: No arguments
        if arguments.isEmpty {
            return ClerkCommandResult(
                command: nil,
                output: helpText,
                stream: .standardError,
                exitCode: ClerkExitCode.wrongUsage
            )
        }

        let first = arguments[0]

        // Rule 2: Help flags
        if first == "--help" || first == "-h" {
            return ClerkCommandResult(
                command: nil,
                output: helpText,
                stream: .standardOutput,
                exitCode: ClerkExitCode.success
            )
        }

        // Rule 3: Valid command with no additional arguments
        if let command = ClerkCommand(rawValue: first), arguments.count == 1 {
            return ClerkCommandResult(
                command: command,
                output: "",
                stream: .standardOutput,
                exitCode: ClerkExitCode.success
            )
        }

        // Rule 4: Valid command with extra arguments
        if ClerkCommand(rawValue: first) != nil, arguments.count > 1 {
            let second = arguments[1]
            return ClerkCommandResult(
                command: nil,
                output: "clerk: unknown option \"\(second)\" for \"\(first)\". Run \"clerk --help\" for the options.\n",
                stream: .standardError,
                exitCode: ClerkExitCode.wrongUsage
            )
        }

        // Rule 5: Option starting with dash
        if first.starts(with: "-") {
            return ClerkCommandResult(
                command: nil,
                output: "clerk: unknown option \"\(first)\". Run \"clerk --help\" for the options.\n",
                stream: .standardError,
                exitCode: ClerkExitCode.wrongUsage
            )
        }

        // Rule 6: Unknown command
        return ClerkCommandResult(
            command: nil,
            output: "clerk: unknown command \"\(first)\". Run \"clerk --help\" for the commands.\n",
            stream: .standardError,
            exitCode: ClerkExitCode.wrongUsage
        )
    }
}
