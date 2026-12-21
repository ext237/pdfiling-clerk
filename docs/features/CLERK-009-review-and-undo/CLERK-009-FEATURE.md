# CLERK-009-FEATURE: Filing Log, review, and undo

The Filing Log shows each result and each issue. The user reviews an issue with a PDF preview, and can undo a filing.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), sections 12 and 15
**Goals:** CLERK-G01, CLERK-G03

## Goal

The user fixes each PDF that the app did not file, and can reverse a wrong filing with no lost file.

## Digest and open items

**Digest:**
- The Filing Log has filters for profile, date range, and outcome, and an **Issues** filter.
- Selecting an issue shows the details and a PDF preview side by side. A possible duplicate shows both PDFs.
- The actions are **Keep and File**, **Delete the PDF** (to the Trash), and **Do Nothing**.
- The user can select several issues, and file them all with one Keep and File.
- A PDF that waits for a decision stays out of automatic processing.
- **Undo Filing** stops processing, takes the undo lock, and moves the PDF back to its ingest path.
- The restored PDF has a hold. It stays out of each run until the user releases the hold. The **On hold** filter finds it.

None.

## Scope

**Included:**

- The Filing Log window and its filters.
- Review of issues, and the three actions.
- Undo Filing, the undo lock, and holds.

**Not included:**

- The log file format and recovery of filings. Reason: CLERK-004.
- Recent Activity. Reason: CLERK-006.
- The run lock. Reason: CLERK-011.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Filter the log, review issues, take an action, undo a filing, and release a hold. | Delete an archived duplicate match from a duplicate review. |
| Engine and command-line tool | Read holds and the undo lock. | Process a PDF with a hold, or run during an undo. |

## Data

**Entity:** `hold` (new)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `id` | UUID | Yes | Unique. | Internal |
| `profile_id` | UUID | Yes | The profile. | Internal |
| `path` | text | Yes | The ingest path of the PDF. | Personal |
| `fingerprint` | text | Yes | SHA-256 of the PDF. | Internal |
| `reason` | enumeration | Yes | `undone`, or `recovery` from CLERK-004-R26. | Internal |
| `operation_id` | UUID | Yes | The log operation. | Internal |

**Entity:** `undo_lock` (new, shared with the command-line tool)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `held` | Boolean | Yes | True during an undo. | Internal |
| `operation_id` | UUID | No | The undo operation. | Internal |

**Entity:** `issue` (new, one for each log result that needs the user)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `operation_id` | UUID | Yes | The log operation. | Internal |
| `type` | enumeration | Yes | `possible_duplicate`, `needs_review`, `password_protected`, `error`, or `on_hold`. | Internal |
| `status` | enumeration | Yes | `open` or `resolved`. | Internal |
| `path` | text | Yes | The current path of the PDF. | Personal |

**States:**

| State | Event | Next state | Who |
| --- | --- | --- | --- |
| Open issue | The user selects Keep and File, and the filing succeeds. | Resolved | User |
| Open issue | The user selects Delete the PDF, and confirms. | Resolved | User |
| Open issue | The user selects Do Nothing. | Open issue | User |
| Filed | The user selects Undo Filing, and the move succeeds. | On hold | User |
| On hold | The user selects **Release Hold**. | Waiting | User |

## Requirements

**CLERK-009-R01** The Filing Log must have filters for profile, date range, and outcome.

**CLERK-009-R02** The Filing Log must have an **Issues** filter, and filters for possible duplicates, needs review, password-protected files, errors, and **On hold**.

**CLERK-009-R03** The Filing Log must show the path, the reason, and the current status of each issue.

**CLERK-009-R04** When the user selects an issue, the app must show the details and a PDF preview side by side.

**CLERK-009-R05** The details must show the reason, the original location, and the proposed or actual destination.

**CLERK-009-R06** Where the issue is a possible duplicate, the app must show the new PDF and the archived match side by side.

**CLERK-009-R07** If a preview is not available, then the app must show the reason in place of the preview.

**CLERK-009-R08** The app must name the affected file in each action, and offer only the actions in the Actions table.

| Issue type | Actions |
| --- | --- |
| `possible_duplicate`, `needs_review`, `password_protected` | Keep and File, Delete the PDF, Do Nothing |
| `error` | Delete the PDF, Do Nothing. The next run tries the PDF again. |
| `on_hold` | Release Hold, Delete the PDF, Do Nothing |

