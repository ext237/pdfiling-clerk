# CLERK-002-FEATURE: Text extraction and OCR

Text extraction gets the text of each page of a PDF, with OCR only where needed, and selects the pages for classification.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), sections 7.2, 7.3, 7.4, 7.5, and 16
**Goals:** CLERK-G01

## Goal

The app gets the text of each PDF, also of scanned pages, so the PDF can be classified and searched. OCR runs only where it is necessary, so filing stays within the speed target.

## Digest and open items

**Digest:**
- The app reads the embedded text of each page first.
- Vision OCR runs only on nonblank pages with no text or broken text.
- If more than 25 pages need OCR, the app does no OCR, and the PDF goes to review.
- The app keeps the page text for the archive index, and never changes the original PDF.
- The text sample for classification has the first 3 pages and the last page. A PDF of 4 pages or fewer sends all pages.
- If the first pages have too little text, the sample uses the last 6 pages.
- If the sample still has too little text, the PDF goes to review.
- A PDF that needs a password to open goes to `password-protected`. A PDF that the app cannot open is `unreadable`.
- The OCR limit, the number of first pages, and the readable-character threshold are settings of each profile.

None.

## Scope

**Included:**

- Embedded text extraction, the blank-page test, the broken-text test, and OCR.
- The OCR limit.
- The text sample for classification.
- The outcomes `text_ready`, `too_many_ocr_pages`, `insufficient_text`, `unreadable`, and `password_protected`.
- The three text settings in the profile settings.

**Not included:**

- Moving a PDF to a reserved folder. Reason: CLERK-004 routes each outcome.
- Storage of the page text in the index. Reason: CLERK-005 owns the index.
- The request to the model. Reason: CLERK-003 sends the sample.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Change the OCR limit, the number of first pages, and the readable-character threshold in Settings. | Change the text of a PDF in the app. |
| Filing engine | Ask for the page text and the text sample of a PDF. | Send text to a model that is not in the text sample. |

## Data

**Entity:** `page_text` (new)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `page_number` | integer | Yes | 1 or more. | Internal |
| `text` | text | No | The text of the page. | Personal |
| `text_source` | enumeration | Yes | `embedded`, `ocr`, `blank`, or `none`. | Internal |

**Entity:** `text_settings` (new, one for each profile)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `ocr_page_limit` | integer | Yes | 1 to 500. Default 25. | Internal |
| `first_pages` | integer | Yes | 1 to 10. Default 3. | Internal |
| `readable_threshold` | integer | Yes | 20 to 2,000. Default 120. | Internal |

The defaults come from the owner spec, section 16. The ranges are author limits that stop values with no use.

**States:** None.

## Requirements

**CLERK-002-R01** When the engine prepares a PDF, the app must try PDFKit text extraction on each page.

**CLERK-002-R02** The app must reuse the embedded text of a page that has readable text, also text from an earlier OCR.

**CLERK-002-R03** The app must run Vision OCR only on a nonblank page that has no text or broken text.
**Why:** OCR is slow. Spec section 7.3. Quality target CLERK-N01.

**CLERK-002-R04** [retired] The app must treat a page as blank when 99.5% or more of its pixels are near white at 72 dots per inch.
**Why:** Author default for the blank-page test. The value can change after tests with real scans.

**CLERK-002-R05** [retired] The app must treat page text as broken when less than 50% of its characters are letters, digits, punctuation, or spaces.
**Why:** Author default. A damaged text layer often has symbols in place of letters. A short text with normal characters is not broken (spec section 7.3).

**CLERK-002-R06** When the app finds the first page that needs OCR, the app must first count each page that needs OCR.

**CLERK-002-R07** If more pages need OCR than `ocr_page_limit`, then the app must do no OCR and must report `too_many_ocr_pages`.
**Why:** Spec section 7.4. The owner set the default of 25 pages. The user can change it (spec section 16). The PROJECT.md non-goal describes the default.

**CLERK-002-R08** [security] If a step needs a temporary text file, then the app must delete the file after success, after failure, and during recovery.

