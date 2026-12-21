# CLERK-005-QA: Archive index, tags, and duplicate check

The acceptance tests that show that the index, the tags, and the duplicate check work, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- A test archive with 20 synthetic PDFs that the app did not file.
- A signed PDF, a PDF that does not allow changes, and a PDF with keywords.
- Two profiles with separate archives.

## Cases

**CLERK-005-Q01** Index of an existing archive

**Covers:** CLERK-005-R01, CLERK-005-R02, CLERK-005-R03
**Type:** Automated
**Preconditions:** The test archive. One PDF in the ingest folder.

1. Start processing.

**Expected:** The database is in the app data container. Before OCR of the new PDF, the index has 20 entries.

**CLERK-005-Q02** Refresh after changes on disk

**Covers:** CLERK-005-R04, CLERK-005-R05, CLERK-005-R06
**Type:** Automated
**Preconditions:** An indexed archive.

1. In Finder, move one PDF to another category, change one PDF, delete one PDF, and add one PDF.
2. File one PDF, then run a refresh.

**Expected:** The moved PDF keeps its entry with the new path. The changed PDF has a new fingerprint. The deleted PDF has no entry. The added PDF has an entry. The filed PDF is in the index before the refresh.

**CLERK-005-Q03** Rebuild

**Covers:** CLERK-005-R07, CLERK-005-R08, CLERK-005-R09, CLERK-005-R10
**Type:** Automated
**Preconditions:** An archive with tagged PDFs and scanned PDFs. Ollama is off.

1. Delete the database. Open the app. Queue a duplicate of a tagged PDF.

**Expected:** The app rebuilds the index with no model request. The keywords and the identity data come back. Scanned pages get OCR. The duplicate check starts after the rebuild, and finds the duplicate.

**CLERK-005-Q04** Tags in the staged copy

**Covers:** CLERK-005-R11, CLERK-005-R12, CLERK-005-R13
**Type:** Automated
**Preconditions:** The PDF with keywords "bank; 2021". A result with tags "Bank" and "statement".

1. File the PDF.

**Expected:** The filed PDF has keywords "bank; 2021; statement", and the original fingerprint and byte size.

**CLERK-005-Q05** PDFs that the app must not change

**Covers:** CLERK-005-R14, CLERK-005-R15, CLERK-005-R16
**Type:** Automated
**Preconditions:** The signed PDF, the PDF that does not allow changes, and a PDF where the write changes the page count by failure injection.

1. File each PDF.

**Expected:** Each filed PDF has the same bytes as the original. `tags_written` is false. The result reports that tags were not written.

**CLERK-005-Q06** Duplicate check

**Covers:** CLERK-005-R17, CLERK-005-R18, CLERK-005-R19
**Type:** Automated
**Preconditions:** PDF X is filed with tags in profile "Personal". Profile "Work" has its own archive.

1. Drop the original X into the ingest folder of "Personal".
2. Drop the original X into the ingest folder of "Work".
3. Drop a PDF with the same size as X and different content into "Personal".

**Expected:** Step 1 finds a duplicate by the original fingerprint. Step 2 finds no duplicate. Step 3 finds no duplicate.

**CLERK-005-Q07** Match no longer valid

**Covers:** CLERK-005-R20, CLERK-005-R21
**Type:** Automated
**Preconditions:** X is filed. The index has not seen a change.

1. Delete the filed X in Finder. Drop the original X again before a refresh.

**Expected:** The app finds that the match is missing, updates the index, and files the new X.

**CLERK-005-Q08** Missing archive, deletes, and changes

**Covers:** CLERK-005-R22, CLERK-005-R23, CLERK-005-R24
**Type:** Automated
**Preconditions:** An indexed archive on a disk image.

1. Unmount the disk image. Start a run with work.
2. Mount it. Delete one PDF, and add a page to another. Start a run with work.

**Expected:** Step 1 keeps each entry. In step 2, the deleted entry and its text are gone. The changed entry has new text and the same `filing_data`.

**CLERK-005-Q09** Text of PDFs that the app did not file

**Covers:** CLERK-005-R25
**Type:** Automated
**Preconditions:** A user puts 3 scanned PDFs in a category folder by hand. One PDF waits in the ingest folder.

1. Start a run.

**Expected:** The app files the waiting PDF first. Then the 3 entries get OCR text.

**CLERK-005-Q10** [retired] Rebuild details

**Covers:** CLERK-005-R26, CLERK-005-R27, CLERK-005-R28
**Type:** Automated
**Preconditions:** An archive with a PDF that has app data, a PDF with only a filed name, and a damaged PDF. Two PDFs with the same bytes, filed on different days.

1. Delete the database. Start a run.
2. Drop a third copy of the same PDF.

**Expected:** The first PDF gets its data from the app data. The second gets it from the filename and the folder. The damaged PDF has an entry with no text. In step 2, `duplicate_of` names the copy filed first.

## Results

One row for each run of each case. Add new rows at the end. The `definition-of-done` skill explains the cleanup and the reviews.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-005-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
