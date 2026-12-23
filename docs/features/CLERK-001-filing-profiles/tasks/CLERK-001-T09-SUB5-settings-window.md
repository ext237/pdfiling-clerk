# CLERK-001-T09-SUB5: Settings window

**Status:** Ready
**Parent:** [CLERK-001-T09](CLERK-001-T09-profile-settings.md)
**Files:** `ClerkKit/Sources/ClerkApp/SettingsView.swift`
**Tests:** `removeAsksAndSaysTheFilesStay`, `aFolderThatNeedsAccessSaysSo`, `theSettingsWindowBuildsItsBody`

## Goal

`SettingsView` lists the profiles, and for the selected one shows its name, Enabled, its two folders with **Choose Folder**, the link, and the model. It adds and removes profiles.

## Current state

- `SettingsView.swift` has the view with a placeholder `body` and stubs `removeQuestion` and `folderText`. Keep the names, the signatures and the doc comments. Add `@State` properties and `private` views, each at most 40 lines.
- `SettingsModel` has `profiles: [Profile]`, `installedModels: [String]`, `errorMessage`, and `load()`, `rename(_:to:)`, `setEnabled(_:_:)`, `remove(_:)`, `setLink(_:to:)`, `chooseFolder(_:_:url:)`, `setModel(_:to:)`, `refreshModels(for:)`, each `async`; `linkChoices(for:) -> [Profile]`.
- `Profile` has `profileID`, `name`, `enabled`, `linkedProfileID`, `ingestFolderPath`, `ingestAccess`, `archiveRootPath`, `archiveAccess`, `ownSettings.ollamaModel`. `ProfileFolder` cases: `ingestFolder`, `archiveRoot`. `NewProfileSheet(model:close:)` works.

## Changes

1. `removeQuestion`: `"Remove the profile \(name)? The files in its folders do not change."`.
2. `folderText`: `path` when `access == .ready`, else `"\(path) (PDFiling Clerk cannot open this folder)"`.
3. State: `@State private var selection: UUID?`, `@State private var showsNewProfile = false`, `@State private var removing: Profile?`, `@State private var draftName = ""`, `@State private var picking: ProfileFolder?`.
4. `body`: `HSplitView` with `.frame(minWidth: 720, minHeight: 440)` and `.task { await model.load() }`:
    1. Left, `.frame(minWidth: 200)`: `List(model.profiles, id: \.profileID, selection: $selection) { Text($0.name) }`, and under it an `HStack` with `Button { showsNewProfile = true } label: { Image(systemName: "plus") }` with `.accessibilityLabel("Add profile")`, and `Button { removing = selected } label: { Image(systemName: "minus") }` with `.accessibilityLabel("Remove profile")` and `.disabled(selected == nil)`. `selected` is a private computed property: the profile of `model.profiles` whose `profileID == selection`.
    2. Right: when `selected` is not nil, a private `detail(profile)` view; else `Text("Select a profile.")` in `.secondary`.
5. `detail(_ profile: Profile)`: a `Form` with `.padding(20)` and `.onChange(of: profile.profileID, initial: true) { draftName = profile.name; Task { await model.refreshModels(for: profile.profileID) } }`:
    1. `TextField("Name", text: $draftName)` with `.onSubmit { Task { await model.rename(profile.profileID, to: draftName) } }` and `.accessibilityLabel("Profile name")`.
    2. `Toggle("Enabled", isOn: Binding(get: { profile.enabled }, set: { value in Task { await model.setEnabled(profile.profileID, value) } }))`.
    3. Two private `folderRow(profile, .ingestFolder, title: "Ingest folder", path: profile.ingestFolderPath, access: profile.ingestAccess)` and `.archiveRoot` with "Archive root". Each row: `Text(title)`, `Text(Self.folderText(path:access:))` with `.lineLimit(1)`, `.truncationMode(.middle)` and `.foregroundStyle(access == .ready ? .secondary : .red)`, and `Button("Choose Folder") { picking = folder }` with `.accessibilityLabel("Choose \(title)")`. Give the row `.dropDestination(for: URL.self) { urls, _ in` when `let url = urls.first, url.hasDirectoryPath`, `Task { await model.chooseFolder(profile.profileID, folder, url: url) }` and return true; else return false `}`.
    4. `Picker("Use the same settings as", selection: Binding(get: { profile.linkedProfileID }, set: { value in Task { await model.setLink(profile.profileID, to: value) } }))` with `Text("None").tag(UUID?.none)` and, for each of `model.linkChoices(for: profile.profileID)`, `Text($0.name).tag(UUID?.some($0.profileID))`.
    5. `Picker("Model", selection: Binding(get: { profile.ownSettings.ollamaModel }, set: { value in Task { await model.setModel(profile.profileID, to: value) } }))` with `Text("None").tag(String?.none)` and each of `model.installedModels` as `Text($0).tag(String?.some($0))`, `.disabled(profile.linkedProfileID != nil)`. After it, `Button("Refresh Models") { Task { await model.refreshModels(for: profile.profileID) } }`.
    6. When `model.errorMessage` is not nil: `Text(message).foregroundStyle(.red)`.
    7. On the `Form`: `.fileImporter(isPresented: Binding(get: { picking != nil }, set: { if !$0 { picking = nil } }), allowedContentTypes: [.folder]) { result in` when `case .success(let url) = result, let folder = picking`, `Task { await model.chooseFolder(profile.profileID, folder, url: url) }`; then `picking = nil` `}`. Add `import UniformTypeIdentifiers`.
6. On the `HSplitView`: `.sheet(isPresented: $showsNewProfile) { NewProfileSheet(model: model, close: { showsNewProfile = false }) }`, and `.confirmationDialog(Self.removeQuestion(removing?.name ?? ""), isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) { Button("Remove", role: .destructive) { if let profile = removing { Task { await model.remove(profile.profileID) } }; removing = nil } }`.

## Done when

The 3 tests pass, and no test that passed before fails.
