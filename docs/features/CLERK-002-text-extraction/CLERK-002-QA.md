# CLERK-002-QA: Text extraction and OCR

The acceptance tests that show that text extraction and OCR work, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- Synthetic PDFs: a text PDF, a scanned PDF, and a mixed PDF with a scanned page 5.
- A PDF with a damaged text layer, and a PDF with blank pages.
- A 30-page scan, and a 7-page PDF with short first pages.
- A password-protected PDF, and a corrupted file with a `.pdf` name.
- A test profile with the default text settings.
- The SHA-256 hash of each test PDF before each case.

## Cases

**CLERK-002-Q01** Embedded text, OCR, and blank pages

**Covers:** CLERK-002-R01, CLERK-002-R02, CLERK-002-R03, CLERK-002-R04, CLERK-002-R11
**Type:** Automated
**Preconditions:** The text, scanned, mixed, and blank-page PDFs.

1. Prepare each PDF in each classification mode.

**Expected:** The text PDF has `text_source` `embedded` on each page, and no OCR. The scanned PDF has `ocr` on each page. The mixed PDF has `ocr` only on page 5. Blank pages have `blank`, and get no OCR. The results are the same in each mode.

**CLERK-002-Q02** Broken text layer

**Covers:** CLERK-002-R05
**Type:** Automated
**Preconditions:** The PDF with a damaged text layer, and a PDF with one short, normal line.

1. Prepare both PDFs.

**Expected:** The damaged page gets OCR. The short, normal page gets no OCR.

**CLERK-002-Q03** OCR limit

**Covers:** CLERK-002-R06, CLERK-002-R07
**Type:** Automated
**Preconditions:** The 30-page scan. A copy with a text layer on 6 pages, so 24 pages need OCR.

1. Prepare the 30-page scan with the default limit.
2. Prepare the copy with 24 pages that need OCR.
3. Set the limit to 30. Prepare the 30-page scan.

**Expected:** Step 1 reports `too_many_ocr_pages`, and runs no OCR. Steps 2 and 3 run OCR and report `text_ready`.

**CLERK-002-Q04** Original PDF and temporary files

**Covers:** CLERK-002-R08, CLERK-002-R09, CLERK-002-R10
**Type:** Automated
**Preconditions:** The scanned PDF and its hash.

1. Prepare the PDF.
2. Prepare it again, and stop the app during OCR. Open the app.

**Expected:** The hash of the PDF is the same after each step. No temporary text file stays after step 1 or after the recovery in step 2.

**CLERK-002-Q05** Default text sample

**Covers:** CLERK-002-R12, CLERK-002-R13, CLERK-002-R14, CLERK-002-R15
**Type:** Automated
**Preconditions:** A 3-page PDF and a 40-page PDF with full first pages. Each page has the footer "Page n of m".

1. Make the text sample of each PDF.

**Expected:** The 3-page sample has pages 1 to 3. The 40-page sample has pages 1, 2, 3, and 40. The footers are not counted as letters and digits.

**CLERK-002-Q06** Short first pages

**Covers:** CLERK-002-R16, CLERK-002-R17, CLERK-002-R18
**Type:** Automated
**Preconditions:** The 7-page PDF with 50 letters on pages 1 to 3. A copy whose page 1 has "Statement date 2021-03-31", the known entity "Citizens Bank", and the known document type "Statement".

1. Make the text sample of each PDF.
2. Set `first_pages` to 5, and repeat.

**Expected:** The first PDF gives pages 1 to 7, one time each, in order. The copy is workable, and gives pages 1, 2, 3, and 7. With empty name lists, the copy gives pages 1 to 7. Step 2 uses 5 first pages.

**CLERK-002-Q07** Unreadable and protected PDFs

**Covers:** CLERK-002-R19, CLERK-002-R20, CLERK-002-R21, CLERK-002-R22
**Type:** Automated
**Preconditions:** The corrupted file and the password-protected PDF. A PDF that blocks printing but needs no password. A scan where OCR fails on page 2 by failure injection.

1. Prepare each file.
2. Make OCR fail on each page of the scan, and prepare it again.

**Expected:** The corrupted file reports `unreadable`, with no OCR. The protected PDF reports `password_protected`. The PDF that blocks printing reports `text_ready`. In step 1, page 2 of the scan has `none`, and the other pages have text. Step 2 reports `unreadable`.

**CLERK-002-Q08** Interface during OCR

**Covers:** CLERK-002-R23
**Type:** Manual
**Preconditions:** A queue with the 24-page scan.

1. Start processing. During OCR, open Settings, scroll Recent Activity, and select Pause.

**Expected:** Each control responds at once. The PDF finishes, then processing pauses.

**CLERK-002-Q09** Too little text after the fallback

**Covers:** CLERK-002-R24
**Type:** Automated
**Preconditions:** A 9-page PDF with 10 letters on each page, and empty name lists.

1. Prepare the PDF.

**Expected:** The app reports `insufficient_text`.

**CLERK-002-Q10** Result and settings

**Covers:** CLERK-002-R25, CLERK-002-R26
**Type:** Automated UI test
**Preconditions:** Profile A, and profile B linked to A.

1. Prepare a normal PDF.
2. Set `first_pages` to 2 in A. Open the settings of B.

**Expected:** Step 1 reports `text_ready` with the page texts and the sample. In step 2, B shows the value 2 and uses it.

## Results

One row for each run of each case. Add new rows at the end. The `definition-of-done` skill explains the cleanup and the reviews.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-002-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
