# CLERK-003-TASKS: Classification modes and model providers

The task map for the feature, in build order.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Feature:** [CLERK-003-FEATURE.md](CLERK-003-FEATURE.md)

## Project facts

- Source folders: `ClerkKit/Sources/<component>/`, as in `docs/project/architecture.md`.
- Test command for `ClerkKit`: `swift test --package-path ClerkKit`. It works with the Command Line Tools and Swift Testing.
- App folder: `App/PDFilingClerk/`. App tasks need Xcode. Xcode 27.3 is installed on the build Mac (preflight, 2026-12-20).
- Test command for app tasks: `xcodebuild test -project App/PDFilingClerk.xcodeproj -scheme PDFilingClerk`.
- Main component: `ClerkClassify`.
- A **Depends on** cell can name a task of another feature. Build that task first.
- Read these sections of `docs/project/architecture.md` before you start: "Build layout", "Model clients", "Shared state and locks". They give all the rules of the decision records.

## Tasks

| Task | Title | Result | Covers | Depends on | Estimate | Tier | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CLERK-003-T01 | Offline mode and model settings | Each profile offers Offline, Online, and Local Rules, with Offline as the default. Offline sends each request to a loopback Ollama address, lists the installed models, and checks the connection. Each setting works with the keyboard and VoiceOver. | CLERK-003-R01, CLERK-003-R02, CLERK-003-R03, CLERK-003-R04, CLERK-003-R05, CLERK-003-R24, CLERK-003-R25, CLERK-003-S05 | CLERK-001-T02 | 1 day | t3 | Draft |
| CLERK-003-T02 | Request and result validation | Each request asks for one result and sends the category names and the name lists. Each result passes validation, or the app reports `invalid_result`. The PDF text is only data. | CLERK-003-R13, CLERK-003-R14, CLERK-003-R17, CLERK-003-R33, CLERK-003-S04 | CLERK-003-T01 | 60 min | t3 | Draft |
| CLERK-003-T03 | Ollama client | Retired. Merged into CLERK-003-T01. | None. | CLERK-003-T02 | 60 min | t2 | Retired |
| CLERK-003-T04 | Hosted services and API keys | Online mode supports the four services. Each API key is only in the Keychain, and Settings shows only Saved, with Replace and Remove. An OpenAI-compatible URL needs HTTPS or a loopback address. Builds in milestone 2. | CLERK-003-R06, CLERK-003-R07, CLERK-003-R11, CLERK-003-R28, CLERK-003-S03, CLERK-003-S05, CLERK-003-S07 | CLERK-003-T02 | 60 min | t4 | Draft |
| CLERK-003-T05 | Model failures | A model that does not answer or is not available turns processing off, and the PDF stays in the ingest folder. A refused or missing key stops processing and asks for the key. | CLERK-003-R20, CLERK-003-R21, CLERK-003-R31 | CLERK-003-T02 | 45 min | t2 | Draft |
| CLERK-003-T06 | Hosted-service warning and consent | A hosted service gets no data before the user accepts its warning. A refused warning keeps the previous mode. A changed URL asks again. The command-line tool sends nothing without consent. Builds in milestone 2. | CLERK-003-R08, CLERK-003-R09, CLERK-003-R10, CLERK-003-R23, CLERK-003-R26, CLERK-003-R27, CLERK-003-S01, CLERK-003-S02, CLERK-003-S06 | CLERK-003-T04 | 60 min | t4 | Draft |
| CLERK-003-T07 | Name lists | Each request sends the name lists of the profile. After a successful filing, the app adds each new name to the lists. Builds in milestone 2. | CLERK-003-R18, CLERK-003-R19 | CLERK-003-T02 | 45 min | t2 | Draft |
| CLERK-003-T08 | Local Rules mode | In Local Rules mode, the classifier sends no request and returns the result of the learned rules. Builds in milestone 2, after CLERK-008-T04. | CLERK-003-R12 | CLERK-003-T02, CLERK-008-T04 | 30 min | t2 | Draft |
| CLERK-003-T09 | Model settings screen | Retired. Merged into CLERK-003-T01, CLERK-003-T04, and CLERK-003-T06. | None. | CLERK-003-T06, CLERK-006-T04 | 60 min | t3 | Retired |

**Plan estimate:** Milestone 1 builds 3 open tasks of this map: CLERK-003-T01, CLERK-003-T02, CLERK-003-T05. They need 13 agent runs, at 3 runs for each task of `t0` to `t2` and 5 runs for each task of `t3` and `t4`. 4 open tasks build in milestone 2.

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-20 | Re-planned the Draft tasks under the adopted framework rules. Merged small tasks and removed retired requirements. Added the new requirements, and the `S` IDs in **Covers**. Retired CLERK-003-T03 and CLERK-003-T09. CLERK-003-T08 waits for milestone 2. Done tasks did not change. | Necessity review of the feature, and the adopted task rules: larger low-risk tasks, and `S` IDs in the map. Owner approval: pending. |
| 2026-12-20 | Milestone 1 now holds only the core path of the feature. The other open tasks build in milestone 2. | The owner cut milestone 1 to the core path. Owner approval: 2026-12-20. |
