# CLERK-001-T09-SUB4: New profile sheet

**Status:** Ready
**Parent:** [CLERK-001-T09](CLERK-001-T09-profile-settings.md)
**Files:** `ClerkKit/Sources/ClerkApp/NewProfileSheet.swift`
**Tests:** `addNeedsANameAndTwoFolders`, `theSheetBuildsItsBody`

## Goal

`NewProfileSheet` takes a name and two folders, from the folder picker or by drag and drop from Finder, and creates the profile.

## Current state

- `NewProfileSheet.swift` has the view with a placeholder `body` and a stub `canAdd`. Keep the names, the signatures and the doc comments. Add `@State` properties and `private` views, each at most 40 lines.
- `SettingsModel` (`@MainActor`, `@Observable`) has `addProfile(name:ingest:archive:) async -> Bool` and `errorMessage: String?`.

## Changes

1. `canAdd`: true when `name.trimmingCharacters(in: .whitespaces)` is not empty, and `ingest` and `archive` are not nil.
2. State: `@State private var name = ""`, `@State private var ingest: URL?`, `@State private var archive: URL?`, `@State private var picking: PickTarget?` with `private enum PickTarget { case ingest, archive }`.
3. `body`: a `Form` with `.padding(20)` and `.frame(minWidth: 460)`, holding:
    1. `TextField("Name", text: $name)` with `.accessibilityLabel("Profile name")`.
    2. A private `folderRow(title: "Ingest folder", url: ingest, target: .ingest)` and `folderRow(title: "Archive root", url: archive, target: .archive)`. Each row is an `HStack`: `Text(title)`, `Text(url?.path ?? "None")` in `.secondary` with `.lineLimit(1)` and `.truncationMode(.middle)`, `Spacer()`, and `Button("Choose…") { picking = target }` with `.accessibilityLabel("Choose \(title)")`. Give the row `.dropDestination(for: URL.self) { urls, _ in` set the folder of `target` to `urls.first` when `urls.first?.hasDirectoryPath == true`, and return that bool `}`.
    3. When `model.errorMessage` is not nil: `Text(message).foregroundStyle(.red)`.
    4. An `HStack` with `Spacer()`, `Button("Cancel", role: .cancel) { close() }` with `.keyboardShortcut(.cancelAction)`, and `Button("Add") { Task { if await model.addProfile(name: name, ingest: ingestURL, archive: archiveURL) { close() } } }` with `.keyboardShortcut(.defaultAction)` and `.disabled(!Self.canAdd(name: name, ingest: ingest, archive: archive))`. Unwrap the two URLs with `guard let` inside the task.
4. On the `Form`: `.fileImporter(isPresented: Binding(get: { picking != nil }, set: { if !$0 { picking = nil } }), allowedContentTypes: [.folder]) { result in` when `case .success(let url) = result`, set `ingest` or `archive` from `picking`; then `picking = nil` `}`. Add `import UniformTypeIdentifiers`.

## Done when

The 2 tests pass, and no test that passed before fails.
