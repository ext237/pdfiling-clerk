# CLERK-006-QA: Processing control and Recent Activity

The acceptance tests that show that the Start switch, the progress area, and Recent Activity work, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- Two enabled profiles and one disabled profile.
- A mock classifier with set results, and a slow mode that takes 10 seconds for each PDF.
- 300 synthetic PDFs for the list tests.

## Cases

**CLERK-006-Q01** Start and pause

**Covers:** CLERK-006-R01, CLERK-006-R02, CLERK-006-R03, CLERK-006-R04, CLERK-006-R05
**Type:** Automated UI test
**Preconditions:** PDFs in each ingest folder. The slow mode is on.

1. Open the app.
2. Turn Start on.
3. Turn Start off during a PDF.

**Expected:** After step 1, nothing is processed. In step 2, both enabled profiles are processed, and the disabled profile is not. In step 3, the window shows "Pausing after the current PDF". The PDF finishes, then `state` is `off`.

**CLERK-006-Q02** Progress area

**Covers:** CLERK-006-R06, CLERK-006-R07, CLERK-006-R08
**Type:** Automated UI test
**Preconditions:** 5 PDFs: 3 filed, 1 in a new category, 1 that needs review.

1. Run the queue.

**Expected:** During each PDF, the window shows its name and profile. At the end, the counts are 5 processed, 4 filed, 1 needs attention, 0 waiting. The new folder and the review file are listed.

**CLERK-006-Q03** Shared state and quit

**Covers:** CLERK-006-R09, CLERK-006-R10
**Type:** Automated
**Preconditions:** The slow mode is on.

1. Turn Start on. Read the shared state.
2. Quit the app during a PDF. Read the shared state.

**Expected:** Step 1 reads `on` and `app_running` true. In step 2, the PDF finishes before the app quits. The state is `off` and `app_running` false.

**CLERK-006-Q04** Recent Activity rows

**Covers:** CLERK-006-R11, CLERK-006-R12, CLERK-006-R13, CLERK-006-R14, CLERK-006-R15, CLERK-006-R24
**Type:** Automated UI test
**Preconditions:** 300 PDFs with each outcome.

1. Run the queue.
2. Quit and open the app.

**Expected:** Each row shows at once, newest first, with its fields. Filed rows show the category and the new name. After step 2, the list has the last 200 events. The events are only in the app data container.

**CLERK-006-Q05** Reading older rows

**Covers:** CLERK-006-R16, CLERK-006-R17, CLERK-006-R18
**Type:** Manual
**Preconditions:** A run in progress with 50 rows.

1. Scroll to row 40, and wait for 5 new results.
2. Open row 40.
3. Select **Show in Finder** on a filed row.

**Expected:** Row 40 stays in view in step 1. Step 2 opens the Filing Log with its entry selected. Step 3 shows the PDF in Finder.

**CLERK-006-Q06** VoiceOver and keyboard

**Covers:** CLERK-006-R19, CLERK-006-R22, CLERK-N04
**Type:** Manual, and the accessibility audit in the UI tests
**Preconditions:** VoiceOver is on. A run in progress.

1. Wait for 5 results.
2. With the keyboard only, turn Start off, and move through the rows.

**Expected:** VoiceOver does not read each new row. The list label gives the count. Each control works with the keyboard.

**CLERK-006-Q07** Banners

**Covers:** CLERK-006-R21
**Type:** Automated UI test
**Preconditions:** The log of one profile is read-only.

1. Turn Start on.
2. Make the log writable. Turn Start on.

**Expected:** Step 1 shows a banner with the cause and the next step, and `state` is `off`. After step 2, the banner is gone.

**CLERK-006-Q08** Responsive window

**Covers:** CLERK-006-R23, CLERK-N03
**Type:** Manual
**Preconditions:** A queue with a long scan.

1. During OCR, scroll the list, open Settings, and turn Start off.

**Expected:** Each control responds at once.

**CLERK-006-Q09** Run lock and no profile

**Covers:** CLERK-006-R25, CLERK-006-R26, CLERK-006-R27
**Type:** Automated
**Preconditions:** A manual command-line run holds the run lock.

1. Turn Start on. Let the command-line run end.
2. Turn Start off. Read the run lock.
3. Disable each profile. Turn Start on.

**Expected:** Step 1 shows the wait text, then processing starts. After step 2, no process holds the lock. Step 3 shows the no-profile text, and `state` stays `off`.

**CLERK-006-Q10** Banner texts

**Covers:** CLERK-006-R20
**Type:** Automated UI test
**Preconditions:** Failure injection for each cause in the Banner table.

1. Start a run with each failure.

**Expected:** Each banner has the text of its row, with the names filled in.

## Results

One row for each run of each case. Add new rows at the end. The `definition-of-done` skill explains the cleanup and the reviews.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-006-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
