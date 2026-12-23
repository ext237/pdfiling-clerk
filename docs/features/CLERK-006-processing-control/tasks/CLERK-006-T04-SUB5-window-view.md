# CLERK-006-T04-SUB5: Window view

**Status:** Ready
**Parent:** [CLERK-006-T04](CLERK-006-T04-main-window.md)
**Files:** `ClerkKit/Sources/ClerkApp/MainWindow.swift`
**Tests:** `countsAreInTheirOrder`, `currentLineNamesTheFileAndTheProfile`, `theWindowBuildsItsBody`

## Goal

`MainWindow` is the SwiftUI main window: Start, the banner, the current file, the counts, the new folders, and the files that need attention.

## Current state

- `MainWindow.swift` has `CountRow` and `MainWindow` with a placeholder `body` and stub `countRows` and `currentLine`. Keep the names, the signatures and the doc comments. Add `private` computed views, each at most 40 lines.
- `AppModel` (`@MainActor`, `@Observable`) has `status: RunStatus`, `isOn`, `isPausing`, and `setStart(_ on: Bool)`.
- `RunStatus` has `currentFile`, `currentProfile`, `processed`, `filed`, `needAttention`, `waiting`, `newFolders: [String]`, `attentionFiles: [AttentionFile]` (`fileName`, `reason`) and `banner: String?`.

## Changes

1. `countRows`: `[CountRow(label: "Processed", value: status.processed), CountRow(label: "Filed", value: status.filed), CountRow(label: "Need attention", value: status.needAttention), CountRow(label: "Waiting", value: status.waiting)]`.
2. `currentLine`: nil when `status.currentFile` is nil. Else `"Filing \(file) for \(profile)"`, with `status.currentProfile ?? ""` as the profile.
3. `body`: a `VStack(alignment: .leading, spacing: 16)` with `.padding(20)` and `.frame(minWidth: 480, minHeight: 420, alignment: .topLeading)`, holding in order:
    1. When `model.status.banner` is not nil: `Label(banner, systemImage: "exclamationmark.triangle.fill")` with `.padding(10)`, `.frame(maxWidth: .infinity, alignment: .leading)`, `.background(Color.yellow.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))`.
    2. `Toggle("Start", isOn: Binding(get: { model.isOn }, set: { model.setStart($0) }))` with `.toggleStyle(.switch)` and `.disabled(model.isPausing)`. Under it, when `model.isPausing`: `Text("Pausing after the current file.")` in `.secondary`.
    3. `Self.currentLine(model.status)` as a `Text` when not nil, else `Text("Not filing.")` in `.secondary`.
    4. A `Grid` with one `GridRow` for each `Self.countRows(model.status)`: `Text(row.label)` and `Text("\(row.value)")` with `.monospacedDigit()`. Give each row `.accessibilityElement(children: .combine)`.
    5. When `model.status.newFolders` is not empty: `Text("New folders").font(.headline)`, then one `Text` for each name.
    6. When `model.status.attentionFiles` is not empty: `Text("Need attention").font(.headline)`, then for each file a `VStack(alignment: .leading)` with `Text(file.fileName)` and `Text(file.reason)` in `.secondary` and `.font(.caption)`, with `.accessibilityElement(children: .combine)`. Use `ForEach(Array(model.status.attentionFiles.enumerated()), id: \.offset)`.
    7. `Spacer()`.

## Done when

The 3 tests in `MainWindowTests` pass, and no test that passed before fails.
