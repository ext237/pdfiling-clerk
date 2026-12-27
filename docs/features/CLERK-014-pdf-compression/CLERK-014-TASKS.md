# CLERK-014-TASKS: Smaller PDFs and searchable scans

| Task | Title | Result | Covers | Depends on | Status |
| --- | --- | --- | --- | --- | --- |
| CLERK-014-T01 | Bundled qpdf | qpdf in the app's Helpers folder, signed with the app, and a Swift call that runs it with a time limit. | R06, R14 | — | Done |
| CLERK-014-T02 | Settings | The R01 settings in the profile model, the Compression page, and the searchable checkbox. | R01, R02 | — | Done |
| CLERK-014-T03 | Page check | Which pages are scanned, their image dpi, and whether they have colour. | R03, R04 | — | Done |
| CLERK-014-T04 | Word places | An OCR call that gives each line and where it was read. | R05 | — | Done |
| CLERK-014-T05 | Page rebuild | A scanned page drawn again at a level, in grayscale when asked, with invisible text. | R04, R05 | T03, T04 | Done |
| CLERK-014-T06 | Filing step | The steps in the staged move: mark, checks, size rule, time limit, and the Filing Log sizes. | R07–R10, R13, R14 | T01, T02, T05 | Done |
| CLERK-014-T07 | Original file | Trash, Original Copies, or delete; the reserved name. | R11, R12 | T06 | Done |
| CLERK-014-T08 | Strict text check | Every character of each page's text is kept; only spaces and line breaks may differ. | R09 | — | Ready |
| CLERK-014-T09 | Why filed unchanged | Out of time, failed checks or a write failure: the Filing Log reason says so. | R09, R14 | T08 | Ready |
