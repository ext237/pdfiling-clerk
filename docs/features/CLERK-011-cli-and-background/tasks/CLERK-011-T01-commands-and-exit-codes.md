# CLERK-011-T01: Commands and exit codes

`clerk --help` lists the 4 commands and the exit codes, and a wrong command or option exits with code 1.

**Status:** Done
**Feature:** [CLERK-011-FEATURE.md](../CLERK-011-FEATURE.md)
**Type:** feature
**Covers:** CLERK-011-R19, CLERK-011-R24
**Automates:** CLERK-011-Q08, the exit code of a wrong command only
**Depends on:** CLERK-001-T01
**Estimate:** 30 min
**Tier:** t0. Two files. Changes gives the full signature of each function, and the code copies the pattern of `ClerkKit/Sources/ClerkModel/ProfileName.swift`. The task adds no package and changes no data.
**Patterns:** None.
**Ready check:** Review agent (reviewer, t1 reader), 2026-12-20. Design check: reviewer, 2026-12-20.
**Done record:** 2026-12-20, commit dd48967, 138 code lines, 90 test lines, .agents/runs/CLERK-011-T01/, review: Approved after 2 Minor fixes

## Goal

The executable `clerk` reads its arguments. It knows the commands `run`, `resume`, `status`, and `check-connection`. It shows the help text with the exit code table. It refuses each other command or option with exit code 1.

## Requirements

**CLERK-011-R19** The command-line tool must have the commands `run`, `resume`, `status`, and `check-connection`.

**CLERK-011-R24** The command-line tool must use the exit codes in the Exit code table, and list them in `--help`.

| Code | Meaning |
| --- | --- |
| 0 | Success. |
| 1 | Wrong command or option. |
| 2 | Another run holds the run lock. |
| 3 | The undo lock is held. |
| 4 | A model is not available, or a hosted service has no consent. |
| 5 | A folder or a log cannot be opened or written. |

**Why:** The `cli` skill. Scripts and agents read the exit code.

## Current state

- `ClerkKit/Package.swift` (changed by the task author of this task): it has the executable target `clerk` with `dependencies: ["ClerkModel"]`, the product `.executable(name: "clerk", targets: ["clerk"])`, and the test target `clerkTests` with `dependencies: ["clerk"]`. Do not change this file.
- `ClerkKit/Sources/clerk/ClerkCommandLine.swift` (scaffold from the task author): it has all the types of **Changes**. `helpText` is `""`, and `parse` returns exit code `-1`. Replace the scaffold bodies.
- `ClerkKit/Sources/clerk/main.swift` (scaffold from the task author): it only calls `exit(ClerkExitCode.success)`. Replace the file.
- `ClerkKit/Sources/ClerkModel/ProfileName.swift`: the file to copy. It is a caseless `enum` with a `static` function and no state. Use the same layout: a short comment before each type and each function, 4-space indent.
- `ClerkKit/Tests/clerkTests/ClerkCommandLineTests.swift`: the acceptance tests of this task. They compile now, and 4 of 5 tests fail on their assertions.

## Changes

- `ClerkKit/Package.swift`: added by the task author of this task. The developer does not change it. [src: docs/project/architecture.md]
- `ClerkKit/Sources/clerk/ClerkCommandLine.swift`: keep these declarations, with these exact names and types. All are `internal`, so the tests reach them with `@testable import clerk`. [src: CLERK-011-R19, CLERK-011-R24]
    - `enum ClerkCommand: String, CaseIterable, Sendable` with the cases in this order: `run`, `resume`, `status`, `checkConnection = "check-connection"`. [src: CLERK-011-R19]
    - `enum ClerkOutputStream: Sendable` with the cases `standardOutput` and `standardError`. [src: new]
    - `enum ClerkExitCode` with `static let success: Int32 = 0`, `wrongUsage: Int32 = 1`, `runLockHeld: Int32 = 2`, `undoLockHeld: Int32 = 3`, `modelNotAvailable: Int32 = 4`, `folderOrLogFailed: Int32 = 5`. Use these constants in place of number literals. [src: CLERK-011-R24]
    - `struct ClerkCommandResult: Equatable, Sendable` with `let command: ClerkCommand?`, `let output: String`, `let stream: ClerkOutputStream`, `let exitCode: Int32`. Use the memberwise init. [src: new]
    - `enum ClerkCommandLine` with `static let helpText: String`. Its value is the help text in **Data and examples**, character for character, with a newline at the end. Use a multi-line string literal. [src: CLERK-011-R24]
    - `static func parse(_ arguments: [String]) -> ClerkCommandResult` on `ClerkCommandLine`. `arguments` does not include the program name. The function does not print, does not read files, and does not call `exit`. It follows the rules in **Data and examples**, in that order. [src: CLERK-011-R19, CLERK-011-R24]
- `ClerkKit/Sources/clerk/main.swift`: replace the scaffold with these steps, in this order. [src: new]
    1. `import Foundation`.
    2. `let result = ClerkCommandLine.parse(Array(CommandLine.arguments.dropFirst()))`.
    3. When `result.output` is not empty, write it with no added newline. For `.standardOutput`, use `FileHandle.standardOutput.write(Data(result.output.utf8))`. For `.standardError`, use `FileHandle.standardError.write(Data(result.output.utf8))`.
    4. When `result.command` is not `nil`, write `clerk: the "<raw value>" command is not built yet.` and a newline to standard error, and call `exit(ClerkExitCode.wrongUsage)`. CLERK-011-T03 and CLERK-011-T05 replace this step. The tool never reports success for a command that did no work.
    5. Otherwise call `exit(result.exitCode)`.

