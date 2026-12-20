// needs: swift
// run: swift test --package-path ClerkKit --filter ClerkCommandLineTests
//
// Acceptance tests of CLERK-011-T01. Protected: the developer does not change this file.
// Covers CLERK-011-R19 and CLERK-011-R24. Automates part of CLERK-011-Q08.

@testable import clerk
import Testing

@Suite struct ClerkCommandLineTests {

    // The help text of CLERK-011-T01, "Data and examples", character for character.
    static let expectedHelp = """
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

    // MARK: - Help

    @Test func helpListsTheCommandsAndTheExitCodes() {
        #expect(ClerkCommandLine.helpText == Self.expectedHelp)
        for flag in ["--help", "-h"] {
            let result = ClerkCommandLine.parse([flag])
            #expect(result == ClerkCommandResult(
                command: nil, output: Self.expectedHelp, stream: .standardOutput, exitCode: 0))
        }
        #expect(ClerkCommandLine.parse(["--help", "run"]).exitCode == 0)
    }

    // MARK: - Commands

    @Test func eachCommandIsFoundWithNoOutput() {
        let names = ["run": ClerkCommand.run, "resume": .resume, "status": .status,
                     "check-connection": .checkConnection]
        for (name, command) in names {
            #expect(ClerkCommandLine.parse([name]) == ClerkCommandResult(
                command: command, output: "", stream: .standardOutput, exitCode: 0))
        }
        #expect(ClerkCommand.allCases.map(\.rawValue) == ["run", "resume", "status", "check-connection"])
    }

    // MARK: - Wrong use

    @Test func wrongCommandOrOptionExitsWithCode1() {
        let cases: [([String], String)] = [
            (["file"], "clerk: unknown command \"file\". Run \"clerk --help\" for the commands.\n"),
            (["Run"], "clerk: unknown command \"Run\". Run \"clerk --help\" for the commands.\n"),
            ([""], "clerk: unknown command \"\". Run \"clerk --help\" for the commands.\n"),
            (["--verbose"], "clerk: unknown option \"--verbose\". Run \"clerk --help\" for the options.\n"),
            (["-x"], "clerk: unknown option \"-x\". Run \"clerk --help\" for the options.\n"),
            (["run", "--profile", "A"],
             "clerk: unknown option \"--profile\" for \"run\". Run \"clerk --help\" for the options.\n"),
            (["status", "extra"],
             "clerk: unknown option \"extra\" for \"status\". Run \"clerk --help\" for the options.\n"),
        ]
        for (arguments, message) in cases {
            #expect(ClerkCommandLine.parse(arguments) == ClerkCommandResult(
                command: nil, output: message, stream: .standardError, exitCode: 1))
        }
    }

    @Test func noArgumentsShowsTheHelpAsAnError() {
        #expect(ClerkCommandLine.parse([]) == ClerkCommandResult(
            command: nil, output: Self.expectedHelp, stream: .standardError, exitCode: 1))
    }

    @Test func exitCodesMatchTheTable() {
        let codes = [ClerkExitCode.success, ClerkExitCode.wrongUsage, ClerkExitCode.runLockHeld,
                     ClerkExitCode.undoLockHeld, ClerkExitCode.modelNotAvailable,
                     ClerkExitCode.folderOrLogFailed]
        #expect(codes == [0, 1, 2, 3, 4, 5])
    }
}
