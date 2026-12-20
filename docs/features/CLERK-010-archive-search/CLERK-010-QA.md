# CLERK-010-QA: Archive search

The acceptance tests for Search Archive, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- An indexed archive of 10,000 synthetic PDFs in two profiles.
- PDFs with full, month, and year dates.
- Invoices with numbers `00412` and `INV-77A`, due dates, and amounts in USD and EUR.

## Cases

**CLERK-010-Q01** Text query

**Covers:** CLERK-010-R01, CLERK-010-R02, CLERK-010-R09, CLERK-010-R10
**Type:** Automated
**Preconditions:** A phrase that occurs only on page 3 of one PDF.

1. Search for an original filename, an entity name in capitals, and a keyword.
2. Search for the phrase in quotes, and for two words from different pages.

**Expected:** Each search finds its PDF. The phrase result shows page 3 and an excerpt. Each result shows its name, category, date, and profile.

**CLERK-010-Q02** Filters and partial dates

**Covers:** CLERK-010-R03, CLERK-010-R04
**Type:** Automated
**Preconditions:** The date test PDFs.

1. Filter by each field.
2. Filter by March 2021, then by all of 2021.

**Expected:** Each filter shows only its PDFs. Step 2 follows the example of CLERK-010-R04.

**CLERK-010-Q03** Invoice and claim numbers

**Covers:** CLERK-010-R05, CLERK-010-R06
**Type:** Automated
**Preconditions:** The invoice PDFs.

1. Search for `00412`, `412`, `inv-77a`, and `INV 77A`.

**Expected:** `00412`, `inv-77a`, and `INV 77A` show their PDFs first. `412` does not match `00412` as an exact number.

**CLERK-010-Q04** Due dates and amounts

**Covers:** CLERK-010-R07, CLERK-010-R08
**Type:** Automated
**Preconditions:** The invoice PDFs.

1. Filter by a due date range.
2. Filter amounts from 100 to 200 USD.

**Expected:** Step 1 uses the due date, not the document date. Step 2 shows no EUR amount, and shows the label of each match.

**CLERK-010-Q05** Open results

**Covers:** CLERK-010-R11, CLERK-010-R12, CLERK-010-R13
**Type:** Manual
**Preconditions:** The phrase result. One PDF moved in Finder after indexing.

1. Open the phrase result. Use Show in Finder.
2. Open the moved PDF.

**Expected:** The PDF opens at page 3. Finder shows the file. Step 2 shows the moved-file text.

**CLERK-010-Q06** Speed

**Covers:** CLERK-010-R16
**Type:** Automated performance test
**Preconditions:** The 10,000-PDF archive.

1. Run 20 different queries. Measure the time to the first results.

**Expected:** Each query shows results within 1 second.

**CLERK-010-Q07** Keyboard and VoiceOver

**Covers:** CLERK-010-R17
**Type:** Manual
**Preconditions:** VoiceOver is on.

1. With the keyboard only, search, filter, and open a result.

**Expected:** Each control works. VoiceOver reads each label.

**CLERK-010-Q08** Query rules, periods, and messages

**Covers:** CLERK-010-R18, CLERK-010-R19, CLERK-010-R20, CLERK-010-R21
**Type:** Automated UI test
**Preconditions:** A statement with the period 2021-02-15 to 2021-03-14. A profile whose archive is unmounted. A query that matches 300 PDFs.

1. Filter by March 2021.
2. Search for a PDF of the unmounted profile, and open it.
3. Search for "zzqx".
4. Run the query with 300 matches.

**Expected:** Step 1 finds the statement. Step 2 shows the archive text. Step 3 shows the no-match text. Step 4 shows 200 results and **Show More**.

**CLERK-010-Q09** Local search and search fields

**Covers:** CLERK-010-R14, CLERK-010-R15
**Type:** Automated
**Preconditions:** A network monitor. A statement with a labeled account number and a labeled invoice number.

1. File the statement. Search for the invoice number, then for the account number.
2. Read the search fields of its index entry.

**Expected:** The app makes no network connection. The invoice number is a search field, and the account number is not. The account number search finds the PDF only through its page text.

## Results

One row for each run of each case. Add new rows at the end.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-010-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
