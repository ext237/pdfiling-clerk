# CLERK-009-QA: Filing Log, review, and undo

The acceptance tests for the Filing Log, review, and undo, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- Two profiles. Synthetic PDFs with each outcome: filed, possible duplicate, needs review, password-protected, and error.
- A duplicate pair: one PDF in the archive, and the same PDF in the ingest folder.
- A PDF that has no preview, such as a damaged file.

## Cases

**CLERK-009-Q01** Filters

**Covers:** CLERK-009-R01, CLERK-009-R02, CLERK-009-R03
**Type:** Automated UI test
**Preconditions:** One PDF with each outcome in each profile.

1. Use each filter.

**Expected:** Each filter shows only its rows. Each issue row shows the path, the reason, and the status.

**CLERK-009-Q02** Review view

**Covers:** CLERK-009-R04, CLERK-009-R05, CLERK-009-R06, CLERK-009-R07
**Type:** Manual
**Preconditions:** A needs-review issue, a duplicate issue, and a damaged PDF.

1. Select each issue.

**Expected:** The details and the preview show side by side. The duplicate shows both PDFs. The damaged PDF shows the reason. Each action names its file.

**CLERK-009-Q03** Keep and File

**Covers:** CLERK-009-R09, CLERK-009-R10
**Type:** Automated
**Preconditions:** The duplicate pair.

1. Select Keep and File. Change the category. Confirm.

**Expected:** The new PDF is filed with a ` (2)` name in the new category. The archived match stays in place.

**CLERK-009-Q04** Delete the PDF

**Covers:** CLERK-009-R11, CLERK-009-R12, CLERK-009-R13
**Type:** Automated
**Preconditions:** The duplicate pair.

1. Select Delete the PDF. Confirm.

**Expected:** The confirmation names the ingest PDF. Only that PDF is in the Trash. The archived match stays. The log and the index show the result.

**CLERK-009-Q05** Do Nothing

**Covers:** CLERK-009-R14, CLERK-009-R15
**Type:** Automated
**Preconditions:** A needs-review issue.

1. Select Do Nothing. Turn Start on.

**Expected:** The PDF stays in place, and the issue stays open. The run does not process it.

**CLERK-009-Q06** Undo Filing

**Covers:** CLERK-009-R16, CLERK-009-R17, CLERK-009-R20, CLERK-009-R21
**Type:** Automated
**Preconditions:** A filed PDF. A run is in progress in the slow mode.

1. Select Undo Filing.
2. During the undo, try Start, a manual command-line run, and a scheduled check.

**Expected:** The current PDF finishes, then the lock is taken. Each entry point in step 2 is refused. The log has the intent before the move. The PDF is back in its ingest path, and the index is updated.

**CLERK-009-Q07** Hold after undo

**Covers:** CLERK-009-R23, CLERK-009-R24
**Type:** Automated
**Preconditions:** A PDF restored by an undo.

1. Turn Start on. Run the command-line tool. Restart the app. Wait for a scheduled check.
2. Select the **On hold** filter, then **Release Hold**.

**Expected:** No run in step 1 processes the PDF. After step 2, the hold is gone and processing is off.

**CLERK-009-Q08** Recovery of an undo

**Covers:** CLERK-009-R22
**Type:** Automated
**Preconditions:** A fault point before and after the move of an undo.

1. Stop the app at each fault point. Open the app.

**Expected:** The app completes or reverses the undo before Start is available. There is one copy of the PDF.

**CLERK-009-Q09** Keyboard and VoiceOver

**Covers:** CLERK-009-R25
**Type:** Manual
**Preconditions:** VoiceOver is on.

1. With the keyboard only, filter the log, select an issue, and take each action.

**Expected:** Each control works. VoiceOver reads each label.

**CLERK-009-Q10** Keep and File for several PDFs

**Covers:** CLERK-009-R27, CLERK-009-R28
**Type:** Automated UI test
**Preconditions:** 10 bank statements in `needs-review`. One of them has no proposed date.

1. Select the 10 issues. Select Keep and File. Set the category `Banks`. Confirm.

**Expected:** The confirmation gives 10 PDFs. 9 PDFs are in `Banks`, each with its own name. The PDF with no date stays open with the reason.

**CLERK-009-Q11** Actions, entry points, and failures

**Covers:** CLERK-009-R08, CLERK-009-R26, CLERK-009-R29, CLERK-009-R30
**Type:** Automated
**Preconditions:** An `error` issue, a filed entry, an undone entry, and a Recent Activity row.

1. Select the `error` issue.
2. Open the Recent Activity row.
3. Look for Undo Filing on the filed and the undone entry.
4. Make the ingest folder read-only. Undo the filed entry.

**Expected:** Step 1 offers only Delete the PDF and Do Nothing. Step 2 opens the Filing Log with that entry selected. Only the filed entry has Undo Filing. Step 4 keeps the PDF in the archive, with no hold, and shows the reason.

**CLERK-009-Q12** Undo checks

**Covers:** CLERK-009-R18, CLERK-009-R19
**Type:** Automated
**Preconditions:** Two filed PDFs.

1. Change one byte of the first filed PDF. Select Undo Filing.
2. Put a different PDF at the ingest path of the second PDF. Select Undo Filing.

**Expected:** Neither undo moves a file. Each releases the undo lock and shows the reason.

## Results

One row for each run of each case. Add new rows at the end.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-009-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
