# CLERK-001-T06: Linked settings

A linked profile uses the settings of its source at once. The store refuses a link to or from a linked profile, and turns off each stored link that is not valid.

**Status:** Done
**Feature:** [CLERK-001-FEATURE.md](../CLERK-001-FEATURE.md)
**Type:** feature
**Covers:** CLERK-001-R13, CLERK-001-R14, CLERK-001-R15, CLERK-001-R24, CLERK-001-R25, CLERK-001-S04
**Automates:** CLERK-001-Q09 steps 1 and 3, CLERK-001-Q11
**Depends on:** CLERK-001-T02
**Estimate:** 60 min
**Tier:** t3. The task covers the `[security]` requirement CLERK-001-R25 and the security case CLERK-001-S04.
**Patterns:** None.
**Invariants:** After `ProfileLinks.repair`, each link names a different profile that exists and has no link. A valid stored link stays, and the repair changes no field other than `linkedProfileID`. `ProfileLinks.checkLink` accepts a new link only when no rule of R15 or R24 breaks.
**Ready check:** Review agent (reviewer-t3), 2026-12-20. Design check: reviewer-t3, 2026-12-20.
**Done record:** 2026-12-20, commit a49094a, 134 code lines, 308 test lines, .agents/runs/CLERK-001-T06/, review: Approved (no findings), security: no Blocking or Major findings

## Goal

`ProfileLinks` in `ClerkModel` gives the settings that a profile uses, checks a new link, and repairs stored links. `SettingsStore` gets `setLink`, `updateOwnSettings`, `effectiveSettings`, and `repairLinks`, with the write rules of CLERK-001-T02.

## Requirements

**CLERK-001-R13** While the switch is on, the app must use the shared settings of the selected profile.

- Shared setting: the classification mode and the model.
- Shared setting: the categories, the learned rules, and the name lists.
- Shared setting: the page and OCR settings, and the background watch setting.

**CLERK-001-R14** When the user changes a setting of a profile, each profile linked to it must use the changed setting at once. A PDF in progress must finish with the old setting.
**Why:** Spec section 4.2 says that a linked profile gets a change at once. A change in the middle of a PDF can give a mixed result.

**CLERK-001-R15** The app must not let the user link a profile to a profile that has a link.

**CLERK-001-R24** The app must not let the user link a profile that other profiles link to.

- Example: "Work" links to "Personal". "Personal" cannot link to "Taxes".

**CLERK-001-R25** [security] If a stored link is not valid, then the app must turn off that link and show a message.

- Not valid: a link to a missing profile.
- Not valid: a link to a linked profile.
- Not valid: a link that is part of a loop.

**CLERK-001-S04** (security case) Tampered links. In the profile store, make a loop of three links, and a link to an unknown UUID. Expected: the app turns off each bad link, shows a message, and does not stop or hang.

## Current state

- `ClerkKit/Sources/ClerkModel/Profile.swift` (added by CLERK-001-T02): `Profile.linkedProfileID: UUID?` and `Profile.ownSettings: ProfileSettings`. The link is stored, but no code reads it.
- `ClerkKit/Sources/ClerkModel/ProfileSettings.swift` (added by CLERK-001-T02): `ProfileSettings` holds each shared setting of R13 that exists now: `text`, `mode`, `ollamaAddress`, `watchInBackground`, `categories`.
- `ClerkKit/Sources/ClerkStorage/SettingsStore.swift` (added by CLERK-001-T02): `actor SettingsStore` with `load()`, `addProfile`, `renameProfile`, the private `loadIfNeeded()`, and the private atomic `write(_:)`. `addProfile` copies `draft.linkedProfileID` with no check.
- `ClerkKit/Sources/ClerkStorage/SettingsReader.swift` (added by CLERK-001-T02): the read-only reader of the command-line tool.
- `ClerkKit/Sources/ClerkModel/ProfileLinks.swift` (scaffold, added with this task): the public types and the signatures of `ProfileLinks`, with bodies that do nothing.
- `ClerkKit/Sources/ClerkStorage/SettingsStoreLinks.swift` (scaffold, added with this task): an extension of `SettingsStore` with the 4 new methods, with bodies that do nothing.
- `SettingsStoreError.linkRefused(LinkError)` (scaffold, added with this task) is in `SettingsStore.swift`.
- `ClerkKit/Tests/ClerkStorageTests/LinkedSettingsTests.swift`: the acceptance tests of this task. They compile and fail.

