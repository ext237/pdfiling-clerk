# Project: PDFiling Clerk

Why the project exists, who it is for, what success is, and what it does not do.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Owner:** ext237
**Last review:** 2026-12-19
**Done at last review:** None.

## Summary

PDFiling Clerk is a Mac app that files a family archive of PDFs. The user drops PDFs into a folder. The app reads each PDF, finds its date, issuer, and document type, and moves it into one category folder with a consistent name. The user can search the archive, review problem files, and undo a filing. The archive has thousands of scanned and misnamed PDFs, and filing them by hand takes too long.

## Problem

The owner's family has thousands of PDFs: bank statements, bills, tax forms, and scanned papers. Many files have unclear names, or are in the wrong folder. Finding one document takes a long search. Filing each new document by hand takes time, and people file the same type of document in different ways.

## Users and stakeholders

| Person or group | Role | What they need |
| --- | --- | --- |
| Owner (ext237) | User. Decides the scope and approves the releases. | Files all PDFs correctly with little work, and finds each document with one search. |
| Family members | Users on the owner's Mac | Drop PDFs into a folder and trust that each PDF goes to the correct place. |
| Future public users | Possible users of a later version | A version that can be localized and published later. |

## Goals

**CLERK-G01** The family's PDFs are in the correct folders, with consistent names, and with no manual work.
**Measure:** The share of sample PDFs that get the correct folder and filename with no review.
**Target:** 90% or more.
**Method:** Run a labeled set of sample PDFs on the owner's Mac Studio with a local model.

**CLERK-G02** The user finds a filed document with one search, not a manual search of folders.
**Measure:** The time to find a known document with Search Archive.
**Target:** Under 30 seconds for each of 10 known documents.
**Method:** The owner searches for 10 known documents in a test archive.

**CLERK-G03** The family never loses a PDF during filing.
**Measure:** The number of PDFs lost or overwritten during the failure and interruption tests.
**Target:** 0.
**Method:** Run the failure and recovery acceptance checks of the owner's specification.

## Non-goals

| Non-goal | Reason |
| --- | --- |
| Mac App Store release, notarization, or paid enrollment in version 1 | The owner builds and runs version 1 from Xcode. A Store release can come later. |
| More than one user, or sync between Macs | Version 1 is for one user on one Mac. |
| Languages other than English in version 1 | The interface strings are ready for translation, but version 1 is English only. |
| OCR of a PDF with more than 25 pages that need OCR | Such a PDF is too slow to OCR in the app. The user runs OCR with another app. |
| A copy mode that keeps the original PDF in place | The app always moves each PDF. |
| Hand-written or edited sorting rules | Only the app creates rules, from successful filings. The user can turn off or delete a rule. |
| A duplicate check across profiles | Each profile checks for duplicates only in its own archive. |
| Analytics or telemetry | The archive holds private family documents. |

## Constraints

**CLERK-C01** The product runs on macOS 15 Sequoia or later, on one Mac, for one user.

**CLERK-C02** The product is a native SwiftUI app and a command-line tool that share one processing engine.

**CLERK-C03** The app uses the App Sandbox, and keeps folder access with security-scoped bookmarks. The owner builds version 1 locally from Xcode.

**CLERK-C04** Document text leaves the Mac only when the user selects a hosted model and accepts the warning. Original PDFs and local paths never leave the Mac.

**CLERK-C05** The app never overwrites a file. The app removes an original PDF only after the archive copy is verified and durably committed.

**CLERK-C06** The interface is in English, with each string in a String Catalog.

## Quality targets

**CLERK-N01** On the owner's Mac Studio with a local model, the app files a PDF in 30 seconds or less, on average.

**CLERK-N02** An idle background check exits with no archive scan, no OCR, and no model request.

**CLERK-N03** The interface stays responsive during OCR and model requests.

**CLERK-N04** Each window works with VoiceOver and with the keyboard only.

## Feature map

| Rank | Feature | Name | Serves | Depends on |
| --- | --- | --- | --- | --- |
| 1 | [CLERK-001](../features/CLERK-001-filing-profiles/) | Filing profiles and folder access | CLERK-G01, CLERK-C03 | None |
| 2 | [CLERK-002](../features/CLERK-002-text-extraction/) | Text extraction and OCR | CLERK-G01 | None |
| 3 | [CLERK-003](../features/CLERK-003-classification/) | Classification modes and model providers | CLERK-G01, CLERK-C04 | CLERK-002 |
| 4 | [CLERK-004](../features/CLERK-004-filing-engine/) | Filing engine, log, and crash recovery | CLERK-G01, CLERK-G03, CLERK-C05 | CLERK-001, CLERK-003 |
| 5 | [CLERK-005](../features/CLERK-005-archive-index/) | Archive index, tags, and duplicate check | CLERK-G02, CLERK-G03 | CLERK-004 |
| 6 | [CLERK-006](../features/CLERK-006-processing-control/) | Processing control and Recent Activity | CLERK-G01 | CLERK-004, CLERK-005 |
| 7 | [CLERK-007](../features/CLERK-007-filing-categories/) | Filing categories | CLERK-G01 | CLERK-001, CLERK-004 |
| 8 | [CLERK-008](../features/CLERK-008-learned-rules/) | Learned rules and Local Rules mode | CLERK-G01 | CLERK-003, CLERK-007 |
| 9 | [CLERK-009](../features/CLERK-009-review-and-undo/) | Filing Log, review, and undo | CLERK-G01, CLERK-G03 | CLERK-004, CLERK-006 |
| 10 | [CLERK-010](../features/CLERK-010-archive-search/) | Archive search | CLERK-G02 | CLERK-005 |
| 11 | [CLERK-011](../features/CLERK-011-cli-and-background/) | Command-line tool and background watching | CLERK-G01, CLERK-C02 | CLERK-006 |
| 12 | [CLERK-012](../features/CLERK-012-settings-backup/) | Settings backup and restore | CLERK-G01 | CLERK-001, CLERK-007, CLERK-008 |

