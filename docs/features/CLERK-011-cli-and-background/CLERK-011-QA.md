# CLERK-011-QA: Command-line tool and background watching

The acceptance tests for the background job, the run lock, and the command-line tool, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- Three profiles: A and B watched, C not watched.
- A mock classifier with a slow mode.
- A test interval of 60 seconds. A file-system monitor that records each archive read.
- The tools: the built command-line tool, and `launchctl` to read the job state.

## Cases

**CLERK-011-Q01** Watch setting

**Covers:** CLERK-011-R01, CLERK-011-R02, CLERK-011-R03, CLERK-011-R04, CLERK-011-R07
**Type:** Manual
**Preconditions:** No job is installed.

1. Turn on the checkbox of A. Approve the job in System Settings.
2. Turn on the checkbox of B.

**Expected:** The default is off, and the text shows. A is enabled. The state shows "waiting for approval", then "active". There is one job after step 2.

**CLERK-011-Q02** Turn off watching

**Covers:** CLERK-011-R05, CLERK-011-R06
**Type:** Automated
**Preconditions:** A and B are watched. 5 PDFs wait in each folder. The slow mode is on.

1. Turn off A during a check.
2. Turn off B during a PDF.

**Expected:** After step 1, B is still processed. After step 2, the current PDF finishes, the job is removed, and the other PDFs stay.

**CLERK-011-Q03** Idle check

**Covers:** CLERK-011-R08, CLERK-011-R09, CLERK-011-R12, CLERK-N02
**Type:** Automated
**Preconditions:** All folders are empty.

1. Wait for 3 checks.

**Expected:** A check starts each 60 seconds. Each check reads the state and the lock first. No check reads the archive, runs OCR, or sends a model request.

**CLERK-011-Q04** App open and off

**Covers:** CLERK-011-R10, CLERK-011-R18
**Type:** Automated
**Preconditions:** PDFs wait in A. The app is open with processing off.

1. Wait for a check.
2. Quit the app. Wait for a check.

**Expected:** Step 1 processes nothing, and the job stays. Step 2 processes the PDFs.

**CLERK-011-Q05** Run lock

**Covers:** CLERK-011-R11, CLERK-011-R13, CLERK-011-R15, CLERK-011-R16, CLERK-011-R27
**Type:** Automated
**Preconditions:** PDFs wait in A. The slow mode is on.

1. Start `run`. Wait for a check. Turn Start on in the app.
2. Let `run` finish.

**Expected:** The check exits, and Start reports the run. Only one process files at a time. The summary is in the log, and each result is in Recent Activity.

**CLERK-011-Q06** Checks before each PDF

**Covers:** CLERK-011-R14
**Type:** Automated
**Preconditions:** 5 PDFs wait in A. A check is processing.

1. Open the app, and set processing off, during the second PDF.

**Expected:** The check finishes the second PDF and stops. 3 PDFs stay.

**CLERK-011-Q07** Stale lock

**Covers:** CLERK-011-R17
**Type:** Automated
**Preconditions:** A run holds the lock.

1. Stop the process with `kill -9`. Start `run`.

**Expected:** The new run takes the lock, runs crash recovery, then processes the queue.

**CLERK-011-Q08** Commands

**Covers:** CLERK-011-R19, CLERK-011-R20, CLERK-011-R21, CLERK-011-R24
**Type:** Automated
**Preconditions:** PDFs wait in A and C. Ollama is stopped for the last step.

1. Run `status`, then `run`, then `status`. Run `run --profile A`.
2. Run `check-connection`.

**Expected:** `run` processes A and C, which are enabled, shows a summary, and exits with 0. `status` shows each field. Step 2 exits with the documented code for a model that is not available.

**CLERK-011-Q09** Undo lock

**Covers:** CLERK-011-R23
**Type:** Automated
**Preconditions:** An undo holds the undo lock.

1. Run `run`.

**Expected:** The tool refuses, gives the reason, and exits with its documented code.

**CLERK-011-Q10** Interval, failed checks, and refused runs

**Covers:** CLERK-011-R28, CLERK-011-R29, CLERK-011-R30
**Type:** Automated
**Preconditions:** 5 PDFs wait in A.

1. Set the interval to 20, then to 120.
2. During a check, turn off the watch checkbox of A.
3. Start a second `run` while a run holds the lock.

**Expected:** Step 1 refuses 20 and keeps 120. The text says "about every 2 minutes". In step 2, the check writes the summary, releases the lock, and exits. Step 3 refuses with exit code 2 and names the holder.

**CLERK-011-Q11** Resume and check-connection

**Covers:** CLERK-011-R31, CLERK-011-R32
**Type:** Automated
**Preconditions:** 6 PDFs wait in A. Profile C uses a model that is stopped.

1. Start `run`. Stop Ollama after 2 PDFs. Start Ollama. Start `resume`.
2. Start `check-connection`.

**Expected:** `resume` files the other 4 PDFs. The summary shows 6. Step 2 shows A as working and C as not available, with exit code 4.

**CLERK-011-Q12** Read-only settings, output, and folder access

**Covers:** CLERK-011-R22, CLERK-011-R25, CLERK-011-R26
**Type:** Automated
**Preconditions:** A hash of the settings store. Online mode with a test key. A PDF in a folder outside each profile.

1. Run each command. Capture the output and the error output.
2. Read the hash of the settings store. Record the files that each process opens.

**Expected:** The hash is the same. No output holds the key or document text. No process opens the outside folder.

## Results

One row for each run of each case. Add new rows at the end.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-011-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
