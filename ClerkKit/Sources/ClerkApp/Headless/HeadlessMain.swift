import Foundation

/// The entry of the command-line mode: the app's own program, started with a command.
/// The same program opens the saved folders as the app does. CLERK-011-R26.
public enum HeadlessMain {
    /// Runs the command of `arguments`, which exclude the program path, then ends the process.
    public static func runAndExit(_ arguments: [String]) -> Never {
        let parsed = ClerkCommandLine.parse(arguments)
        if !parsed.output.isEmpty {
            let handle = parsed.stream == .standardOutput ? FileHandle.standardOutput : FileHandle.standardError
            handle.write(Data(parsed.output.utf8))
        }
        guard let command = parsed.command else {
            exit(parsed.exitCode)
        }
        let container = AppLaunch.containerURL()
        Task.detached {
            let code = await HeadlessRunner.run(command, containerURL: container, output: .standard)
            exit(code)
        }
        dispatchMain()
    }
}