**CLERK-002-R09** [security] The app must not change the bytes of the original PDF during text extraction or OCR.

**CLERK-002-R10** [security] The app must keep the page text on the Mac, and must give it only to the index and to the text sample.

**CLERK-002-R11** The app must use the same text extraction for each classification mode.

**CLERK-002-R12** When a PDF has `first_pages` + 1 pages or fewer, the text sample must contain all pages.
**Why:** Spec section 7.5. With the default of 3, this is 4 pages or fewer.

**CLERK-002-R13** When a PDF has more than `first_pages` + 1 pages, the text sample must contain the first pages and the last page.
**Why:** Spec section 7.5. The number of first pages is the setting `first_pages`.

- Example: a 40-page PDF with `first_pages` 3 gives pages 1, 2, 3, and 40.

**CLERK-002-R14** The app must treat the first pages as workable when their text has `readable_threshold` or more letters and digits.
**Why:** Spec section 7.5. The owner set the default of 120.

**CLERK-002-R15** When the app counts letters and digits, the app must first remove repeated lines and page-number lines.

- Example: a PDF has 3 or more pages. A line on more than half of all pages is a repeated line.
- A PDF with 1 or 2 pages has no repeated lines.
- Example: "Page 2 of 9" and "2" are page-number lines.

**CLERK-002-R16** The app must also treat the first pages as workable when their text has a date, a known entity, and a known document type.
**Why:** Spec section 7.5, item 4. The name lists of the profile (CLERK-003-R19) make the test exact.

- A date is a full date, a month and year, or a year with a label, such as "Statement date".
- When the name lists are empty, as for a new profile, only CLERK-002-R14 applies.

**CLERK-002-R17** If the first pages are not workable, then the text sample must contain the last 6 pages in place of the last page.
**Why:** Spec section 7.5.

**CLERK-002-R24** If the sample with the last 6 pages also fails the tests of R14 and R16, then the app must report `insufficient_text`.
**Why:** Spec section 7.5, item 9. CLERK-004 sends the PDF to `needs-review`.

**CLERK-002-R18** The text sample must contain each page one time, in document order.

- Example: a 7-page PDF with the fallback gives pages 1 to 7, one time each.

**CLERK-002-R19** [security] If PDFKit cannot open a PDF, then the app must report `unreadable` and must not run OCR.

**CLERK-002-R20** If a PDF needs a password to open, then the app must report `password_protected`.

- A PDF that opens with no password, but limits printing or changes, is not password-protected.

**CLERK-002-R21** [retired] If Vision OCR fails on a page, then the app must record the page with `text_source` `none`, and continue.

**CLERK-002-R22** If no page of a PDF has text after OCR, then the app must report `unreadable`.

**CLERK-002-R25** When the text sample is complete, the app must report `text_ready` with the page texts and the sample.

**CLERK-002-R26** The app must show the three text settings in the settings of each profile. A linked profile uses the values of its source profile.
**Why:** Spec sections 4.2 and 16. CLERK-001 owns the links.

**CLERK-002-R23** While the app runs OCR, the interface must continue to respond to user input.
**Why:** Quality target CLERK-N03.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | The feature keeps 23 requirements. | The text tests and the sample rules depend on each other. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, R07, R12, R13, R15, R16, and R20. Added R24 to R26. The feature keeps 26 requirements. | Clarity check. R16 now agrees with spec section 7.5. |
| 2026-12-20 | Necessity review. Retired CLERK-002-R04, R05, and R21. The feature keeps 23 active requirements. | Adopted framework rules. The blank-page and broken-text thresholds were author defaults, and the handling of one failed OCR page is a local choice. The developer chooses them. CLERK-002-R03 keeps the owner rule, and CLERK-002-R22 keeps the result for a PDF with no text. Owner approval: pending. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Related | Routes each outcome of this feature. |
| [CLERK-005-FEATURE](../CLERK-005-archive-index/CLERK-005-FEATURE.md) | Related | Stores the page text for search. |
| [CLERK-003-FEATURE](../CLERK-003-classification/CLERK-003-FEATURE.md) | Related | Sends the text sample to the classifier. |
