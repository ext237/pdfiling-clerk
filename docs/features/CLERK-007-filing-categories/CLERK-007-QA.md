# CLERK-007-QA: Filing categories

The acceptance tests for the category list, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- A new profile with an empty archive root.
- A mock classifier with set results.
- Synthetic PDFs for each category.

## Cases

**CLERK-007-Q01** Starter list

**Covers:** CLERK-007-R01, CLERK-007-R02
**Type:** Automated UI test
**Preconditions:** None.

1. Create a profile.
2. Open **Settings > Filing Categories**.

**Expected:** One list with no headings shows the 20 starter categories. Each is checked.

**CLERK-007-Q02** Folders on first use

**Covers:** CLERK-007-R03, CLERK-007-R04
**Type:** Automated
**Preconditions:** The archive root has a folder `banks`.

1. File a PDF to `Banks`.
2. File a PDF to `Taxes`.

**Expected:** The first PDF goes to the existing `banks` folder. The app creates `Taxes` for the second PDF. No other folder is created.

**CLERK-007-Q03** Only checked categories

**Covers:** CLERK-007-R05, CLERK-007-R06, CLERK-007-R07, CLERK-007-R08
**Type:** Automated
**Preconditions:** `Water` is unchecked and has 2 PDFs. The mock records each request.

1. File a water bill. The mock answers `Water`.
2. File an electricity bill from "National Grid".

**Expected:** The request has no `Water`. Step 1 reports `invalid_result`, and the PDF goes to `needs-review`. The 2 PDFs stay in `Water`. The request tells the model to reuse a category that covers the document.

**CLERK-007-Q04** New categories from the model

**Covers:** CLERK-007-R09, CLERK-007-R10, CLERK-007-R11
**Type:** Automated
**Preconditions:** None.

1. The mock proposes `banks`.
2. The mock proposes `Pets`.
3. File a second pet PDF.

**Expected:** Step 1 uses `Banks`. Step 2 adds `Pets`, checked, at once. Step 3 can use `Pets`.

**CLERK-007-Q05** Name checks

**Covers:** CLERK-007-R12, CLERK-007-R13, CLERK-007-R14, CLERK-007-R15
**Type:** Automated
**Preconditions:** None.

1. The mock proposes `../Tax`, `Acct 12345678`, `$400 Bills`, and `Needs-Review`.
2. The user adds the same names.

**Expected:** The app accepts no name. Each PDF goes to `needs-review`. Each user add shows the reason.

**CLERK-007-Q06** Rename

**Covers:** CLERK-007-R16, CLERK-007-R17
**Type:** Automated
**Preconditions:** `Water` has 3 PDFs and 1 rule. A folder `Utilities` exists.

1. Rename `Water` to `Water Bills`.
2. Rename `Water Bills` to `Utilities`.

**Expected:** Step 1 renames the folder. The index paths change, and the rule shows the new name. Step 2 is refused, and no file moves.

**CLERK-007-Q07** Remove and scan again

**Covers:** CLERK-007-R18, CLERK-007-R19, CLERK-007-R20
**Type:** Automated
**Preconditions:** `Gas` has 1 rule. `Housing` is unchecked.

1. Remove `Gas`.
2. Create a folder `Boat` in the archive root by hand.
3. Run a scan.

**Expected:** The rule of `Gas` is suspended. After the scan, `Boat` is checked, `Housing` stays unchecked, and `Gas` stays removed.

**CLERK-007-Q08** Locks and keyboard

**Covers:** CLERK-007-R21, CLERK-007-R22
**Type:** Manual
**Preconditions:** VoiceOver is on. A run is in progress.

1. Try to rename a category.
2. Stop the run. With the keyboard only, check, uncheck, rename, and remove a category.

**Expected:** Step 1 is not available. Each action in step 2 works, and VoiceOver reads each label.

**CLERK-007-Q09** Unchecked match

**Covers:** CLERK-007-R23
**Type:** Automated
**Preconditions:** `Water` is unchecked.

1. The mock proposes the new category `water`.

**Expected:** The app reports `invalid_result`.

**CLERK-007-Q10** Rename in linked roots, case change, and failure

**Covers:** CLERK-007-R16, CLERK-007-R25
**Type:** Automated
**Preconditions:** Profile B links to A. Each archive root has `Water`. The folder of B is read-only.

1. Rename `Water` to `water`.
2. Rename `water` to `Water Bills`.

**Expected:** Step 1 fails on B, so both folders keep the name `Water`, and the reason shows. After the folder of B is writable, step 2 renames both folders.

**CLERK-007-Q11** Unsafe found folder

**Covers:** CLERK-007-R26
**Type:** Automated
**Preconditions:** The archive root has folders `.cache` and `needs-review`.

1. Open Filing Categories.

**Expected:** Neither folder is in the list, and the index has no PDF from them.

**CLERK-007-Q12** Name variants

**Covers:** CLERK-007-R28, CLERK-007-R29
**Type:** Automated
**Preconditions:** The checked categories are `Bank` and `Documents`.

1. The mock proposes `banks`.
2. The mock proposes `Bank Documents`.
3. The mock proposes `bank_docs`.
4. The mock proposes `Bank Statements`.
5. The mock proposes `documents`.

**Expected:** Steps 1, 2, and 3 use `Bank`, and add no category. Step 4 adds `Bank Statements`, checked. Step 5 uses `Documents`.

## Results

One row for each run of each case. Add new rows at the end.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-007-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
