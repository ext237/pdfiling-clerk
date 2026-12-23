# CLERK-005-FEATURE: Archive index, tags, and duplicate check

The archive index records each PDF in each archive, writes search tags into filed PDFs, and finds identical PDFs before they are filed again.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), sections 7.1 and 13
**Goals:** CLERK-G02, CLERK-G03

## Goal

The app knows each PDF in each archive, so search takes seconds and a PDF that is already filed is not filed again. The tags in each PDF let the app rebuild the index if the database is lost.

## Digest and open items

**Digest:**
- A SQLite database in the app data holds the index of each archive. It includes PDFs that the app did not file.
- A run with work refreshes the index from the disk before OCR or a model request.
- The app writes tags and its own app data into each writable PDF before it files the PDF.
- Signed and locked PDFs are filed without a change. If the write fails or changes the page count, the original bytes are filed.
- When the queue of a run is empty, the app reads the text of PDFs that it did not file.
- The duplicate check was removed (owner, 2026-12-23). A repeated PDF is filed normally; a taken name gets ` (2)`.
- The index is refreshed when no PDF waits, not before each PDF.
- If the database is lost, the app rebuilds it from the PDFs, with no model.

None.

## Scope

**Included:**

- The index database, refresh, and rebuild.
- Tags and app data in the staged PDF.
- The duplicate check.

**Not included:**

- Search screens and search fields. Reason: CLERK-010 owns search.
- The move to `Possible Duplicates`. Reason: CLERK-004 routes the PDF.
- Text extraction. Reason: CLERK-002 gives the page text.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| Filing engine | Ask for a duplicate check, ask for tags in a staged copy, and add a filed PDF to the index. | Change a signed or locked PDF. |
| User | Search the index through CLERK-010. | Edit the database in the app. |

## Data

**Entity:** `index_entry` (new, one for each PDF in an archive)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `profile_id` | UUID | Yes | The profile of the archive. | Internal |
| `archive_path` | text | Yes | The current path. | Personal |
| `byte_size` | integer | Yes | The exact size in bytes. | Internal |
| `current_fingerprint` | text | Yes | SHA-256 of the file on disk. | Internal |
| `original_fingerprint` | text | No | SHA-256 of the PDF before the app wrote tags. | Internal |
| `original_byte_size` | integer | No | The size before the app wrote tags. | Internal |
| `page_count` | integer | Yes | 0 when the PDF does not open, else 1 or more. | Internal |
| `keywords` | list of text | No | The embedded PDF keywords. | Personal |
| `tags_written` | Boolean | Yes | False for a signed or locked PDF. | Internal |
| `page_texts` | list of `page_text` | No | From CLERK-002, or from a rebuild. | Personal |
| `filing_data` | record | No | Original and filed filename, PDF title, entity, document type, category, document date and precision, period, date filed, and optional fields. CLERK-010 searches them. | Personal |

**States:** None.

## Requirements

**CLERK-005-R01** [security] The app must keep the archive index in a SQLite database in its own data container.
**Why:** The index holds the full text of family documents. Constraint CLERK-C04.

**CLERK-005-R02** The index must contain each PDF in the category folders of each archive root, also PDFs that the app did not file.

- The index does not contain PDFs that wait in an ingest folder, or PDFs in reserved folders.

**CLERK-005-R03** [retired] When a run has a PDF to process, the app must refresh the index of that archive before OCR or a model request.
**Why:** Spec section 13.1. An idle check does not refresh the index (CLERK-011).

**CLERK-005-R04** When the app refreshes an index, the app must record each added, moved, changed, and deleted PDF.

**CLERK-005-R22** If the archive root is not available, then the app must skip the refresh and keep each entry.

**CLERK-005-R23** When a PDF is deleted from the archive, the app must remove its entry with its page text.

**CLERK-005-R24** When a PDF changes, the app must read its keywords and text again, and keep its `filing_data`.

**CLERK-005-R25** When the queue of a run is empty, the app must read the text of each entry with no text, with the OCR limit.
**Why:** Search needs the text of PDFs that the app did not file. The work waits until filing is done, so it does not slow filing (CLERK-N01).

- Example: the user moves a PDF from `Banks` to `Taxes`. The entry keeps its data, and `archive_path` changes.