## Changes

- `ClerkKit/Sources/ClerkModel/ProfileLinks.swift`: keep the types `LinkError`, `InvalidLinkReason`, and `TurnedOffLink` as the scaffold has them. Write the 3 bodies of `enum ProfileLinks`. [src: CLERK-001-R13, CLERK-001-R15, CLERK-001-R24, CLERK-001-R25]
    - `static func effectiveSettings(of profile: Profile, in profiles: [Profile]) -> ProfileSettings`. Return the `ownSettings` of the source when all 3 conditions are true. The profile has a `linkedProfileID`. The ID is not the profile's own ID. The source is in `profiles` and has no `linkedProfileID`. Otherwise return `profile.ownSettings`. [src: CLERK-001-R13, CLERK-001-R25]
    - `static func checkLink(profileID: UUID, to sourceID: UUID, in profiles: [Profile]) throws(LinkError)`. Check in this order, and throw the first error. `profileID == sourceID`: `.selfLink`. No profile has `sourceID`: `.sourceNotFound(sourceID)`. The source has a link: `.sourceHasLink(sourceID)`. A profile in `profiles` has `linkedProfileID == profileID`: `.profileIsLinkedTo(profileID)`. [src: CLERK-001-R15, CLERK-001-R24]
    - `static func repair(_ profiles: [Profile]) -> (profiles: [Profile], turnedOff: [TurnedOffLink])`. Judge each link against the input, not against a half-repaired list. A link is part of a loop when the chain of links from its source comes back to the profile, in `profiles.count` steps or fewer. A self link is a loop. [src: CLERK-001-R25, CLERK-001-S04]
    - The reason of each bad link, in this order of checks: `.loop`, then `.missingSource`, then `.linkedSource` when the source has a link. A profile that links to a profile in a loop, but is not in the loop, gets `.linkedSource`, not `.loop`. [src: CLERK-001-R25]
    - For each bad link, set `linkedProfileID` to `nil`, and add one `TurnedOffLink` with the stored source ID and the reason. Keep the order of `profiles` in both results. Change no other field. [src: CLERK-001-R25]
    - The loop walk stops after `profiles.count + 1` steps, so a loop never hangs the walk (CLERK-001-S04). [src: CLERK-001-S04]
- `ClerkKit/Sources/ClerkStorage/SettingsStoreLinks.swift`: write the 4 bodies. Each write uses `write(_:)` of `SettingsStore.swift`, and changes `profiles` only after the write succeeds. Each method calls `loadIfNeeded()` first. Change `write(_:)` and `loadIfNeeded()` from `private` to internal access (no keyword), so the extension in the other file can call them. Change the declaration of `profiles` from `public private(set) var` to `public internal(set) var`, so the extension can assign it. The read access stays public, and code outside `ClerkStorage` cannot assign it. [src: CLERK-001-R14, CLERK-001-R15, CLERK-001-R24, CLERK-001-R25]
    - `func setLink(profileID: UUID, to sourceID: UUID?) throws(SettingsStoreError) -> Profile`. Unknown `profileID`: `.profileNotFound(profileID)`. `sourceID` `nil`: set the link to `nil`, keep `ownSettings`, and write. Otherwise call `ProfileLinks.checkLink` with the profiles. A `LinkError` becomes `.linkRefused(error)`, and nothing is written. Then set the link and write. [src: CLERK-001-R15, CLERK-001-R24]
    - `func updateOwnSettings(profileID: UUID, to settings: ProfileSettings) throws(SettingsStoreError) -> Profile`. Unknown ID: `.profileNotFound`. Replace `ownSettings`, write, and return the profile. [src: CLERK-001-R14]
    - `func effectiveSettings(profileID: UUID) throws(SettingsStoreError) -> ProfileSettings`. Unknown ID: `.profileNotFound`. Return `ProfileLinks.effectiveSettings(of:in:)` with `profiles`. Compute it on each call. Do not cache it, so a change to the source shows at once (R14). [src: CLERK-001-R13, CLERK-001-R14]
    - `func repairLinks() throws(SettingsStoreError) -> [TurnedOffLink]`. Call `ProfileLinks.repair(profiles)`. When `turnedOff` is empty, write nothing and return `[]`. Otherwise write the repaired profiles, then return `turnedOff`. CLERK-006 calls it when the app opens. CLERK-001-T10 shows one message for each item. [src: CLERK-001-R25, CLERK-001-S04]
