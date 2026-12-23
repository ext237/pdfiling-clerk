# CLERK-009-FEATURE: Filing Log

The Filing Log lists each PDF that the app moved: its old name, and its new folder and name. It stays fast with many thousands of entries.

**Status:** Approved
**Approved by:** ext237, 2026-12-23
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), section 15. Owner, 2026-12-23: "let's simplify the move log... remove the undo, but keep the before/after name. the after name will include the sorted folder name... I don't think we need a visible pdf-sort-log.jsonl file anymore... it needs to be performant when it displays, even with thousands of entries."
**Goals:** CLERK-G01

## Goal

The user sees where each PDF went, and can find one PDF among thousands in seconds.

## Digest and open items

**Digest:**
- A filing history in the app's container: one entry for each moved PDF.
- The Filing Log window lists the entries newest first: the time, the profile, the old name, the new folder and name, and the outcome with its reason.
- A search field and a profile filter. Entries load a page at a time.
- **Show in Finder** reveals the PDF at its new place.
- No log file in the ingest folder. The move records that protect each move are kept in the app's container.
- No undo, holds, or review actions. They were removed by the owner on 2026-12-23.

None.

## Scope

**Included:**

- The filing history, the Filing Log window, and the place of the move records.

**Not included:**

- Undo, holds, and the review actions (Keep and File, Delete the PDF, Do Nothing). Reason: removed by the owner, 2026-12-23.
- Search of the PDF text. Reason: CLERK-010 owns it.

## Requirements

**CLERK-009-R31** The app must keep a filing history in its own container: one entry for each PDF that a run moved, with the time, the profile, the old filename, the new location, the outcome, and the reason.

- The new location is the folder and the filename, such as `Banks/2021-03-31 - Citizens Bank - Statement.pdf`, or a reserved folder, such as `needs-review/scan 3.pdf`.

**CLERK-009-R32** The Filing Log window must list the entries, newest first, with the time, the profile, the old filename, the new location, and the outcome with its reason.

**CLERK-009-R33** The Filing Log must stay responsive with 100,000 entries. It loads the entries a page at a time, and its search and filter run in the database.

**CLERK-009-R34** The Filing Log must have a search field that matches the old filename or the new location, ignoring case, and a profile filter.

**CLERK-009-R35** When the user selects an entry and **Show in Finder**, the app must show the PDF in Finder. If the PDF is not at its new location, then the app must show "The PDF is no longer at this location."

**CLERK-009-R36** The main window must have a **Filing Log** button that opens the Filing Log window.

**CLERK-009-R25** The app must let the user reach each filter, entry, and action with the keyboard only, with a VoiceOver label.

**Retired on 2026-12-23 (owner: no undo, no review actions):** CLERK-009-R01 to R24, R26 to R30.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Data section, R02, R08, R09, R10, R16, R20, and R24. Added R26 to R30. The feature keeps 30 requirements. | Clarity check. Owner decision: select several issues for one Keep and File. |
| 2026-12-19 | The feature keeps 25 requirements. | Review and undo share the hold, the log, and the preview. Each undo step needs its own test. |
| 2026-12-23 | Rewritten as the Filing Log only. Added R31 to R36. Retired R01 to R24 and R26 to R30: undo, holds, and the review actions. The move records leave the ingest folder (CLERK-004-R30). | Owner: keep the log simple, with the old and new names, and fast with thousands of entries. |
| 2026-12-20 | The Keep and File category choice states its rule here, in place of a reference to CLERK-007-R27. | CLERK-007-R27 was retired in the necessity review of CLERK-007. The rule belongs to this feature. Owner approval: pending. |
| 2026-12-23 | Rewritten as the Filing Log only. Added R31 to R36. Retired R01 to R24 and R26 to R30: undo, holds, and the review actions. The move records leave the ingest folder (CLERK-004-R30). | Owner: keep the log simple, with the old and new names, and fast with thousands of entries. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Depends on | Gives the log, the reserved folders, recovery, and collision-safe naming. |
| [CLERK-005-FEATURE](../CLERK-005-archive-index/CLERK-005-FEATURE.md) | Related | Updates the index after a delete or an undo. |
| [CLERK-006-FEATURE](../CLERK-006-processing-control/CLERK-006-FEATURE.md) | Depends on | Opens a log entry from Recent Activity, and owns Start. |
| [CLERK-011-FEATURE](../CLERK-011-cli-and-background/CLERK-011-FEATURE.md) | Related | Obeys the undo lock and the holds. |
