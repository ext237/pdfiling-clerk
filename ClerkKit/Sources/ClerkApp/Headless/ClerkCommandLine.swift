/// A command of the command-line mode. CLERK-011-R19.
public enum ClerkCommand: Equatable, Sendable {
    /// Files the PDFs of the enabled profiles, or of the profile with this name, then stops.
    case run(profile: String?)
    /// Shows the processing state, the run lock holder, the waiting PDFs and the last summary.
    case status
    /// Tests the model of each enabled profile.
    case checkConnection
    /// The check that the background job starts. Not listed in the help.
    case scheduledCheck
}

/// The stream that gets the output text.
public enum ClerkOutputStream: Sendable {
    case standardOutput
    case standardError
}

/// The exit codes of the command-line mode. CLERK-011-R24.
public enum ClerkExitCode {
    public static let success: Int32 = 0
    public static let wrongUsage: Int32 = 1
    public static let runLockHeld: Int32 = 2
    public static let modelNotAvailable: Int32 = 3
    public static let folderOrLogFailed: Int32 = 4
}

/// The result of one parse: the command to run, or the text to show and the exit code.
public struct ClerkCommandResult: Equatable, Sendable {
    public let command: ClerkCommand?
    public let output: String
    public let stream: ClerkOutputStream
    public let exitCode: Int32

    public init(command: ClerkCommand?, output: String, stream: ClerkOutputStream, exitCode: Int32) {
        self.command = command
        self.output = output
        self.stream = stream
        self.exitCode = exitCode
    }
}

/// Reads the arguments of the command-line mode. It prints nothing and never stops the process.
public enum ClerkCommandLine {
    public static let helpText = """
        Usage: clerk <command>

        Commands:
          run                   File the PDFs of the enabled profiles, then stop.
          run --profile <name>  File the PDFs of one profile, then stop.
          status                Show the state and the waiting PDFs.
          check-connection      Test the model of each enabled profile.

        Options:
          -h, --help            Show this help.

        Exit codes:
          0  Success.
          1  Wrong command or option.
          2  Another run holds the run lock.
          3  A model is not available.
          4  A folder or a log cannot be opened or written.

        """

    /// True when the process was started for a command, not to open the windows.
    /// `arguments` excludes the program path.
    public static func isCommandLaunch(_ arguments: [String]) -> Bool {
        fatalError("CLERK-011-T03")
    }

    /// Reads `arguments`, which exclude the program path.
    public static func parse(_ arguments: [String]) -> ClerkCommandResult {
        fatalError("CLERK-011-T03")
    }
}
