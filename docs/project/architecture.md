# Architecture

How the product is built: its parts, how they connect, and what each part can use.

**Updated with commit:** None. No code exists yet. This document gives the structure for the first code. The owner accepted it on 2026-12-19.

## Overview

PDFiling Clerk has three executables that share one engine. The SwiftUI app, the command-line tool `clerk`, and the background check all call the same Swift package, `ClerkKit`. The app and the tools share settings, state, locks, and the archive index in one App Group container.

```mermaid
flowchart LR
    app[PDFilingClerk app] --> engine[ClerkEngine]
    cli[clerk tool] --> engine
    agent[Background check: clerk scheduled-check] --> engine
    engine --> text[ClerkText]
    engine --> classify[ClerkClassify]
    engine --> index[ClerkIndex]
    engine --> storage[ClerkStorage]
    classify --> storage
    index --> storage
    app --> index
    app --> storage
    text --> model[ClerkModel]
    classify --> model
    index --> model
    storage --> model
    engine --> model
    classify --> net[(Ollama or hosted service)]
    storage --> group[(App Group container)]
    storage --> keychain[(Keychain)]
    engine --> folders[(Ingest folders and archive roots)]
```

## Components

| ID | Paths | Job | Public interface |
| --- | --- | --- | --- |
| `ClerkModel` | `ClerkKit/Sources/ClerkModel/` | Value types that each component shares: profile, category, rule, classification result, log record, outcome codes. No I/O. | The types. |
| `ClerkStorage` | `ClerkKit/Sources/ClerkStorage/` | Settings store, bookmarks, shared processing state, run lock, undo lock, holds, Recent Activity, API keys in the Keychain, settings backup. | `SettingsStore`, `SettingsReader`, `SharedState`, `RunLock`, `UndoLock`, `KeyStore`, `BackupService` |
| `ClerkText` | `ClerkKit/Sources/ClerkText/` | Text extraction with PDFKit, OCR with Vision, and the text sample. Reads PDFs only. | `PageTriage`, `TextExtractor` |
| `ClerkClassify` | `ClerkKit/Sources/ClerkClassify/` | Model clients, the request, result validation, learned rules, and Local Rules matching. The only component that uses the network. | `Classifier`, `ModelClient`, `RuleStore` |
| `ClerkIndex` | `ClerkKit/Sources/ClerkIndex/` | The SQLite archive index, full-text search, the duplicate lookup, refresh, and rebuild. | `ArchiveIndex`, `SearchService` |
| `ClerkEngine` | `ClerkKit/Sources/ClerkEngine/` | Intake scans, the queue, the order of steps, routing, filenames, staged moves, tags, the JSONL log, crash recovery, review actions, and undo. The only component that moves, writes, or deletes user files. | `FilingEngine`, `ReviewService` |
| `PDFilingClerk` | `App/PDFilingClerk/` | The SwiftUI app: main window, Recent Activity, Settings, Filing Log, review, search, and the background watch setting. | None |
| `clerk` | `ClerkKit/Sources/clerk/` | The command-line tool: `run`, `resume`, `status`, `check-connection`, and the hidden `scheduled-check` that the background job starts. | Commands and exit codes (CLERK-011-R24) |

### Build layout

- `ClerkKit/Package.swift` is a local Swift package. It has one library target for each `ClerkKit` component, and the executable target `clerk`.
- Each library target has one test target in `ClerkKit/Tests/<component>Tests/`.
- The package manifest lists the allowed imports of each target. A target imports only the targets in **Allowed dependencies**.
- `swift build --package-path ClerkKit` and `swift test --package-path ClerkKit` build and test `ClerkKit` and `clerk` with the Command Line Tools. Tests use Swift Testing.
- The Xcode project `App/PDFilingClerk.xcodeproj` builds the app target `PDFilingClerk`, and uses `ClerkKit` as a local package. App and UI tests need Xcode.
- The app bundle embeds `clerk` in `Contents/MacOS/` and the LaunchAgent plist in `Contents/Library/LaunchAgents/`. The Xcode project copies them at build time.
- Each executable has the App Sandbox, the same App Group identifier, and the same Keychain access group in its entitlements.

The reasons are in [CLERK-ADR-001](decisions/CLERK-ADR-001-app-cli-shared-package.md).

### Features and components