## Milestones

None.

## Assumptions

| Assumption | Test |
| --- | --- |
| A local Ollama model can file 90% of the PDFs correctly. | Run the labeled sample set with two local models, and compare the results. |
| A background job in the sandbox can open the bookmarked folders, the shared settings, and the Keychain while the app is closed. | Build a small prototype with a LaunchAgent registered by the app. |
| Most PDFs with more than 25 pages already have a text layer. | Count the pages that need OCR in a sample of the owner's long PDFs. |
| Writing keywords and app data into a PDF does not change its visible content. | Compare the pages before and after the write, on a sample of different PDF types. |

## Risks

**Pre-mortem:** 2026-12-19

| Risk | Type | Owner | Plan |
| --- | --- | --- | --- |
| Local models file too many PDFs incorrectly, so the user must review most files. | value | ext237 | Test the accuracy on the labeled sample early. Use learned rules and name reuse. Compare local and hosted models. |
| The sandboxed background job cannot open folders or the Keychain while the app is closed. | feasibility | ext237 | Build the prototype of the background job first. If it fails, process only while the app is open. |
| Writing tags into a PDF damages the file or changes its appearance. | feasibility | ext237 | Write only to a staged copy. Verify the copy before the move. Never change signed or locked PDFs. |
| A hosted model service receives private document text that the user did not expect. | security | ext237 | Show the warning before the first hosted request. Send only the selected pages. Record the provider and model in the log. |
| Overlapping folders cause a filed PDF to enter intake again, or to go to the wrong profile. | usability | ext237 | Exclude category folders and reserved folders from intake. Test separate, nested, and shared roots. |
| An interruption during a move loses a PDF or leaves two copies. | feasibility | ext237 | Use intent records, staged copies, and recovery on restart. Test interruptions before and after each step. |
| A later Mac App Store release cannot include the command-line tool or the background job. | viability | ext237 | Examine the sandbox limits before the owner decides to publish. |

## Open items

**CLERK-O01** [retired] What are the target dates for the goals and the assumptions?
**Blocking:** no
**Options:** A) Proposed target dates. B) No target dates.
**Recommendation:** None.
**Decision:** B. The owner decided that the project documents have no target dates or deadlines. Scheduling is not part of these documents.

**CLERK-O02** [retired] What is the target time to find a known document (CLERK-G02)?
**Blocking:** no
**Options:** A) Under 30 seconds. B) Under 60 seconds.
**Recommendation:** A, because the search runs on a local index.
**Decision:** A. Under 30 seconds.

**CLERK-O03** [retired] Is VoiceOver and keyboard-only use a quality target (CLERK-N04)?
**Blocking:** no
**Options:** A) Yes, for each window. B) No target in version 1.
**Recommendation:** A, because a later public release needs it, and it costs less to build it in from the start.
**Decision:** A. Each window works with VoiceOver and with the keyboard only.

## Glossary

| Term | Meaning in this project |
| --- | --- |
| Filing profile | A named set of settings, such as Personal or Work, with one ingest folder and one archive root. |
| Ingest folder | The folder where the user drops PDFs for filing. |
| Archive root | The folder that holds the category folders of a profile. |
| Category | A folder directly below an archive root. The archive has one level of categories. |
| Reserved folder | One of the folders Possible Duplicates, password-protected, and needs-review in an ingest folder. |
| Filing | Moving one PDF from an ingest folder into a category, with a new filename. |
| Processing | The state when the Start button is on. |
| Learned rule | A saved set of match criteria and a date method that can file a similar PDF again. |
| Hold | A mark that keeps a PDF out of automatic processing until the user releases it. |
| Local Rules | The classification mode that files PDFs with learned rules and no model. |

## Sources

| File | Summary | Read on |
| --- | --- | --- |
| [app-documentation/PDFiling_Clerk_Spec.md](../../app-documentation/PDFiling_Clerk_Spec.md) | The owner's approved specification for version 1. It consolidates the first brief, the updated brief, and all owner decisions. | 2026-12-19 |

## Changes

| Date | Change | Reason | Approved by |
| --- | --- | --- | --- |
| 2026-12-19 | First version. | New project. | ext237 |
| 2026-12-19 | Feature map: CLERK-012 serves CLERK-G01, not CLERK-G03. | Clarity check. A settings backup saves setup work. It does not keep PDFs safe. | ext237 |
