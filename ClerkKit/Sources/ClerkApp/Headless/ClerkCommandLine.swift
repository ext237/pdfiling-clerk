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
        // No arguments means it's not a command launch
        guard !arguments.isEmpty else {
            return false
        }
        
        // macOS adds these arguments when opening windows, so it's not a command launch
        let firstArgument = arguments[0]
        if firstArgument.hasPrefix("-NS") || 
           firstArgument.hasPrefix("-Apple") || 
           firstArgument.hasPrefix("-psn_") {
            return false
        }
        
        // Otherwise it's a command launch
        return true
    }

    /// Reads `arguments`, which exclude the program path.
    public static func parse(_ arguments: [String]) -> ClerkCommandResult {
        // No arguments: error with help text
        guard !arguments.isEmpty else {
            return ClerkCommandResult(
                command: nil,
                output: helpText,
                stream: .standardError,
                exitCode: ClerkExitCode.wrongUsage
            )
        }
        
        let firstArgument = arguments[0]
        
        // First argument --help or -h: show help and exit with code 0
        if firstArgument == "--help" || firstArgument == "-h" {
            return ClerkCommandResult(
                command: nil,
                output: helpText,
                stream: .standardOutput,
                exitCode: 0
            )
        }
        
        // Handle different commands
        switch firstArgument {
        case "run":
            return parseRunCommand(arguments)
        case "status":
            return parseStatusCommand(arguments)
        case "check-connection":
            return parseCheckConnectionCommand(arguments)
        case "scheduled-check":
            return parseScheduledCheckCommand(arguments)
        default:
            // Check if it's an unknown option (starts with -) or unknown command
            if firstArgument.hasPrefix("-") {
                return ClerkCommandResult(
                    command: nil,
                    output: "clerk: unknown option \"\(firstArgument)\". Run \"clerk --help\" for the options.\n",
                    stream: .standardError,
                    exitCode: ClerkExitCode.wrongUsage
                )
            } else {
                return ClerkCommandResult(
                    command: nil,
                    output: "clerk: unknown command \"\(firstArgument)\". Run \"clerk --help\" for the commands.\n",
                    stream: .standardError,
                    exitCode: ClerkExitCode.wrongUsage
                )
            }
        }
    }
    
    private static func parseRunCommand(_ arguments: [String]) -> ClerkCommandResult {
        // Only "run": .run(profile: nil)
        if arguments.count == 1 {
            return ClerkCommandResult(
                command: .run(profile: nil),
                output: "",
                stream: .standardOutput,
                exitCode: ClerkExitCode.success
            )
        }
        
        // Second argument --profile
        if arguments.count >= 2 && arguments[1] == "--profile" {
            // No third argument or empty third argument: error
            if arguments.count < 3 || arguments[2].isEmpty {
                return ClerkCommandResult(
                    command: nil,
                    output: "clerk: \"--profile\" needs a profile name.\n",
                    stream: .standardError,
                    exitCode: ClerkExitCode.wrongUsage
                )
            }
            
            // Exactly three arguments: .run(profile: third)
            if arguments.count == 3 {
                return ClerkCommandResult(
                    command: .run(profile: arguments[2]),
                    output: "",
                    stream: .standardOutput,
                    exitCode: ClerkExitCode.success
                )
            }
            
            // More than three arguments: unknown option error for fourth argument
            let unknownOption = arguments[3]
            return ClerkCommandResult(
                command: nil,
                output: "clerk: unknown option \"\(unknownOption)\" for \"run\". Run \"clerk --help\" for the options.\n",
                stream: .standardError,
                exitCode: ClerkExitCode.wrongUsage
            )
        }
        
        // Any other second argument: unknown option error
        let unknownOption = arguments[1]
        return ClerkCommandResult(
            command: nil,
            output: "clerk: unknown option \"\(unknownOption)\" for \"run\". Run \"clerk --help\" for the options.\n",
            stream: .standardError,
            exitCode: ClerkExitCode.wrongUsage
        )
    }
    
    private static func parseStatusCommand(_ arguments: [String]) -> ClerkCommandResult {
        if arguments.count == 1 {
            return ClerkCommandResult(
                command: .status,
                output: "",
                stream: .standardOutput,
                exitCode: ClerkExitCode.success
            )
        } else {
            let unknownOption = arguments[1]
            return ClerkCommandResult(
                command: nil,
                output: "clerk: unknown option \"\(unknownOption)\" for \"status\". Run \"clerk --help\" for the options.\n",
                stream: .standardError,
                exitCode: ClerkExitCode.wrongUsage
            )
        }
    }
    
    private static func parseCheckConnectionCommand(_ arguments: [String]) -> ClerkCommandResult {
        if arguments.count == 1 {
            return ClerkCommandResult(
                command: .checkConnection,
                output: "",
                stream: .standardOutput,
                exitCode: ClerkExitCode.success
            )
        } else {
            let unknownOption = arguments[1]
            return ClerkCommandResult(
                command: nil,
                output: "clerk: unknown option \"\(unknownOption)\" for \"check-connection\". Run \"clerk --help\" for the options.\n",
                stream: .standardError,
                exitCode: ClerkExitCode.wrongUsage
            )
        }
    }
    
    private static func parseScheduledCheckCommand(_ arguments: [String]) -> ClerkCommandResult {
        if arguments.count == 1 {
            return ClerkCommandResult(
                command: .scheduledCheck,
                output: "",
                stream: .standardOutput,
                exitCode: ClerkExitCode.success
            )
        } else {
            let unknownOption = arguments[1]
            return ClerkCommandResult(
                command: nil,
                output: "clerk: unknown option \"\(unknownOption)\" for \"scheduled-check\". Run \"clerk --help\" for the options.\n",
                stream: .standardError,
                exitCode: ClerkExitCode.wrongUsage
            )
        }
    }
}