| Feature | Main component | Other components |
| --- | --- | --- |
| CLERK-001 Filing profiles | `ClerkStorage` | `PDFilingClerk` |
| CLERK-002 Text extraction | `ClerkText` | None |
| CLERK-003 Classification | `ClerkClassify` | `ClerkStorage`, `PDFilingClerk` |
| CLERK-004 Filing engine | `ClerkEngine` | `ClerkModel` |
| CLERK-005 Archive index | `ClerkIndex` | `ClerkEngine` |
| CLERK-006 Processing control | `PDFilingClerk` | `ClerkStorage`, `ClerkEngine` |
| CLERK-007 Filing categories | `ClerkStorage` | `ClerkEngine`, `PDFilingClerk` |
| CLERK-008 Learned rules | `ClerkClassify` | `PDFilingClerk` |
| CLERK-009 Review and undo | `ClerkEngine` | `ClerkStorage`, `PDFilingClerk` |
| CLERK-010 Archive search | `ClerkIndex` | `PDFilingClerk` |
| CLERK-011 Command-line tool and background | `clerk` | `ClerkStorage`, `PDFilingClerk` |
| CLERK-012 Settings backup | `ClerkStorage` | `PDFilingClerk` |

## Allowed dependencies

Only these dependencies are allowed. A new dependency needs an accepted decision record. Each `ClerkKit` component is a Swift package target, so the package manifest enforces the imports.

| Source | Target | How |
| --- | --- | --- |
| Each component | `ClerkModel` | Imports the types |
| `ClerkClassify` | `ClerkStorage` | Calls `SettingsReader` and `KeyStore` for the mode, the model, the key, and the name lists |
| `ClerkIndex` | `ClerkStorage` | Calls `SettingsReader` for the profiles and the archive roots |
| `ClerkEngine` | `ClerkText` | Calls `PageTriage` for the page texts (CLERK-002-T02) |
| `ClerkEngine` | `ClerkClassify` | Calls `Classifier` |
| `ClerkEngine` | `ClerkIndex` | Calls `ArchiveIndex` |
| `ClerkEngine` | `ClerkStorage` | Calls `SettingsReader`, `SharedState`, `RunLock`, `UndoLock`, and the hold store |
| `PDFilingClerk` | `ClerkEngine`, `ClerkIndex`, `ClerkStorage`, `ClerkClassify` | Calls the public interfaces. `ClerkClassify` only for the connection check and the Sorting Rules page. |
| `clerk` | `ClerkEngine`, `ClerkStorage`, `ClerkClassify` | Calls the public interfaces, with `SettingsReader` only |

Not allowed, by name:

- `PDFilingClerk` and `clerk` do not read, move, or delete user PDFs. Only `ClerkEngine` changes user files.
- `ClerkClassify` does not open files or paths. It gets text and returns a validated result (CLERK-003-R17).
- `ClerkText` does not write any file except its own temporary files (CLERK-002-R08, CLERK-002-R09).
- `clerk` does not use `SettingsStore`. It reads settings only (CLERK-011-R22).
- No component except `ClerkClassify` opens a network connection.
- `ClerkKit` adds no third-party package. A package needs a dependency report and the owner's approval.
- `clerk` does not import the app target. Only the app target imports SwiftUI.
- Only `ClerkIndex` imports `SQLite3`. Only `ClerkClassify` uses `URLSession`.

## Services and storage

| Service or store | Used by | Purpose |
| --- | --- | --- |
| App Group container | `ClerkStorage`, `ClerkIndex` | The shared files in **Shared state and locks**. The app, `clerk`, and the background check share it. |
| SQLite with FTS5, from macOS | `ClerkIndex` | The archive index and full-text search. See **Archive index database**. |
| Keychain, shared access group | `ClerkStorage` | API keys of hosted services (CLERK-003-R07). |
| `pdf-sort-log.jsonl` in each ingest folder | `ClerkEngine` | The filing log (CLERK-004-R30). The writer holds a `flock` lock on the log file itself, so only one process writes it (CLERK-004-R29). The run lock is a separate lock. |
| Ingest folders and archive roots | `ClerkEngine`, `ClerkIndex` (read), `ClerkText` (read) | The user's PDFs, through security-scoped bookmarks. |
| Ollama at a loopback address | `ClerkClassify` | Offline mode (CLERK-003-R02). |
| Anthropic, OpenAI, Gemini, or an OpenAI-compatible URL | `ClerkClassify` | Online mode. See **Model clients**. |
| `SMAppService` LaunchAgent in the app bundle | `PDFilingClerk` registers it | Starts `clerk scheduled-check` every `interval_seconds` (CLERK-011-R04). |

