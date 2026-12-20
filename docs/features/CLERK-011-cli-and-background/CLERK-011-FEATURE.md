# CLERK-011-FEATURE: Command-line tool and background watching

A command-line tool runs the same engine as the app. A shared background job checks the watched ingest folders about once a minute.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../../app-documentation/PDFiling_Clerk_Spec.md), sections 6, 19, and 21.4
**Goals:** CLERK-G01, CLERK-C02

## Goal

PDFs are filed while the app is closed, and the user can run or check the filing from Terminal. Only one run occurs at a time.

## Digest and open items

**Digest:**
- Each profile has a **Watch this folder in the background** checkbox, off by default.
- One background job serves all watched profiles. It checks every 60 seconds. The interval is a setting, from 30 to 3,600 seconds.
- An idle check finds no PDF and exits with no archive scan, no OCR, and no model request.
- While the app is open and processing is off or pausing, a scheduled check exits. The job stays installed.
- One run lock covers the app, a manual command-line run, and a scheduled check.
- The command-line tool can run, resume, show the status, and check the model connection. A manual run does not need the watch checkbox.
- The tool never changes the settings, and uses documented exit codes.

None.

## Scope

**Included:**

- The background watch setting of each profile, and the shared background job.
- Scheduled checks, the shared processing state, and the run lock.
- The manual commands of the command-line tool.

**Not included:**

- The engine and the log. Reason: CLERK-004.
- The Start switch and the processing state in the app. Reason: CLERK-006.
- The undo lock and holds. Reason: CLERK-009.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Turn background watching on and off, set the interval, and run commands. | Start a second run while one runs. |
| Background job | Run scheduled checks for watched profiles. | Process while the app is open and processing is off. |
| Command-line tool | Run, resume, show the status, and check the connection. | Change the settings, or use a hosted service with no consent. |
| App | Install and remove the job, and show its state. | Change the queue when the job is removed. |

## Data

**Entity:** `profile` (changed: CLERK-001 owns it)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `watch_in_background` | Boolean | Yes | Default false. | Internal |

**Entity:** `run_lock` (new, shared)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `holder` | enumeration | No | `app`, `manual_run`, or `scheduled_check`. | Internal |
| `process_id` | integer | No | The process that holds the lock. | Internal |
| `started_at` | date and time | No | The time the lock was taken. | Internal |

**Entity:** `watch_settings` (new)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `interval_seconds` | integer | Yes | 30 to 3,600. Default 60. | Internal |
| `last_summary` | record | No | Start and end time, and the count of each outcome for each profile. Kept until the next run. | Personal |
| `job_state` | enumeration | Yes | `not_installed`, `active`, `paused_by_app`, `waiting_for_approval`, or `error`. | Internal |

**States:**

| State | Event | Next state | Who |
| --- | --- | --- | --- |
| `not_installed` | The user turns on the first watch checkbox, and macOS asks for approval. | `waiting_for_approval` | User |
| `not_installed` | The user turns on the first watch checkbox, and macOS needs no approval. | `active` | User |
| `waiting_for_approval` | The user approves the job in System Settings. | `active` | User |
| `not_installed` or `waiting_for_approval` | macOS refuses to register the job. | `error` | App |
| `error` | The user turns the watch checkbox off, then on. | `waiting_for_approval` or `active` | User |
| `active` or `paused_by_app` | A settings restore (CLERK-012-R12). | `not_installed` | App |
| `active` | The app is open and processing is off. | `paused_by_app` | App |
| `paused_by_app` | Processing turns on, or the app quits. | `active` | App |
| `active` | The user turns off the last watch checkbox. | `not_installed` | User |

## Requirements

**CLERK-011-R01** The app must give each profile a **Watch this folder in the background** checkbox, off by default.

**CLERK-011-R02** The app must show this text next to the checkbox: "Checks this folder about once a minute while you're logged in. Files are processed using this profile's settings. If the app is open and processing is Off, the check skips filing."

- When the interval is not 60 seconds, "about once a minute" changes to "about every [interval]".

**CLERK-011-R03** When the user turns on a watch checkbox, the app must enable the profile, and install the job if it is not installed.

**CLERK-011-R04** The app must register one shared background job for all watched profiles, as a LaunchAgent in the app bundle with `SMAppService`.

**CLERK-011-R05** When the user turns off a watch checkbox, scheduled filing must stop for that profile only.

**CLERK-011-R06** When the user turns off the last watch checkbox, the app must remove the job after the current PDF, and keep the queue.

**CLERK-011-R07** The app must show the job state next to each checked watch checkbox, with the next step for `waiting_for_approval` and `error`.

- `waiting_for_approval`: "Allow PDFiling Clerk in System Settings > General > Login Items."
- `error`: "The background check could not start. Turn the checkbox off and on again."