**CLERK-005-R05** When the app detects a moved PDF, the app must keep its entry when the fingerprint matches.

**CLERK-005-R06** When the engine files a PDF, the app must add the PDF to the index at once.

**CLERK-005-R07** If the database is missing or damaged, then the app must rebuild the index from the archive PDFs.

**CLERK-005-R08** When the app rebuilds the index, the app must read the embedded keywords and app data, and send no model request.

**CLERK-005-R26** [retired] When the app rebuilds `filing_data`, the app must read the app data first, then the filename pattern, then the category folder.

- Example: `Banks/2021-03-31 - Citizens Bank - Statement.pdf` gives the date, the entity, the type, and the category.

**CLERK-005-R27** [retired] If one PDF fails during a rebuild, then the app must add its entry with no text, and continue.

**CLERK-005-R09** When the app rebuilds the index, the app must read the text layers, and run local OCR on pages with no text layer.

**CLERK-005-R10** [retired] While the app rebuilds the index of a profile, the engine must not start a duplicate check for that profile.

- The PDFs of that profile wait in the queue. The main window shows "Rebuilding the index of [profile]".

**CLERK-005-R11** When the result has tags and the staged copy is writable, the app must merge the tags with the existing keywords.

- Example: keywords "bank; 2021", tags "Bank, statement". The new keywords are "bank; 2021; statement".

**CLERK-005-R12** When the app merges keywords, the app must remove duplicates, ignoring case, and keep the existing keywords first.

- The app reads `,` and `;` as separators. It writes `; ` between keywords.

**CLERK-005-R13** When the app writes keywords, it must also write the original fingerprint, the byte size, and `filing_data` as app data.

**CLERK-005-R14** [security] If a PDF is signed or does not allow changes, then the app must file the original bytes and set `tags_written` to false.

**CLERK-005-R15** If the write fails, or the page count of the staged copy changes, then the app must file the original bytes, without tags.

**CLERK-005-R16** When the app does not write tags, the app must set `tags_written` to false in the log record (CLERK-004).

**CLERK-005-R17** [retired] The duplicate check must compare a PDF only with the PDFs in the archive of its own profile, from all runs.
**Why:** Owner decision. Spec section 13.3.

**CLERK-005-R18** [retired] The duplicate check must find candidates whose `byte_size` or `original_byte_size` is the exact size, then compare SHA-256.

**CLERK-005-R19** [retired] The app must treat a PDF as a duplicate when its SHA-256 matches the current or the original fingerprint of an entry.

- Example: a PDF was filed with tags. The same original PDF arrives again. It matches the original fingerprint.

**CLERK-005-R28** [retired] If more than one entry matches, then `duplicate_of` must name the entry that was filed first.

**CLERK-005-R20** [retired] When the app finds a match, the app must first verify that the matching file still exists and still has the recorded fingerprint.

**CLERK-005-R21** [retired] If the matching file is missing or changed, then the app must update the index and continue the check.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Data section, R02, R08, R10, R12, R13, R15, R16, and R18. Added R22 to R28. The feature keeps 28 requirements. | Clarity check. |
| 2026-12-19 | The feature keeps 21 requirements. | The duplicate check needs the app data that the tag rules write. |
| 2026-12-23 | Retired the duplicate check, R17 to R21, and R10. Retired R03: the index is refreshed when no PDF waits. | Owner: duplicates with different bytes passed anyway, and hashing thousands of archived PDFs before each filing is too costly. Revisit with a better method. |
| 2026-12-20 | Necessity review. Retired CLERK-005-R26, R27, and R28. The feature keeps 25 active requirements. | Adopted framework rules. The read order of a rebuild, the handling of one damaged PDF in a rebuild, and the choice among several duplicate matches are local choices. The developer makes them. Owner approval: pending. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Depends on | Stages each PDF, and routes duplicates. |
| [CLERK-010-FEATURE](../CLERK-010-archive-search/CLERK-010-FEATURE.md) | Related | Searches the index. |
| [CLERK-002-FEATURE](../CLERK-002-text-extraction/CLERK-002-FEATURE.md) | Related | Gives the page text and the OCR limit. |
