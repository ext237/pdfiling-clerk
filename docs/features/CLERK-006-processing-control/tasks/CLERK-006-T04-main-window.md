# CLERK-006-T04: Main window

**Status:** In progress
**Feature:** [CLERK-006](../CLERK-006-FEATURE.md)
**Covers:** CLERK-006-R06, CLERK-006-R07, CLERK-006-R08, CLERK-006-R20, CLERK-006-R21, CLERK-006-R23
**Subtasks:** [SUB1](CLERK-006-T04-SUB1-run-setup.md) (run setup), [SUB2](CLERK-006-T04-SUB2-run-status.md) (run status), [SUB3](CLERK-006-T04-SUB3-app-model.md) (app model), [SUB4](CLERK-006-T04-SUB4-live-engine.md) (live engine), [SUB5](CLERK-006-T04-SUB5-window-view.md) (window view)

## Goal

`App/PDFilingClerk.xcodeproj` builds the app with `ClerkKit`. The main window shows Start, the current file, the counts, the new folders, the files that need attention, and a banner for each cause in the Banner table.

## Setup (supervisor, done)

- `App/PDFilingClerk.xcodeproj`: one app target, `PDFiling Clerk.app`, from the synchronized folder `App/PDFilingClerk`. It links the package product `ClerkApp`. Automatic signing with the Personal Team `7MB49AX4CU`.
- `App/PDFilingClerk/PDFilingClerk.entitlements`: App Sandbox, App Group `7MB49AX4CU.app.pdfilingclerk`, user-selected folders read-write, app-scope bookmarks, network client (for Ollama on localhost).
- `ClerkStorage/ContainerLocation.swift` gives the App Group container URL. `ClerkStorage/FolderAccessSession.swift` keeps the security scope of the run folders open.
- New package library `ClerkApp` holds the screens and their models, so the runner's build, tests and lint cover them. The Xcode target holds only the `@main` app.

## Developer choices

- Bundle ID `app.pdfilingclerk.PDFilingClerk`; App Group `7MB49AX4CU.app.pdfilingclerk`. A Team ID prefix needs no registration on macOS, so the free Personal Team works.
- The Banner table asks for "The disk of [folder] is full". The stop cause of the engine has no folder, so the banner says "The disk is full. Free some space, then turn Start on."
- The API-key banner (CLERK-003-R21) waits for hosted services in milestone 2. The folder-access banner is shown by the run setup (SUB3).

## Done when

The five subtasks are Done, and `xcodebuild` builds the app.
