# CLERK-011-T03: Command-line arguments

**Status:** Ready
**Feature:** [CLERK-011](../CLERK-011-FEATURE.md)
**Covers:** CLERK-011-R19, CLERK-011-R24
**Files:** `ClerkKit/Sources/ClerkApp/Headless/ClerkCommandLine.swift`
**Tests:** `ClerkCommandLineTests`

## Goal

`ClerkCommandLine.parse` turns the arguments into a command, or into the help or an error text with its exit code. `isCommandLaunch` tells a command launch from a window launch.

## Current state

- `ClerkCommandLine.swift` has `ClerkCommand`, `ClerkOutputStream`, `ClerkExitCode`, `ClerkCommandResult`, `helpText`, and two functions that call `fatalError`. Keep the names, signatures, `helpText` and doc comments. Add `private static` helpers, each at most 40 lines.
- `arguments` never include the program path.

## Changes

1. `isCommandLaunch(_:)`: false when `arguments` is empty. False when the first argument starts with `-NS`, `-Apple` or `-psn_` (macOS adds these when it opens the windows). Else true.
2. `parse(_:)`, in this order. Every error result has `command: nil`, `stream: .standardError`, `exitCode: ClerkExitCode.wrongUsage`. Every command result has `output: ""`, `stream: .standardOutput`, `exitCode: ClerkExitCode.success`.
   - No arguments: the error result with `output: helpText`.
   - First argument `--help` or `-h`: `command: nil`, `output: helpText`, `.standardOutput`, exit code 0. Later arguments are ignored.
   - First argument `run`:
     - only `run`: `.run(profile: nil)`.
     - second argument `--profile`: with no third argument, or an empty third argument, the error `clerk: "--profile" needs a profile name.\n`. With exactly three arguments, `.run(profile: third)`. With more, the unknown option error below for the fourth argument.
     - any other second argument: the unknown option error for it.
   - First argument `status`, `check-connection` or `scheduled-check`: alone, its command (`.status`, `.checkConnection`, `.scheduledCheck`). With more arguments, the unknown option error for the second one.
   - Unknown option error for `X` after command `C`: `clerk: unknown option "X" for "C". Run "clerk --help" for the options.\n`
   - Any other first argument that starts with `-`: `clerk: unknown option "X". Run "clerk --help" for the options.\n`
   - Else: `clerk: unknown command "X". Run "clerk --help" for the commands.\n`
   - Command names match exactly, with case.

The lint fails on a force unwrap (`!`), on a name shorter than 3 characters, on a tuple with more than 2 members, and on a function longer than 100 lines. Run the tests often: `run_tests` also prints the lint errors.

## Done when

The tests in `ClerkCommandLineTests` pass, and no test that passed before fails.
