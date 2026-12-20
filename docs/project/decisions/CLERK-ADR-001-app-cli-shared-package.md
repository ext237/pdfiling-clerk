# CLERK-ADR-001: One Swift package shared by the app and the command-line tool

The app, the command-line tool, and the background check use one local Swift package, so that they run the same engine.

**Status:** Accepted
**Accepted by:** ext237, 2026-12-19
**Replaces:** None.
**Replaced by:** None.
**Stated in:** [architecture.md](../architecture.md), "Build layout"

## Problem

Constraint CLERK-C02 needs one processing engine for the app and the command-line tool. The background check runs the same engine. The code needs a structure that enforces the allowed dependencies, and that builds the engine and its tests without the full Xcode.

## Options

### Option 1: A local Swift package `ClerkKit` with one target for each component, used by an Xcode app project

- Gains: The package manifest enforces the imports between components. `swift build` and `swift test` build the engine and `clerk` with the Command Line Tools. The app project only adds the SwiftUI app and the bundle.
- Costs: Two build descriptions: `Package.swift` and the Xcode project.

### Option 2: One Xcode project with framework targets

- Gains: One build description.
- Costs: Each build and test needs the full Xcode. The import rules are only in the target settings, which are hard to review in a diff.

## Decision

Option 1. The package enforces the component rules in a file that a diff shows. The engine and `clerk` can be built and tested before Xcode is installed.

## Effects

| Area | Effect |
| --- | --- |
| Security | Each component sees only the targets it imports. `clerk` cannot import the app. |
| Performance | None |
| Operations | The app bundle embeds `clerk` and the LaunchAgent plist. The Xcode project copies them at build time. |
| Accessibility | None |

## Going back

Move the package targets into framework targets of the Xcode project. The source files do not change. Cost: about one day.

## Links

- Requirements: CLERK-C02, CLERK-011-R04, CLERK-011-R19.
- Tests: the scaffold task of the first task map.
- Discussion: None.