**CLERK-009-R09** When the user selects **Keep and File**, the app must let the user confirm or correct the category, entity, document type, and date.

- The category choice offers only checked categories (spec section 10, item 6). A new name must pass CLERK-007-R12 to R14.
- For a PDF with no proposed details, such as a password-protected PDF, the user enters each field.

**CLERK-009-R10** When the user confirms Keep and File, the engine must file the PDF with collision-safe naming, and keep the archived match.

**CLERK-009-R27** When the user selects several issues and Keep and File, the app must file each PDF with its own proposed details.

- A field that the user changes applies to each selected PDF.
- The confirmation gives the number of PDFs.
- Example: 10 bank statements in `needs-review`. The user selects all 10, sets `Banks`, and files them in one step.

**CLERK-009-R28** If a PDF has a missing field, or its filing fails, then its issue must stay open with the reason.

**CLERK-009-R11** [security] When the user selects **Delete the PDF**, the app must name the file, then move only that PDF to the Trash after confirmation.

**CLERK-009-R12** [security] The app must never delete the archived match from a duplicate review.

**CLERK-009-R13** When the app deletes a PDF, the app must log the result and update the index.

**CLERK-009-R14** When the user selects **Do Nothing**, the app must keep the PDF in place and keep the issue open.

**CLERK-009-R15** While an issue is open, the engine must not process its PDF.

**CLERK-009-R29** The app must give each `filed` entry an **Undo Filing** action while its PDF is at the logged destination. An undone entry has no Undo Filing action.

**CLERK-009-R16** When the user selects **Undo Filing**, the app must take the undo lock, turn processing off, and wait for the run lock.

- A command-line run or a scheduled check stops after its current PDF (CLERK-011-R14).

**CLERK-009-R17** While the undo lock is held, the app must disable Start, and the command-line tool must refuse each run.

**CLERK-009-R18** [security] When the app has the undo lock, it must verify the fingerprint of the filed PDF, and that the ingest path is free.

**CLERK-009-R19** [security] If a check fails, then the app must move no file, release the lock, and show the reason.

**CLERK-009-R20** When the checks pass, the app must write an undo intent and a durable hold, then move the PDF to its `source_path`.

**CLERK-009-R30** If the move fails, then the app must keep the PDF in the archive, remove the hold, release the lock, and show the reason.

**CLERK-009-R21** When the move completes, the app must update the index, write the result to the log, and release the undo lock.

**CLERK-009-R22** When recovery finds an interrupted undo, the app must complete or reverse it before processing can start.

**CLERK-009-R23** The app must keep each hold after a restart, and each run must skip a PDF with a hold.

**CLERK-009-R24** When the user selects **Release Hold**, the app must remove the hold, and leave processing off.

**CLERK-009-R26** When another window asks for a log entry, the app must open the Filing Log with the entry, its details, and its preview.

**CLERK-009-R25** The app must let the user reach each filter, issue, and action with the keyboard only, with a VoiceOver label.
**Why:** Quality target CLERK-N04.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Data section, R02, R08, R09, R10, R16, R20, and R24. Added R26 to R30. The feature keeps 30 requirements. | Clarity check. Owner decision: select several issues for one Keep and File. |
| 2026-12-19 | The feature keeps 25 requirements. | Review and undo share the hold, the log, and the preview. Each undo step needs its own test. |
| 2026-12-20 | The Keep and File category choice states its rule here, in place of a reference to CLERK-007-R27. | CLERK-007-R27 was retired in the necessity review of CLERK-007. The rule belongs to this feature. Owner approval: pending. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Depends on | Gives the log, the reserved folders, recovery, and collision-safe naming. |
| [CLERK-005-FEATURE](../CLERK-005-archive-index/CLERK-005-FEATURE.md) | Related | Updates the index after a delete or an undo. |
| [CLERK-006-FEATURE](../CLERK-006-processing-control/CLERK-006-FEATURE.md) | Depends on | Opens a log entry from Recent Activity, and owns Start. |
| [CLERK-011-FEATURE](../CLERK-011-cli-and-background/CLERK-011-FEATURE.md) | Related | Obeys the undo lock and the holds. |
