import Foundation

let result = ClerkCommandLine.parse(Array(CommandLine.arguments.dropFirst()))

if !result.output.isEmpty {
    if result.stream == .standardOutput {
        FileHandle.standardOutput.write(Data(result.output.utf8))
    } else {
        FileHandle.standardError.write(Data(result.output.utf8))
    }
}

if let command = result.command {
    // For commands that are not yet implemented, show a message and exit with wrong usage code
    FileHandle.standardError.write(Data("clerk: the \"\(command.rawValue)\" command is not built yet.\n".utf8))
    exit(ClerkExitCode.wrongUsage)
} else {
    exit(result.exitCode)
}
