# Milestone 4 review

**Date:** 2026-12-27
**Scope:** the whole codebase, with extra care for everything since the milestone 3 review (commit b87dd1d): CLERK-014 (making PDFs smaller with the bundled qpdf, page rebuilds, the original file) and CLERK-015 (converting images, text documents, web archives, RTFD documents and emails to PDF), and the Settings changes.
**Who did what:** Codex did the code review (correctness, reliability, performance, tidiness). Claude checked each finding against the code, did the security review, and wrote the tests and task specs. The local coder (qwen3-coder:30b) made the fixes in 6 tasks: 4 passed on the first try. In T15 its code was right, but Claude's test compared paths without resolving `/var` to `/private/var`. In T09 it removed the new file on success too, so Claude wrote that change, and also T16.

## Checks run

| Check | Result |
| --- | --- |
| `swift test`, all suites | 422 tests pass. |
| `swift test --sanitize=thread`, the conversion, filing and compression suites | No data race reported. |
| `swiftlint` | 0 errors, 43 warnings (older code, plus the email fields `to`/`cc` and the paper name `a4`). |
| Debug build of the app | Builds, no warnings. |
| Entitlements | App: sandbox, App Group, user-selected folders read-write, app-scope bookmarks, network client. qpdf: sandbox and inherit only. No change since milestone 3 except the qpdf helper. |
| Probe: does macOS 27 fetch outside pictures when it reads HTML? | No. A local test server saw no request for `img`, `image`, `input`, CSS `url()`, `image-set()`, escaped CSS or `link`, with or without a base address, while reading or drawing. Outside pictures become placeholder icons. |

## Fixed in the review

| Finding | Severity | Fix | Task |
| --- | --- | --- | --- |
| A file that could not be converted, or was left in place for any other reason, showed its reason only in the main window, not in the Filing Log (CLERK-015-R09). | Important | Each file left in place gets a history line with the outcome Error and the redacted reason. | CLERK-015-T15 |
| The check before a changed PDF replaces the original passed a page that kept 90% of its text (CLERK-014-R09 says all of it). | Important, data loss | Every character but spaces and line breaks must be kept. | CLERK-014-T08 |
| A PDF filed unchanged because the steps ran out of time, the new file failed a check, or it could not be written, said nothing (CLERK-014-R09, R14). | Medium | `PDFShrink.attempt` gives the outcome and the reason, and the reason ends the Filing Log line. | CLERK-014-T09 |
| Conversion ran entirely on the main actor, so a large file held up the window. | Medium, performance | The file is read and the PDF written off the main actor; only the AppKit text reading and drawing run on it. | CLERK-015-T16 |
| A small image file with a huge pixel size, or a PDF page with a huge box, was decoded or drawn whole and could use up the memory, again on each run. | Medium, reliability | Pictures are drawn at most 10,000 pixels on the long side, and pages at most 200 million pixels. | CLERK-015-T18 |
| The HTML cleaner works from a list of elements and attributes, and missed `<image src>`, `<input type="image" src>`, `<bgsound>`, CSS `image-set()` and CSS escapes such as `u\72 l(`. | Low, second guard (see the probe) | Any attribute whose value is an outside address (`http:`, `https:`, `ftp:`, `file:`, `//`) is removed, except a link's `href`. CSS escapes are written out before cleaning, and image sets are removed. | CLERK-015-T17-SUB1, SUB2 |

## Checked, no change

- **Staged publishing:** the move never overwrites a file, the source fingerprint is checked again before the original is touched, and converted and compressed PDFs are verified before the original goes to the Trash, to Original Copies, or is deleted.
- **RTFD folders:** only folders with the `.rtfd` extension, and only when Text documents is on, are queued; their contents are skipped. A link inside one is not a regular file, so it is neither counted nor fingerprinted. The original is moved, copied or deleted as one folder; a link is copied or removed as a link, never followed.
- **Web archives** are read as a property list, never opened in a web view. Only image resources are put into the page, as `data:` addresses; frames are removed.
- **Emails:** attachments are listed by name and never opened. Pictures sent inside the email become `data:` addresses; every other picture is removed.
- **qpdf** runs as a sandboxed helper with an argument list (no shell), on files in the app's temporary folder, with a time limit.
- **Temporary files** are in the app's own container, named with a UUID, and removed after each file.
- **Log text:** the new reasons are fixed sentences; the history reason is redacted as the move log's.
- **Codex findings taken in part:** "conversion on the main actor" (the AppKit text steps stay on the main actor, which the HTML reader needs).

## Left for later

- A folder named `something.rtfd` that is not an RTFD document is turned into a PDF if it holds a `TXT.rtf`, and then handled as the original. Finder shows such folders as one document, so this is unlikely.
- A file left in place gets a new Filing Log line on each run that sees it again.