- `ClerkKit/Sources/ClerkStorage/SettingsStore.swift`: keep `case linkRefused(LinkError)` in `SettingsStoreError`. In `addProfile`, after step 2 and before step 3, when `draft.linkedProfileID` is not `nil`, call `ProfileLinks.checkLink` with a new UUID as `profileID`. A `LinkError` becomes `.linkRefused(error)`. Nothing is written. [src: CLERK-001-R15]

## Data and examples

Stored profiles before `repairLinks()`, in file order. `X` is an ID that no profile has.

| Profile | `linked_profile_id` | Result |
| --- | --- | --- |
| Missing | `X` | Off, `.missingSource` |
| Personal | none | No change |
| Work | Personal | No change |
| Chain | Work | Off, `.linkedSource` |
| LoopA | LoopB | Off, `.loop` |
| LoopB | LoopA | Off, `.loop` |
| Self | Self | Off, `.loop` |

`repairLinks()` returns 5 `TurnedOffLink` items in the order of the rows. `settings.json` then has a `linked_profile_id` key only for Work. Each `own_settings` stays the same.

## Errors

- A new link to a linked profile: throws `.linkRefused(.sourceHasLink(sourceID))`. No file is written. [src: CLERK-001-R15]
- A new link from a profile that others link to: throws `.linkRefused(.profileIsLinkedTo(profileID))`. No file is written. [src: CLERK-001-R24]
- A new link to the profile itself: `.linkRefused(.selfLink)`. To an unknown ID: `.linkRefused(.sourceNotFound(sourceID))`. [src: new]
- `addProfile` with a `linkedProfileID` that breaks a rule: the same `.linkRefused` errors. No file is written. [src: CLERK-001-R15]
- A failed write in each new method: `.writeFailed(path:)`, and `profiles` keeps the last saved profiles, as in CLERK-001-T02. [src: CLERK-001-R31]

## Controls

**Access:** The User role changes links and settings through `SettingsStore`. The Command-line tool role reads the links through `SettingsReader` only, and gets the effective settings with `ProfileLinks.effectiveSettings`. [src: CLERK-001 **Actors**]
**Input:** `linked_profile_id` in `settings.json` is untrusted (SEC trust boundary "the stored profile data"). `effectiveSettings` never follows a link to a missing, linked, or own profile. `repair` turns off each such link. A loop walk stops after `profiles.count + 1` steps. [src: CLERK-001-R25, CLERK-001-S04]
**Output:** None. The methods return values to Swift callers and show nothing.
**Data:** No new Personal field. The store writes no log line.
**Limits:** The loop walk does `profiles.count + 1` steps or fewer for each profile. [src: CLERK-001-S04]

## Acceptance tests

**Test file:** `ClerkKit/Tests/ClerkStorageTests/LinkedSettingsTests.swift`
**Run:** `swift test --package-path ClerkKit --filter LinkedSettingsTests`

Each store test makes a new temporary folder as `containerURL`, and deletes it at the end.

