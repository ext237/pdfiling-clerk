# CLERK-004-QA: Filing engine, log, and crash recovery

The acceptance tests that show that the filing engine files, logs, and recovers correctly, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- Synthetic PDFs, and a text file renamed to `fake.pdf`.
- Profiles: one with separate folders, one with a shared root, and one nested in another.
- A mock classifier that returns set results, so each case is repeatable.
- A test build that can stop the app at each step of a move.

## Cases

**CLERK-004-Q01** Scan of separate and shared roots

**Covers:** CLERK-004-R01, CLERK-004-R02, CLERK-004-R05, CLERK-004-R07
**Type:** Automated
**Preconditions:** Separate profile: PDFs in the ingest folder and in a subfolder. Shared root: loose PDFs, and PDFs in `Banks` and in an old subfolder.

1. Start processing.

**Expected:** The separate profile processes both PDFs. The shared root processes only the loose PDFs. `fake.pdf` is not processed. No PDF in a category folder or a reserved folder is processed.

**CLERK-004-Q02** Queue an old subfolder

**Covers:** CLERK-004-R03, CLERK-004-R04, CLERK-004-R36
**Type:** Automated
**Preconditions:** The shared root with the old subfolder and `Banks`.

1. Add the old subfolder to the queue.
2. Add `Banks` to the queue.

**Expected:** Step 1 processes the PDFs in the old subfolder. Step 2 is refused, with the reason.

**CLERK-004-Q03** Nested profiles and links

**Covers:** CLERK-004-R06, CLERK-004-R08
**Type:** Automated
**Preconditions:** Profile "Work" is nested in the ingest folder of "Personal". A symbolic link in the ingest folder points to a folder with PDFs.

1. Put a PDF in the ingest folder of "Work". Start processing.

**Expected:** "Work" processes the PDF one time. "Personal" does not. The PDFs behind the link are not processed.

**CLERK-004-Q04** Copy in progress, order, and holds

**Covers:** CLERK-004-R09, CLERK-004-R10, CLERK-004-R11
**Type:** Automated
**Preconditions:** Two profiles. A PDF with a hold.

1. Write a large PDF slowly into an ingest folder.
2. Put 3 PDFs with different modification times into two ingest folders.

**Expected:** The large PDF starts 3 seconds after its last change. The 3 PDFs are processed one at a time, oldest first. The PDF with a hold is not processed.

**CLERK-004-Q05** Order of steps and routing

**Covers:** CLERK-004-R12, CLERK-004-R13, CLERK-004-R14
**Type:** Automated
**Preconditions:** One PDF for each row of the Routing table.

1. Start processing.

**Expected:** Each PDF is in the place of its row. Reserved folders exist only after the first PDF needs them. Each PDF in a reserved folder has its original name. The duplicate check runs before the password check and the text.

**CLERK-004-Q06** Filenames and collisions

**Covers:** CLERK-004-R15, CLERK-004-R16, CLERK-004-R18, CLERK-004-R19
**Type:** Automated
**Preconditions:** Results with each date precision, an entity `../AT:T/Bank`, and two different PDFs with the same result.

1. File each PDF.

**Expected:** The names match the examples. The entity becomes `..-AT-T-Bank` with no dot at the start. The second PDF gets ` (2)`. No file is overwritten.

**CLERK-004-Q07** New category folder

**Covers:** CLERK-004-R17, CLERK-004-R20, CLERK-004-R33
**Type:** Automated
**Preconditions:** A shared-root profile. A result with a new category `Pets`.

1. File the PDF.
2. Run a second scan.

**Expected:** `Pets` is created and excluded from intake before the move. The second scan does not process the filed PDF.

**CLERK-004-Q08** Safe move

**Covers:** CLERK-004-R21, CLERK-004-R22, CLERK-004-R23, CLERK-004-R24
**Type:** Automated
**Preconditions:** One PDF. The test build records the order of file and log actions.

1. File the PDF.

**Expected:** The order is: intent record flushed, staged copy written and verified, copy published, source removed, result record. Both records have the same `operation_id`.

**CLERK-004-Q09** Unwritable log

**Covers:** CLERK-004-R25
**Type:** Automated
**Preconditions:** The log file is read-only. 2 PDFs are queued.

1. Start processing.

**Expected:** No folder is created, and no PDF moves. Processing pauses, and a banner gives the reason.

**CLERK-004-Q10** Recovery after interruptions

**Covers:** CLERK-004-R26, CLERK-004-R27
**Type:** Automated
**Preconditions:** The test build stops the app after each state of a move.

1. For each state, stop the app, then open it.
2. Before one restart, replace the source with a different PDF of the same name.

**Expected:** Each row of the Recovery table gives its action. No extra copy, lost PDF, or early source removal occurs. In step 2, the different PDF stays, and the operation is marked for review.

**CLERK-004-Q11** Log format and writers

**Covers:** CLERK-004-R28, CLERK-004-R29, CLERK-004-R30
**Type:** Automated
**Preconditions:** A log with an incomplete last line.

1. File one PDF.
2. Start a command-line run while the app processes the same profile.

**Expected:** The new record starts on a new line. Each line is valid JSON in UTF-8. In step 2, only one process writes the log.

**CLERK-004-Q12** Log content

**Covers:** CLERK-004-R31, CLERK-004-R32
**Type:** Automated
**Preconditions:** A result with the reason "Statement for account 12345678 with balance $1,250.00."

1. File the PDF.
2. Search the log for the account number, the amount, and the PDF text.

**Expected:** The reason in the log is "Statement for account [removed] with balance [removed]." The log has no PDF text and no key.

**CLERK-004-Q13** Average filing time

**Covers:** CLERK-N01
**Type:** Manual performance test
**Preconditions:** The owner's Mac Studio. Offline mode with the selected local model. 50 synthetic PDFs: 40 with a text layer and 10 scans.

1. Turn Start on. Record the time of each result in the log.

**Expected:** The average time for each PDF is 30 seconds or less.

**CLERK-004-Q14** File errors

**Covers:** CLERK-004-R34, CLERK-004-R35
**Type:** Automated
**Preconditions:** Failure injection for a read error, a failed copy verification, a full disk, and a lost folder.

1. Process one PDF with each failure.
2. Start a new run after the read error.

**Expected:** Each source stays in place, with no staged copy, and the log has `error` with the reason. The run skips the PDF after the read error, and step 2 tries it again. The full disk and the lost folder turn processing off.

**CLERK-004-Q15** Names from long or empty results

**Covers:** CLERK-004-R16
**Type:** Automated
**Preconditions:** A mock classifier.

1. The mock gives an entity of 300 bytes.
2. The mock gives the entity "...".
3. The mock gives the entity "Acct 4417 1234 98".

**Expected:** Step 1 gives a name of 255 bytes or less with the date, the suffix, and `.pdf`. Step 2 reports `invalid_result`. Step 3 gives an entity with `[removed]`.

## Results

One row for each run of each case. Add new rows at the end. The `definition-of-done` skill explains the cleanup and the reviews.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-004-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