## Data and examples

The value of `ClerkCommandLine.helpText`. Each line has no space at the end. The text ends with one newline after the last line. In Swift, put an empty line before the closing `"""`, and indent the closing `"""` to the same column as the text lines.

```text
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
```

The rules of `parse`. Use the first rule that matches. `<first>` is `arguments[0]`. Names compare with `==`, so case matters.

| Rule | Arguments | `command` | `output` | `stream` | `exitCode` |
| --- | --- | --- | --- | --- | --- |
| 1 | `[]` | `nil` | `helpText` | `.standardError` | 1 |
| 2 | `<first>` is `--help` or `-h`. Other arguments are ignored. | `nil` | `helpText` | `.standardOutput` | 0 |
| 3 | `<first>` is a raw value of `ClerkCommand`, and there are no other arguments | that case | `""` | `.standardOutput` | 0 |
| 4 | `<first>` is a raw value of `ClerkCommand`, with more arguments. `<second>` is `arguments[1]`. | `nil` | `clerk: unknown option "<second>" for "<first>". Run "clerk --help" for the options.` and `\n` | `.standardError` | 1 |
| 5 | `<first>` starts with `-` | `nil` | `clerk: unknown option "<first>". Run "clerk --help" for the options.` and `\n` | `.standardError` | 1 |
| 6 | Each other value, also `""` | `nil` | `clerk: unknown command "<first>". Run "clerk --help" for the commands.` and `\n` | `.standardError` | 1 |

Examples:

| `parse` input | Result |
| --- | --- |
| `["-h"]` | `ClerkCommandResult(command: nil, output: helpText, stream: .standardOutput, exitCode: 0)` |
| `["check-connection"]` | `ClerkCommandResult(command: .checkConnection, output: "", stream: .standardOutput, exitCode: 0)` |
| `["run", "--profile", "A"]` | `ClerkCommandResult(command: nil, output: "clerk: unknown option \"--profile\" for \"run\". Run \"clerk --help\" for the options.\n", stream: .standardError, exitCode: 1)` |
| `["Run"]` | `ClerkCommandResult(command: nil, output: "clerk: unknown command \"Run\". Run \"clerk --help\" for the commands.\n", stream: .standardError, exitCode: 1)` |

## Errors

- A wrong command, a wrong option, or no arguments: exit code 1, with the text of rules 1, 4, 5, or 6 on standard error. [src: CLERK-011-R24]

## Controls

**Access:** None. The task only reads the arguments. It reads no settings and no files.
**Input:** `parse` accepts each `[String]`, also an empty list and empty strings. It refuses each value outside the table rules with exit code 1. It never crashes on an argument. Do not use `!`, `try!`, or `as!`.
**Output:** The output text holds only the fixed text of **Data and examples**, plus at most one argument that the user typed. It never holds settings, keys, or document text.
**Data:** None. The task stores and logs nothing.
**Limits:** None. `parse` reads at most the first 2 arguments.

## Acceptance tests

**Test file:** `ClerkKit/Tests/clerkTests/ClerkCommandLineTests.swift`
**Run:** `swift test --package-path ClerkKit --filter ClerkCommandLineTests`

1. `helpListsTheCommandsAndTheExitCodes`
    - Kind: example
    - Given: the help text in **Data and examples**.
    - When: `parse(["--help"])`, `parse(["-h"])`, and `parse(["--help", "run"])` run.
    - Then: `helpText` is equal to the help text. The first 2 results are `ClerkCommandResult(command: nil, output: helpText, stream: .standardOutput, exitCode: 0)`. The third result has `exitCode` 0.
2. `eachCommandIsFoundWithNoOutput`
    - Kind: example
    - Given: the names `run`, `resume`, `status`, and `check-connection`.
    - When: `parse([name])` runs for each name.
    - Then: each result has the matching `ClerkCommand` case, `output` `""`, `stream` `.standardOutput`, and `exitCode` 0. `ClerkCommand.allCases` raw values are `["run", "resume", "status", "check-connection"]`.
3. `wrongCommandOrOptionExitsWithCode1`
    - Kind: example
    - Automates: CLERK-011-Q08, the exit code of a wrong command only
    - Given: the inputs `["file"]`, `["Run"]`, `[""]`, `["--verbose"]`, `["-x"]`, `["run", "--profile", "A"]`, and `["status", "extra"]`.
    - When: `parse` runs on each input.
    - Then: each result has `command` `nil`, `stream` `.standardError`, `exitCode` 1, and the text of rule 4, 5, or 6 with the typed value.
4. `noArgumentsShowsTheHelpAsAnError`
    - Kind: example
    - Given: no arguments.
    - When: `parse([])` runs.
    - Then: the result is `ClerkCommandResult(command: nil, output: helpText, stream: .standardError, exitCode: 1)`.

The test file also has `exitCodesMatchTheTable`. It checks the 6 `ClerkExitCode` values against 0 to 5. It passes on the scaffold, and it must still pass.

## Keep working

- `swift test --package-path ClerkKit`: all tests in `ClerkModelTests`, `ClerkStorageTests`, and `ClerkTextTests` pass, with no change to those files.
- `swift build --package-path ClerkKit` builds the executable `clerk`.

## Not in this task

- The work of each command. Done in CLERK-011-T03 (`run`) and CLERK-011-T05 (`resume`, `status`, `check-connection`).
- The `--profile` option of `run`, and other command options. The task that adds the option changes rule 4.
- The `scheduled-check` command. Done in CLERK-011-T04.
- Exit codes 2 to 5 in use. The tasks that find each condition return the constant of `ClerkExitCode`.

## Questions

None.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