1. `linkedProfileUsesSourceSettingsAtOnce`
    - Kind: example
    - Automates: CLERK-001-Q09 step 1
    - Given: the store saved "Personal" and "Work", and `setLink` linked "Work" to "Personal".
    - When: `updateOwnSettings` gives "Personal" `firstPages` 5, `mode` `.online`, `watchInBackground` true, and the first category unchecked.
    - Then: `effectiveSettings` of "Work" is equal to the new settings of "Personal". The `ownSettings` and folder paths of "Work" do not change. `SettingsReader` gives the same link and the same effective settings.
    - Then: after `setLink(profileID:to: nil)`, "Work" uses its own settings again.
2. `linkToLinkedOrLinkedToProfileIsRefused`
    - Kind: example
    - Automates: CLERK-001-Q09 step 3
    - Given: "Personal", "Work", and "Taxes", with "Work" linked to "Personal".
    - When: `setLink` links "Taxes" to "Work", "Personal" to "Taxes", "Taxes" to itself, and "Taxes" to an unknown ID. `addProfile` saves "Home" linked to "Work".
    - Then: the errors are `.sourceHasLink(Work)`, `.profileIsLinkedTo(Personal)`, `.selfLink`, `.sourceNotFound(unknown)`, and `.sourceHasLink(Work)`, each in `.linkRefused`. The bytes of `settings.json` do not change.
3. `storedBadLinksAreTurnedOffAndSaved`
    - Kind: example
    - Automates: CLERK-001-Q11
    - Given: `settings.json` with the 7 profiles of **Data and examples**.
    - When: `repairLinks()` runs 2 times.
    - Then: the first run returns the 5 items of **Data and examples**, in that order. `SettingsReader` gives a link only for "Work". Each `ownSettings` is the same as before. The second run returns `[]`, and the bytes of the file do not change.
4. `repairLeavesOnlyValidLinks`
    - Kind: property
    - Given: 300 lists of 1 to 8 profiles from the seeded generator `0xC1E7_0006`. Each link is none, a random profile including itself, or an unknown ID.
    - When: `ProfileLinks.repair` runs on each list, and again on its result.
    - Then: for each input, each link that stays names a different profile with no link. Each valid stored link stays, and each bad link is off with one `TurnedOffLink` with its reason. No other field changes. The second repair changes nothing.
5. `checkLinkAndEffectiveSettingsFollowTheRules`
    - Kind: property
    - Given: 200 lists of 1 to 8 profiles with valid links only, from the seeded generator `0xC1E7_0016`.
    - When: `effectiveSettings` runs for each profile, and `checkLink` runs for each profile with each profile and an unknown ID as the source.
    - Then: for each input, a linked profile gets the `ownSettings` of its source, and other profiles get their own. `checkLink` throws the first error in the order of **Changes**, or no error when no rule breaks.

## Keep working

- `ClerkKit/Tests/ClerkStorageTests/SettingsStoreTests.swift`: all tests pass, with no change to the file.
- `ClerkKit/Tests/ClerkModelTests/ProfileNameTests.swift`: all tests pass, with no change to the file.
- The signatures of `addProfile`, `renameProfile`, `load()`, and `SettingsReader.profiles()` do not change.

## Not in this task

- The copy of the settings when a link is turned off by the user, and the remove of a source profile (R21, R27). Done in CLERK-001-T07.
- A PDF in progress that finishes with the old setting (second sentence of R14). The engine reads one `ProfileSettings` value at the start of each PDF. Done in CLERK-001-T08.
- The switch, the link list, and the messages on screen (R12, R25 message). Done in CLERK-001-T09 and CLERK-001-T10.
- The call to `repairLinks()` when the app opens. Done in CLERK-006.
- The learned rules and the name lists of R13. They are added to `ProfileSettings` by CLERK-003 and CLERK-008. They are then shared with no change to this code.

## Questions

**Q1** (author, 2026-12-20) Gap: "turn off that link and show a message". The text does not say if the profile gets a copy of the source settings.
Answer (coordinator): No copy. The profile keeps its own stored settings. Added to **Errors**. The owner can ask for a copy in a later task.

## Work log

Add a row when a session ends before the task is done, and when an approach fails. The next session reads this log first, so that it does not try a failed approach again.

| Date | What was tried | Result | Next step |
| --- | --- | --- | --- |
