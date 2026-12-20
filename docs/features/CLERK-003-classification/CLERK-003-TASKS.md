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
| CLERK-003-T01 | Model settings | Offline is the default. `ollama_address` accepts only loopback hosts. `compatible_url` accepts only HTTPS or loopback. | CLERK-003-R01, CLERK-003-R03, CLERK-003-R11 | CLERK-001-T02 | 45 min | t3 | Draft |
| CLERK-003-T02 | Request and validation | The request holds only the sample, categories, and name lists. A result outside its limits is refused. PDF text never becomes an instruction. | CLERK-003-R10, CLERK-003-R13, CLERK-003-R14, CLERK-003-R17 | CLERK-003-T01 | 60 min | t3 | Draft |
| CLERK-003-T03 | Ollama client | The client lists installed models, sends a request, and reports "Ollama is not running" or a timeout after 120 seconds. | CLERK-003-R02, CLERK-003-R04, CLERK-003-R25 | CLERK-003-T02 | 60 min | t2 | Draft |
| CLERK-003-T04 | Hosted clients | The Anthropic, OpenAI, Gemini, and compatible clients send the request and return a result, against recorded responses. | CLERK-003-R06 | CLERK-003-T02 | 60 min | t2 | Draft |
| CLERK-003-T05 | Retries and failures | An invalid result gets one retry. A rate limit waits up to 60 seconds. A failure turns processing off and keeps the PDF. | CLERK-003-R15, CLERK-003-R16, CLERK-003-R20, CLERK-003-R21, CLERK-003-R22, CLERK-003-R31, CLERK-003-R32 | CLERK-003-T03 | 60 min | t2 | Draft |
| CLERK-003-T06 | API keys and consent | Keys are only in the Keychain. No request goes to a service without consent. A changed URL needs consent again. | CLERK-003-R07, CLERK-003-R09, CLERK-003-R23, CLERK-003-R27 | CLERK-003-T04 | 60 min | t4 | Draft |
| CLERK-003-T07 | Name lists | After a filing, new names are added once, ignoring case. A full list sends the names used most recently. | CLERK-003-R18, CLERK-003-R19, CLERK-003-R29, CLERK-003-R30 | CLERK-003-T02 | 45 min | t2 | Draft |
| CLERK-003-T08 | Local Rules mode | In Local Rules mode, the classifier sends no request and returns the result of the learned rules. | CLERK-003-R12 | CLERK-003-T02, CLERK-008-T04 | 30 min | t2 | Draft |
| CLERK-003-T09 | Model settings screen | The screen shows the modes, the models, **Check Connection**, the warning, and "Saved" for a key, with the keyboard only. | CLERK-003-R05, CLERK-003-R08, CLERK-003-R24, CLERK-003-R26, CLERK-003-R28 | CLERK-003-T06, CLERK-006-T04 | 60 min | t3 | Draft |

The **Tier** is the model tier, `t0` to `t4`. The `docs-tasks` skill's `references/tiers.md` has the rules.

## Not in this feature

- See the **Not included** list in the feature spec. Each item names the feature that does it.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
