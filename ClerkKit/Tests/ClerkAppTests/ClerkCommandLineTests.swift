import ClerkApp
import Testing

@Suite struct ClerkCommandLineTests {
    private static func usage(_ message: String) -> ClerkCommandResult {
        ClerkCommandResult(command: nil, output: message, stream: .standardError, exitCode: 1)
    }

    @Test func helpGoesToStandardOutputWithCode0() {
        for flag in ["--help", "-h"] {
            #expect(ClerkCommandLine.parse([flag]) == ClerkCommandResult(
                command: nil, output: ClerkCommandLine.helpText, stream: .standardOutput, exitCode: 0))
        }
        #expect(ClerkCommandLine.parse(["--help", "run"]).exitCode == 0)
    }

    @Test func noArgumentsShowsTheHelpAsAnError() {
        #expect(ClerkCommandLine.parse([]) == Self.usage(ClerkCommandLine.helpText))
    }

    @Test func eachCommandIsFoundWithNoOutput() {
        let cases: [([String], ClerkCommand)] = [
            (["run"], .run(profile: nil)),
            (["run", "--profile", "Home Office"], .run(profile: "Home Office")),
            (["status"], .status),
            (["check-connection"], .checkConnection),
            (["scheduled-check"], .scheduledCheck),
        ]
        for (arguments, command) in cases {
            #expect(ClerkCommandLine.parse(arguments) == ClerkCommandResult(
                command: command, output: "", stream: .standardOutput, exitCode: 0))
        }
    }

    @Test func scheduledCheckIsNotInTheHelp() {
        #expect(!ClerkCommandLine.helpText.contains("scheduled-check"))
    }

    @Test func wrongCommandOrOptionExitsWithCode1() {
        let cases: [([String], String)] = [
            (["file"], "clerk: unknown command \"file\". Run \"clerk --help\" for the commands.\n"),
            (["Run"], "clerk: unknown command \"Run\". Run \"clerk --help\" for the commands.\n"),
            ([""], "clerk: unknown command \"\". Run \"clerk --help\" for the commands.\n"),
            (["--verbose"], "clerk: unknown option \"--verbose\". Run \"clerk --help\" for the options.\n"),
            (["status", "extra"],
             "clerk: unknown option \"extra\" for \"status\". Run \"clerk --help\" for the options.\n"),
            (["run", "--all"],
             "clerk: unknown option \"--all\" for \"run\". Run \"clerk --help\" for the options.\n"),
            (["run", "--profile"], "clerk: \"--profile\" needs a profile name.\n"),
            (["run", "--profile", ""], "clerk: \"--profile\" needs a profile name.\n"),
            (["run", "--profile", "A", "B"],
             "clerk: unknown option \"B\" for \"run\". Run \"clerk --help\" for the options.\n"),
        ]
        for (arguments, message) in cases {
            #expect(ClerkCommandLine.parse(arguments) == Self.usage(message), "\(arguments)")
        }
    }

    @Test func windowLaunchesAreNotCommands() {
        #expect(!ClerkCommandLine.isCommandLaunch([]))
        #expect(!ClerkCommandLine.isCommandLaunch(["-NSDocumentRevisionsDebugMode", "YES"]))
        #expect(!ClerkCommandLine.isCommandLaunch(["-psn_0_12345"]))
        #expect(!ClerkCommandLine.isCommandLaunch(["-AppleLanguages", "(en)"]))
    }

    @Test func commandLaunchesAreCommands() {
        for arguments in [["run"], ["status"], ["--help"], ["-h"], ["file"], ["-x"], ["scheduled-check"]] {
            #expect(ClerkCommandLine.isCommandLaunch(arguments), "\(arguments)")
        }
    }
}