**CLERK-011-R08** The job must start a check every `interval_seconds`, with 60 seconds as the default.
**Why:** Spec section 16. The owner accepted the default.

**CLERK-011-R28** The Settings window must let the user set `interval_seconds` from 30 to 3,600.
**Why:** Author limits. A shorter interval uses power for no benefit. A longer one delays filing by more than one hour.

**CLERK-011-R09** The job must make each check read the shared processing state and the run lock before it reads the profiles.

**CLERK-011-R10** If the app is open and the state is `off` or `pausing`, then the check must exit with no processing.

**CLERK-011-R11** If another process holds the run lock, then the check must exit and leave the queue for the next check.

**CLERK-011-R12** When no watched ingest folder has an eligible PDF, the check must exit with no archive scan, no OCR, and no model request.
**Why:** Quality target CLERK-N02.

**CLERK-011-R13** When a check finds work, it must take the run lock, then process one PDF at a time with the shared engine and settings.

**CLERK-011-R14** When a check starts each PDF, it must verify again the processing state, the undo lock, and the watch setting of the profile.

**CLERK-011-R29** If a verification fails, then the check must write the summary, release the run lock, and exit. The other PDFs stay.

**CLERK-011-R15** When the queue is empty, the check must write a summary to the log, release the run lock, and exit.

**CLERK-011-R16** The run lock must allow only one run at a time across the app, a manual command-line run, and a scheduled check.

**CLERK-011-R17** If the process that holds the run lock no longer runs, then the next run must take the lock and start crash recovery first.

**CLERK-011-R18** When the app quits normally, or the tool verifies that the app is not running, scheduled checks must process the watched profiles again.

- After a crash of the app, the process of `app_process_id` (CLERK-006) no longer runs. The check treats the app as closed.

**CLERK-011-R19** The command-line tool must have the commands `run`, `resume`, `status`, and `check-connection`.

**CLERK-011-R20** When the user starts `run`, the tool must process the enabled profiles until the queues are empty, show a summary, and stop.

- `run --profile [name]` processes only that profile.
- A manual run does not need the watch checkbox. It runs also when the app is open and processing is off.

**CLERK-011-R30** If another run holds the run lock, then `run` and `resume` must refuse, and give the holder.

**CLERK-011-R31** When the user starts `resume`, the tool must continue the last run that stopped early, and add to its summary.

**CLERK-011-R32** When the user starts `check-connection`, the tool must test the model of each enabled profile, and show the result of each.

**CLERK-011-R21** The `status` command must show the processing state, the holder of the run lock, the eligible PDFs that wait in each profile, and `last_summary`.

**CLERK-011-R22** [security] The command-line tool and the job must read the settings of the app, and must never change them.

**CLERK-011-R23** If the undo lock is held, then the command-line tool must refuse each run, and give the reason.

**CLERK-011-R24** The command-line tool must use the exit codes in the Exit code table, and list them in `--help`.

| Code | Meaning |
| --- | --- |
| 0 | Success. |
| 1 | Wrong command or option. |
| 2 | Another run holds the run lock. |
| 3 | The undo lock is held. |
| 4 | A model is not available, or a hosted service has no consent. |
| 5 | A folder or a log cannot be opened or written. |
**Why:** The `cli` skill. Scripts and agents read the exit code.

**CLERK-011-R25** [security] The command-line tool must never print an API key or document text.

- The tool can print filenames, paths, outcomes, and the logged reasons.

**CLERK-011-R26** [security] The job and the command-line tool must open only the folders of the saved profiles.
**Why:** Constraint CLERK-C03. The tool and the job use the same folder access as the app (CLERK-001-O02).

**CLERK-011-R27** When a check or a manual run files a PDF, the app must add the result to Recent Activity.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | Removed open item CLERK-011-O01. | Owner decision in CLERK-001-O02. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Actors, the Data section, R02, R07, R14, R18, R20, R21, R24, and R25. Added R28 to R32. The feature keeps 32 requirements. | Clarity check. |
| 2026-12-19 | The feature keeps 27 requirements. | The job, the run lock, and the command-line tool share the same state. A split would put the lock rules in two features. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-001-FEATURE](../CLERK-001-filing-profiles/CLERK-001-FEATURE.md) | Depends on | Gives the profiles and their folder access. |
| [CLERK-003-FEATURE](../CLERK-003-classification/CLERK-003-FEATURE.md) | Related | Gives the consent rule of the command-line tool. |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Depends on | Gives the engine, the stable-file rule, and crash recovery. |
| [CLERK-006-FEATURE](../CLERK-006-processing-control/CLERK-006-FEATURE.md) | Depends on | Writes the shared processing state, and shows Recent Activity. |
| [CLERK-009-FEATURE](../CLERK-009-review-and-undo/CLERK-009-FEATURE.md) | Related | Owns the undo lock and the holds. |