### Shared state and locks

The app, `clerk`, and the background check share these files in the App Group container. The reasons are in [CLERK-ADR-003](decisions/CLERK-ADR-003-shared-state-and-locks.md).

| File | Owner interface | Contents |
| --- | --- | --- |
| `settings.json` | `SettingsStore`, read by `SettingsReader` | Profiles, bookmarks, categories, name lists, model settings, and watch settings. No API key. |
| `rules.json` | `RuleStore` | The learned rules. |
| `state.json` | `SharedState` | `state`, `app_running`, `app_process_id`, and `last_summary`. |
| `run.lock` | `RunLock` | Empty file. The holder takes a `flock` lock, and writes `holder`, `process_id`, and `started_at` to `run.lock.json`. |
| `undo.lock` | `UndoLock` | Empty file. The undo takes a `flock` lock, and writes `operation_id` to `undo.lock.json`. |
| `holds.json` | Hold store in `ClerkStorage` | The holds of CLERK-009. |
| `activity.json` | Recent Activity store in `ClerkStorage` | The last 200 events of CLERK-006. |
| `index.sqlite` | `ArchiveIndex` | The archive index of CLERK-005. |

Rules for each file:

- Write a JSON file atomically: write a temporary file in the same folder, then rename it over the old file.
- A lock is a `flock` lock on its file. The system releases it when the process stops, so a crashed holder never blocks a later run.
- Read the lock holder from its `.lock.json` file only to show it. The `flock` lock decides who holds the lock.
- No file in the container holds an API key or document text, except `index.sqlite`, which holds page text.

### Archive index database

The reasons are in [CLERK-ADR-002](decisions/CLERK-ADR-002-sqlite-index.md).

- `ClerkIndex` uses the SQLite library of macOS through `import SQLite3`, with a small wrapper for statements, bindings, and errors.
- Page text is in an FTS5 table, with the page number, for full-text search and excerpts.
- Each statement uses bound parameters. No SQL text comes from joined strings.
- A missing or damaged `index.sqlite` is rebuilt (CLERK-005-R07).

### Model clients

The reasons are in [CLERK-ADR-004](decisions/CLERK-ADR-004-model-clients.md).

- `ClerkClassify` has one `ModelClient` protocol, with one `URLSession` client for each API: Ollama, Anthropic, OpenAI, Gemini, and OpenAI-compatible.
- No vendor SDK. The request builder is the only code that puts fields into a request.
- Tests use a mock `ModelClient`, and recorded responses for each real client.
- A test checks that each request holds only the text sample, the category names, and the name lists (CLERK-003-R10).

## Security boundaries

- **PDF content is untrusted.** It enters in `ClerkText`. Its text goes to `ClerkClassify` only as data (CLERK-003-R17).
- **Model results are untrusted.** `ClerkClassify` validates each result (CLERK-003-R14). `ClerkEngine` sanitizes each name and checks each destination before a move (CLERK-004-R16, CLERK-004-R17).
- **The network boundary is `ClerkClassify`.** Hosted services get only the text sample, the category names, and the name lists, after consent (CLERK-003-R09, CLERK-003-R10).
- **A backup file is untrusted.** `BackupService` validates it before a restore (CLERK-012-R06).
- **Folder access** comes only from the bookmarks of saved profiles (CLERK-001, CLERK-011-R26). The App Sandbox is on for each executable.
- **Secrets** are only in the Keychain. No log, backup, or output holds a key (CLERK-003-R07, CLERK-011-R25, CLERK-012-R04).

## Decisions

- [CLERK-ADR-001: One Swift package shared by the app and the command-line tool](decisions/CLERK-ADR-001-app-cli-shared-package.md)
- [CLERK-ADR-002: SQLite from macOS for the archive index](decisions/CLERK-ADR-002-sqlite-index.md)
- [CLERK-ADR-003: Shared state and locks in an App Group container](decisions/CLERK-ADR-003-shared-state-and-locks.md)
- [CLERK-ADR-004: Model clients with URLSession and no vendor SDK](decisions/CLERK-ADR-004-model-clients.md)
