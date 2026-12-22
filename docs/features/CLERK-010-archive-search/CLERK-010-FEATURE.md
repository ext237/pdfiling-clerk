# CLERK-010-FEATURE: Archive search

The **Search Archive** window finds filed PDFs by text, by filters, and by invoice or claim numbers, due dates, and amounts.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), section 14
**Goals:** CLERK-G02

## Goal

The user finds a filed document with one search, in less than 30 seconds, with no manual search of folders.

## Digest and open items

**Digest:**
- One text query searches names, filing data, keywords, and the page text. All words must match.
- Filters: profile, document date, issuer, document type, category, tags, due date range, and amount range.
- An invoice or claim number finds its PDF, also with leading zeros or letters.
- Each result shows its name, category, date, profile, and the pages where the text occurs. It opens the PDF, or shows it in Finder.
- The first results show within 1 second. The search runs only on the Mac.

None.

## Scope

**Included:**

- The Search Archive window, the query, the filters, and the results.
- The search data in the index, as the table in the spec lists it.

**Not included:**

- Extraction of the optional fields. Reason: CLERK-003 validates the result.
- Index refresh and rebuild. Reason: CLERK-005.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Search, filter, and open results. | Change the index from the search window. |

## Data

**Entity:** `index_entry` (changed: CLERK-005 owns it). Each field below is part of `filing_data`. Entity, document type, category, and profile are in CLERK-005.

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `original_filename` | text | Yes | The name in the ingest folder. | Personal |
| `filed_filename` | text | Yes | The name in the archive. | Personal |
| `pdf_title` | text | No | The title in the PDF. | Personal |
| `document_date` | partial date | No | With its precision. | Personal |
| `period_start`, `period_end` | date | No | Only when the document states a period. | Personal |
| `date_filed` | date and time | Yes | The time of filing. | Internal |
| `invoice_number`, `claim_number` | text | No | Stored as text, with leading zeros and letters. | Personal |
| `due_date` | date | No | Separate from `document_date`. | Personal |
| `amounts` | list of record | No | Label, decimal amount with up to 2 decimals, and ISO 4217 currency code, each only when stated. | Personal |

**States:** None.

## Requirements

**CLERK-010-R01** The **Search Archive** window must have one text query field.

**CLERK-010-R02** The query must search the filenames, the PDF title, the filing data, the keywords, and the page text.

- Each word must match. Text in quotes must match as one phrase.
- The search ignores case and accents.
- PDFs with no filing data are found by their text and names.

**CLERK-010-R03** The window must have filters for profile, document date, issuer, document type, category, and tags.

- A filter can have several values. A PDF matches one of them.
- A PDF must match each filter that the user sets.

**CLERK-010-R04** The date filter must use the document date. It must find a partial date when the range covers its whole month or year.

**CLERK-010-R18** Where a PDF has a statement period, the date filter must also find it when the period overlaps the range.

- Example: a March 2021 range finds `2021-03 - Gas Co - Bill.pdf`. Only a range that covers all of 2021 also finds `2021 - IRS - Notice.pdf`.

**CLERK-010-R05** [retired] When the query matches an invoice or claim number exactly, the app must show that PDF first.

- If several PDFs have the number, the newest document date comes first.

**CLERK-010-R06** The app must compare invoice and claim numbers as text, ignoring case, spaces, and dashes, and keep leading zeros.

- Example: `INV 0042` matches `inv-0042`. `42` does not match `0042`.

**CLERK-010-R07** The window must have a due date range filter and an amount range filter.

**CLERK-010-R08** The amount filter must compare only amounts with the selected currency, and must show the label of each match.

- The currency choice starts with the currency of the Mac region.
- The range includes its two ends. Each label is searched.

**CLERK-010-R09** The app must show for each result the filed name, the category, the date, and the profile.

**CLERK-010-R10** Where a result matches page text, the app must show each matching page number, with an excerpt of up to 200 characters.
**Why:** Author default. Two lines of text show the context.

**CLERK-010-R11** When the user opens a result, the app must show the PDF in its preview at the first matched page.

**CLERK-010-R12** The app must give each result a **Show in Finder** action.

**CLERK-010-R13** If a result file is no longer at its path, then the app must show "This file was moved or deleted outside PDFiling Clerk. The next run updates the index."

**CLERK-010-R19** If the archive of a result is not available, then the app must show "The archive of [profile] is not available."

**CLERK-010-R20** If no PDF matches, then the app must show "No documents match. Check the spelling, or remove a filter."

**CLERK-010-R21** [retired] The app must sort results by match quality, then by document date, newest first, and show 200 results before a **Show More** action.
**Why:** Author default. A long list loads slowly and is hard to read.

**CLERK-010-R14** [security] The app must run each search on the Mac only, and send no query or result to a network service.
**Why:** Spec section 14.1, item 6. Constraint CLERK-C04.

**CLERK-010-R15** [security] The app must not store account numbers or other sensitive identifiers as search fields.

- Sensitive: account, card, and routing numbers, tax IDs, and Social Security numbers.
- Invoice and claim numbers are search fields.

**CLERK-010-R16** [retired] The app must show the first 50 results within 1 second for an archive of 10,000 PDFs.
**Why:** Author default. Goal CLERK-G02 needs a search in less than 30 seconds, with time to read the results.

**CLERK-010-R17** The app must let the user reach the query, each filter, and each result with the keyboard only, with VoiceOver labels.
**Why:** Quality target CLERK-N04.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Data section, R02 to R06, R08, R10, R11, R13, R15, and R16. Added R18 to R21. The feature keeps 21 requirements. | Clarity check. Search is one feature with one query and one result list. |
| 2026-12-20 | Necessity review. Retired CLERK-010-R05, R16, and R21. The feature keeps 18 active requirements. | Adopted framework rules. The order of results, the page size, and the speed target of 1 second were author defaults. Goal CLERK-G02 measures the search time. Owner approval: pending. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-005-FEATURE](../CLERK-005-archive-index/CLERK-005-FEATURE.md) | Depends on | Gives the index and the page text. |
| [CLERK-003-FEATURE](../CLERK-003-classification/CLERK-003-FEATURE.md) | Related | Gives the optional fields in the result. |
