# CLERK-014-FEATURE: Smaller PDFs and searchable scans

When the app files a PDF, it can make the file smaller and put the text it read from scanned pages into the PDF, so Spotlight and Preview can search it.

**Status:** Built, waiting for the owner's hand test
**Approved by:** ext237, 2026-12-24 (decisions in the conversation of that day)
**Sources:** Owner request, 2026-12-24: "I want to be able to reduce the size of PDFs, especially image-heavy PDFs. And for PDFs that are not large with images, to at least compress slightly even PDFs that are just text." "I never want to squash a file twice." "Delete", "Move to Trash", "Keep a copy in the Original Copies Folder".
**Goals:** CLERK-G01

## Goal

An archive of scans takes a fraction of the space, stays sharp enough to read, and every scanned page can be searched in Finder, Spotlight and Preview.

## Digest and open items

**Digest:**
- Three steps, each one a setting of the profile: make the file smaller without quality loss (on), compress scanned page images (off), and add the read text to scanned pages (on).
- A scanned page is one picture that covers the page, with no text of its own. Only scanned pages are drawn again. Text, drawings and other pages are kept as they are.
- Image levels: High (300 dpi, 90%), Balanced (200 dpi, 80%, default), Small (150 dpi, 70%), Smallest (150 dpi, 60%). A page that is already at or below the level's resolution is not compressed again.
- Measured on 2026-12-24: a 300 dpi colour scan, 8.7 MB, became 3.7 MB at Balanced; a 249-page text PDF, 996 KB, became 648 KB without quality loss.
- A changed PDF gets a mark in its app data. A PDF with the mark is never compressed again.
- The original goes to the Trash (default), to the Original Copies folder of the ingest folder, or is deleted.

None.

## Scope

**Included:**

- The three steps, for each PDF that goes to a category folder.
- The Compression page in Settings, and the searchable-scans checkbox in Settings > Profile.
- The Original Copies folder.

**Not included:**

- Compressing pictures on pages that also have text or drawings. Reason: the page would have to be split into its parts; a later version.
- Compressing PDFs already in the archive. Reason: not asked for; a later command could do it.
- PDFs that go to a reserved folder. Reason: they wait for a person and keep their file as it is.

## Requirements

**CLERK-014-R01** Each profile must have these settings, with these defaults, in its own settings. A linked profile uses the settings of its source (CLERK-001-R12).

| Setting | Default |
| --- | --- |
| Make PDFs smaller without quality loss | On |
| Compress scanned page images | Off |
| Image quality: High, Balanced, Small, Smallest | Balanced |
| Convert scanned pages to grayscale | Off |
| Make scanned pages searchable | On |
| Original file: Move to Trash, Keep a copy in the Original Copies folder, Delete | Move to Trash |

**CLERK-014-R02** Settings must have a **Compression** page with a profile picker and every setting of R01 except **Make scanned pages searchable**, which is in Settings > Profile under Rename files.

- Image quality is turned off while Compress scanned page images is off. Convert to grayscale stays on, because it works alone (R04).
- The Original file choices are turned off while no setting changes files.
- The page explains each level in one line, such as "Balanced: 200 dpi, 80% JPEG. Good for most scans."
- **Delete** says "The original cannot be got back."

**CLERK-014-R03** The engine must treat a page as scanned when it has one image that covers at least 90% of the page, with or without embedded text.
**Why:** Many scanners add an invisible text layer. Owner's test scan had one and was not made smaller.

- A redrawn page that had embedded text keeps that text as invisible lines at the same places. R05 adds OCR text only to pages without text.

- The engine reads the image from the page itself, and reads its text again with OCR when it adds the text of R05, so pages that the first read skipped are searchable too.

**CLERK-014-R04** When Compress scanned page images is on, the engine must draw each scanned page again as one JPEG image at the dpi and quality of the level, unless the page image is already at or below that dpi.
**Why:** The resolution saves more space than the JPEG quality, so each level sets both. Owner: "about 80% for images is a good start".

- A page whose image has no colour becomes grayscale. With Convert scanned pages to grayscale on, each scanned page becomes grayscale.
- With Convert scanned pages to grayscale on and Compress scanned page images off, the engine draws each colour scanned page again in grayscale at its own dpi, at most 300, with 90% JPEG. Owner: someone "may want to maintain the quality, but remove the color to save space".

**CLERK-014-R05** When Make scanned pages searchable is on, the engine must add the OCR text of each scanned page as invisible text at the place where it was read.

- The page looks the same. Selecting text in Preview selects the read words.

**CLERK-014-R06** When Make PDFs smaller without quality loss is on, the engine must write the file again with compressed object streams and the best lossless compression, without changing any page.

**CLERK-014-R07** [security] The engine must not change a PDF that is signed, needs a password, or limits changes. It is filed unchanged.

**CLERK-014-R08** The engine must keep the original bytes when the changed file is not smaller, unless only the text of R05 was added.

**CLERK-014-R09** [data loss] Before a changed file replaces the original, the engine must check that it opens, has the same number of pages, and keeps the embedded text of each page. If a check fails, the original is filed unchanged and the Filing Log reason says so.

**CLERK-014-R10** When the engine changes a PDF, it must write a mark in the app data of the PDF (CLERK-004 tags) with the date, the steps, the level, and the size before. The size after is in the Filing Log reason (R13), because the lossless step runs after the mark is written. The engine must not run R04 to R06 on a PDF that has the mark.
**Why:** Owner: "I never want to squash a file twice."

**CLERK-014-R11** When the filed PDF was changed by R04 to R06, the engine must handle the original as the Original file setting says.

- Move to Trash: the original goes to the Trash. If the volume has no Trash, it goes to the Original Copies folder, and the Filing Log reason says so.
- Keep a copy: the original goes to `Original Copies` in the top ingest folder, with its name, and ` (2)` when the name is taken.
- Delete: the original is deleted after the filed copy is checked (CLERK-004 staged move).
- A PDF that was not changed is moved as before (CLERK-004).

**CLERK-014-R12** `Original Copies` must be a reserved folder name: no scan, sort, index or category uses it (CLERK-007-R13).

**CLERK-014-R13** The Filing Log reason of a changed PDF must end with its sizes, such as "Made smaller: 8.7 MB to 3.7 MB."

**CLERK-014-R14** The engine must finish the steps of one PDF within the model time limit of CLERK-003, and file the original unchanged when it takes longer.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-24 | First version. | Owner request. |
| 2026-12-24 | R10: the mark holds the size before; the size after is in the Filing Log. R03: the rebuild reads the page with OCR itself. | Found while building. |
| 2026-12-25 | R02: the Original file choice is titled "After PDF Compression", with the choices stacked. | Owner request. |
| 2026-12-25 | R03: scanned pages may have a text layer, which a redrawn page keeps. R04: grayscale works alone. R02: Original file choices are off while nothing changes files. | Owner's hand test: a 2.4 MB scan was not made smaller. |
| 2026-12-27 | Code review: R09 keeps every character of each page's text, no longer 90% (T08); a PDF filed unchanged after a stopped or failed step says why (T09). | Codex review. |

## Related

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Depends on | The staged move, the tags and the app data. |
| [CLERK-002-FEATURE](../CLERK-002-text-extraction/CLERK-002-FEATURE.md) | Depends on | The OCR text and where each word was read. |
| [CLERK-001-FEATURE](../CLERK-001-filing-profiles/CLERK-001-FEATURE.md) | Related | Profile settings and links. |
