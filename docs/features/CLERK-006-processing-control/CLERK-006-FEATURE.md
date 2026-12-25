# CLERK-006-FEATURE: Processing control and Recent Activity

The main window lets the user start and pause processing, shows progress, and shows a scrolling list of recent results.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), sections 5, 6.3, and 18
**Goals:** CLERK-G01

## Goal

The user controls when filing occurs, sees that the app works while PDFs arrive, and can spot-check each result.

## Digest and open items

**Digest:**
- Opening the app does not start processing. One Start switch controls all enabled profiles.
- Turning Start off pauses after the current PDF.
- The main window shows the current file, the counts, the new folders, and the files that need attention.
- Start takes the shared run lock. If another run holds it, Start waits for it.
- Recent Activity lists the last 200 events, newest first, and keeps them after a restart. Review actions and undos also add rows.
- Each row shows the time, the profile, the original filename, the outcome, and the reason. A filed row also shows the category and the new name.
- A row opens its Filing Log entry, and can show the file in Finder.
- An error that turns processing off shows as a window banner with the next step.
- Quitting waits for the current PDF. VoiceOver does not read each new row.

None.

## Scope

**Included:**

- The Start switch and the processing states.
- The progress area of the main window.
- The Recent Activity list.
- Window banners for errors that stop processing.
- The shared processing state that the command-line tool reads.

**Not included:**

- Scans and filing. Reason: CLERK-004.
- The Filing Log and review. Reason: CLERK-009.
- Scheduled checks. Reason: CLERK-011.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Turn Start on and off. Scroll and select Recent Activity rows. | Start processing during an undo. |
| Command-line tool | Read the processing state. | Change the processing state of the app. |

## Data

**Entity:** `processing_state` (new, shared with the command-line tool)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `state` | enumeration | Yes | `off`, `on`, or `pausing`. | Internal |
| `app_running` | Boolean | Yes | True while the app is open. | Internal |
| `app_process_id` | integer | No | The process of the app. `app_running` is valid only while this process runs. | Internal |

**Entity:** `activity_event` (new)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `time` | date and time | Yes | The time of the result. | Internal |
| `profile_name` | text | Yes | The profile name at that time. | Personal |
| `original_filename` | text | Yes | The name in the ingest folder. | Personal |
| `outcome` | enumeration | Yes | `filed`, `possible_duplicate`, `needs_review`, `password_protected`, `error`, or `undone`. | Internal |
| `category` | text | No | For `filed`. | Internal |
| `new_filename` | text | No | For `filed`. | Personal |
| `reason` | text | Yes | The reason from the log. | Personal |
| `operation_id` | UUID | Yes | The log operation. | Internal |

**States:**

| State | Event | Next state | Who |
| --- | --- | --- | --- |
| `off` | The user turns Start on. | `on` | User |
| `on` | The user turns Start off while a PDF is in progress. | `pausing` | User |
| `on` | The user turns Start off with no PDF in progress. | `off` | User |
| `pausing` | The current PDF finishes. | `off` | App |
| `on` | The engine turns processing off for an error in the Banner table. | `off` | App |
| `on` or `pausing` | The user selects Undo Filing (CLERK-009). | `pausing`, then `off` | User |

## Requirements

**CLERK-006-R01** When the app opens, the app must set `state` to `off`.

**CLERK-006-R02** The main window must have one **Start** switch that controls all enabled profiles.

**CLERK-006-R03** When the user turns Start on, the app must take the run lock (CLERK-011), and the engine must process the enabled profiles.

**CLERK-006-R25** If another run holds the run lock, then the app must show "A command-line run or a scheduled check is filing. Start continues when it ends.", and wait.

**CLERK-006-R26** If no profile is enabled, then the app must keep `state` `off`, and show "No profile is enabled. Turn on a profile in Settings."

**CLERK-006-R27** When `state` becomes `off`, the app must release the run lock.

**CLERK-006-R04** When the user turns Start off during a PDF, the app must set `state` to `pausing` and finish the current PDF.

**CLERK-006-R05** While `state` is `pausing`, the app must show "Pausing after the current PDF".

**CLERK-006-R06** While processing is on, the main window must show the current filename and the profile name.

**CLERK-006-R07** The main window must show the counts of the current run: processed, filed, need attention, and waiting.

- The current run starts when the user turns Start on. The counts reset then.
- Need attention: PDFs that went to a reserved folder, or that had an `error`.
- Waiting: eligible PDFs in the queue of the enabled profiles.

**CLERK-006-R08** The main window must list the folders that the current run created, and the files that need attention.

**CLERK-006-R09** When `state` or `app_running` changes, the app must write the new value where the command-line tool can read it.

**CLERK-006-R10** When the user quits while a PDF is in progress, the app must show "Finishing the current PDF before quitting", finish the PDF, then quit.

**CLERK-006-R11** The main window must show a **Recent Activity** list, newest first.

**CLERK-006-R12** The Recent Activity list must keep the last 200 events, also after the app quits and opens again.
**Why:** Author default, accepted with the spec on 2026-12-19. 200 rows cover a long session.

**CLERK-006-R13** The app must show in each row the time, the profile, the original filename, the outcome, and the reason.

**CLERK-006-R14** Where the outcome is `filed`, the row must also show the category and the new filename.

**CLERK-006-R15** When the engine reports a result, or the user completes a review action or an undo, the app must add the row at once.

**CLERK-006-R16** While the user reads older rows, the list must not change the scroll position.

**CLERK-006-R17** When the user opens a row, the app must open the Filing Log with that entry selected (CLERK-009-R26).

**CLERK-006-R18** The app must give each row a **Show in Finder** action that shows the current location of the PDF.

- If the PDF is no longer at the logged path, the action is not available, and the row says "File moved or deleted".

**CLERK-006-R19** The app must not announce each new row with VoiceOver, and must update the accessibility label of the list with the count.
**Why:** The `ui-notifications` skill. Many announcements make VoiceOver hard to use.

**CLERK-006-R20** If an error turns processing off, then the app must show a window banner with the text in the Banner table.

| Cause | Banner text |
| --- | --- |
| Log cannot be written (CLERK-004-R25) | "The log cannot be written in the ingest folder of [profile]. Check the folder permissions, then turn Start on." |
| Model not available (CLERK-003-R20) | "[model] is not available. Check that it runs, then turn Start on." |
| API key refused or missing (CLERK-003-R21) | "[service] did not accept the API key. Check the key in Settings, then turn Start on." |
| Disk full (CLERK-004-R35) | "The disk of [folder] is full. Free some space, then turn Start on." |
| Folder access lost (CLERK-004-R35) | "PDFiling Clerk cannot open [folder]. Choose the folder again in Settings." |

**CLERK-006-R21** When the cause of a banner ends, the app must remove the banner.

**CLERK-006-R22** The app must let the user reach Start, the progress area, and each Recent Activity row with the keyboard only.
**Why:** Quality target CLERK-N04.

**CLERK-006-R23** While the app processes a PDF, the main window must continue to respond to user input.
**Why:** Quality target CLERK-N03.

**CLERK-006-R28** When Settings opens, the app must turn Start off, show at the top of each Settings page that sorting is paused, and turn Start on again when Settings closes if Start was on as it opened.
**Why:** Owner, 2026-12-24: the pause was not visible, and the user had to remember to turn Start on again.

**CLERK-006-R24** [security] The app must keep the Recent Activity events only in its own data container, and must never send them off the Mac.
**Why:** The events hold family filenames. Constraint CLERK-C04.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | The feature keeps 24 requirements. | The main window shows the processing state and its results together. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Data section, R03, R07, R10, R15, R17, R18, and R20. Added R25 to R27. The feature keeps 27 requirements. | Clarity check. |
| 2026-12-24 | Added CLERK-006-R28: the pause notice in Settings, and Start on again when Settings closes. | Owner request. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Depends on | Gives the results and the progress. |
| [CLERK-009-FEATURE](../CLERK-009-review-and-undo/CLERK-009-FEATURE.md) | Related | Shows the Filing Log entry of a row, and blocks Start during an undo. |
| [CLERK-011-FEATURE](../CLERK-011-cli-and-background/CLERK-011-FEATURE.md) | Related | Reads the processing state. |
