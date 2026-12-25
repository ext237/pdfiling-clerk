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

## Threat model

The attackers and the input sources that the feature SEC documents use. A feature does not add an attacker that this table puts out of scope.

| Attacker or input source | In scope | Reason |
| --- | --- | --- |
| The content of a PDF or another file in an ingest folder | Yes | PDFs come from banks, email, and scans. The app treats their text as data. |
| The result of a model | Yes | A model can return crafted names or text. The app validates each result. |
| A hosted model service, and the network to it | Yes | Document text leaves the Mac in Online mode (CLERK-C04). |
| A process of the same macOS user that changes the data container, the settings, or the Keychain items of the app | No | Version 1 is for one user on one Mac (CLERK-C01), and the App Sandbox protects the container. The app still validates its stored data when it loads it, and refuses data that it cannot decode. |
| Another user account on the Mac | No | Version 1 is for one user on one Mac (CLERK-C01). |
| A person with physical access to the unlocked Mac | No | The macOS account controls access to the Mac. |

## Feature map

| Rank | Feature | Name | Serves | Depends on | Milestone |
| --- | --- | --- | --- | --- | --- |
| 1 | [CLERK-001](../features/CLERK-001-filing-profiles/) | Filing profiles and folder access | CLERK-G01, CLERK-C03 | None | Milestone 1 |
| 2 | [CLERK-002](../features/CLERK-002-text-extraction/) | Text extraction and OCR | CLERK-G01 | None | Milestone 1 |
| 3 | [CLERK-003](../features/CLERK-003-classification/) | Classification modes and model providers | CLERK-G01, CLERK-C04 | CLERK-002 | Milestone 1 |
| 4 | [CLERK-004](../features/CLERK-004-filing-engine/) | Filing engine, log, and crash recovery | CLERK-G01, CLERK-G03, CLERK-C05 | CLERK-001, CLERK-003 | Milestone 1 |
| 5 | [CLERK-005](../features/CLERK-005-archive-index/) | Archive index, tags, and duplicate check | CLERK-G02, CLERK-G03 | CLERK-004 | Milestone 3 |
| 6 | [CLERK-006](../features/CLERK-006-processing-control/) | Processing control and Recent Activity | CLERK-G01 | CLERK-004 | Milestone 1 |
| 7 | [CLERK-007](../features/CLERK-007-filing-categories/) | Filing categories | CLERK-G01 | CLERK-001, CLERK-004 | Milestone 1 |
| 8 | [CLERK-008](../features/CLERK-008-learned-rules/) | Learned rules and Local Rules mode | CLERK-G01 | CLERK-003, CLERK-007 | Milestone 3 |
| 9 | [CLERK-009](../features/CLERK-009-review-and-undo/) | Filing Log | CLERK-G01, CLERK-G03 | CLERK-004, CLERK-006 | Milestone 3 |
| 10 | [CLERK-010](../features/CLERK-010-archive-search/) | Archive search | CLERK-G02 | CLERK-005 | Milestone 3 |
| 11 | [CLERK-011](../features/CLERK-011-cli-and-background/) | Command-line tool and background watching | CLERK-G01, CLERK-C02 | CLERK-006 | Milestone 3 |
| 12 | [CLERK-012](../features/CLERK-012-settings-backup/) | Settings backup and restore | CLERK-G01 | CLERK-001, CLERK-007, CLERK-008 | Milestone 3 |
| 13 | [CLERK-013](../features/CLERK-013-ollama-connection/) | Ollama address and connection status | CLERK-G01 | CLERK-003 | Milestone 3 |
| 14 | [CLERK-014](../features/CLERK-014-pdf-compression/) | Smaller PDFs and searchable scans | CLERK-G01 | CLERK-002, CLERK-004 | Milestone 4 |
| 15 | [CLERK-015](../features/CLERK-015-convert-to-pdf/) | Convert other files to PDF | CLERK-G01 | CLERK-004, CLERK-014 | Milestone 4 |

## Scope baseline

Each feature, the source sentence that asks for it, and the earliest source that asks for it. The first owner brief is the earliest source. The owner spec replaced it on 2026-12-19.

| Feature | Source sentence | Earliest source | Milestone |
| --- | --- | --- | --- |
| CLERK-001 | "Choose a Drop folder (source) and an Archive folder (destination) using macOS folder pickers. Persist authorized access across launches." Profiles and linked settings come from the owner spec, section 4. | First owner brief | Milestone 1 |
| CLERK-002 | "Read embedded text with PDFKit. Render pages without usable text and OCR them with Vision." | First owner brief | Milestone 1 |
| CLERK-003 | "Send the extracted text and current folder list to the local model. Require a validated structured result." Online mode and Local Rules mode come from the owner spec, section 8. | First owner brief | Milestone 1 |
| CLERK-004 | "Use `YYYY-MM-DD - Entity - Document Type.pdf`." "Write and flush an intent record before creating a folder or transferring a PDF." | First owner brief | Milestone 1 |
| CLERK-005 | "The app creates and manages a SQLite database in its application data." | Owner spec, section 13 | Milestone 3 |
| CLERK-006 | "Provide Start, Pause, and Resume, current filename, progress counts, and a view of folders created and files needing attention." Recent Activity comes from the owner spec, section 5.2. | First owner brief | Milestone 1 |
| CLERK-007 | "Use the existing generic categories as the starting list." "Accept a safe, generic folder name and create that immediate child directory." The Filing Categories page comes from the owner spec, section 10. | First owner brief | Milestone 1 |
| CLERK-008 | "After a successful filing in Offline or Online mode, the app validates the proposed rule against the document." | Owner spec, section 9 | Milestone 3 |
| CLERK-009 | "The app has a Filing Log with filters for profile, date range, and outcome." | Owner spec, section 15 | Milestone 3 |
| CLERK-010 | "Search Archive has a text query." | Owner spec, section 14 | Milestone 3 |
| CLERK-011 | "PDFiling Clerk has a native SwiftUI app and a command-line tool (CLI)." The first owner brief says: "Folder watching and retention decisions can be considered separately." | Owner spec, section 2 | Milestone 3 |
| CLERK-012 | "Settings has Export Settings Backup and Restore Settings Backup." | Owner spec, section 17 | Milestone 3 |

## Milestones

| Milestone | Date |
| --- | --- |
| Milestone 1 | None. |
| Milestone 2 | None. |
| Milestone 3 | None. |

Milestone 1 holds the smallest set of features that does the core job of the first owner brief. That job is a run that the user starts. The run files PDFs from an ingest folder into the category folders of an archive. It uses text extraction, a local model, safe filing, and a log.

Milestone 1 builds only the core-path tasks of its features. The task map of each feature names those tasks. The other tasks of these features build in milestone 2.

Milestone 2 holds the other features of version 1. A feature of milestone 2 keeps its feature spec, and has no tasks until milestone 1 is Done.

**Size budget:** The tasks of milestone 1 cover 126 requirements. Milestone 1 has 28 tasks: 6 Done and 22 open. The plan estimate of the open tasks is 96 agent runs. When the requirements of milestone 1 go above 155, or the tasks go above 35, the owner approves a new budget.

The run lock task CLERK-011-T02 builds in milestone 1, because Start (CLERK-006-R03) uses it.

Milestone 2 makes filing trustworthy for daily use: the Folders page and better sorting (CLERK-007). Owner, 2026-12-23.

Milestone 3 holds the archive index with tags (CLERK-005, done), the Filing Log (CLERK-009, done), learned rules (CLERK-008), archive search (CLERK-010), the command-line tool and background watching (CLERK-011), and settings backup (CLERK-012).

**Milestone 3 to-do:**

- **Second read before needs-review.** Done, 2026-12-23. When a PDF is headed for needs-review (for example, "The document has no date"), read the first 2 and last 2 pages again with text recognition, also pages that already have embedded text, so handwriting such as a handwritten date is found. Add that text to the sample and ask the model once more. Only when the second answer still fails does the PDF go to needs-review. Every other PDF gets one model call, as now. Owner, 2026-12-23.
- **Sorting cases to retest with learned rules.** These are test cases, not text for the model instructions, which stay generic. A pet's vet bill goes to "Medical and Dental". A credit union account statement goes to "Credit Cards"; the owner expects the bank or credit union folder. Owner, 2026-12-23.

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

**CLERK-O04** [closed] Do you accept the scope baseline, the milestones, and the size budget?
**Blocking:** no
**Options:** A) Accept milestone 1 with CLERK-001, CLERK-002, CLERK-003, CLERK-004, CLERK-006, and CLERK-007, and the size budget. B) Change the features of milestone 1.
**Recommendation:** A, because these features do the core job of the first owner brief. The other features come only from the later owner spec.
**Decision:** A. Milestone 1 builds only the core-path tasks of its features, and the name variant check of CLERK-007.
**Decided by:** ext237, 2026-12-20.

**CLERK-O05** [closed] Do you accept the threat model?
**Blocking:** no
**Options:** A) Accept the table. B) Put a process of the same macOS user in scope.
**Recommendation:** A, because version 1 is for one user on one Mac, in the App Sandbox. The app still validates its stored data.
**Decision:** A. Accept the table.
**Decided by:** ext237, 2026-12-20.

**CLERK-O06** Does Online mode move out of CLERK-003 into a new feature of milestone 2?
**Blocking:** no
**Options:** A) Move Online mode, the API keys, and the hosted-service warning into a new feature of milestone 2. B) Keep them in CLERK-003, in milestone 1.
**Recommendation:** A, because the first owner brief asks only for a local model. About 11 requirements of CLERK-003 then move out of milestone 1.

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
| [docs/intake/PDFiling_Clerk_Spec.md](../intake/PDFiling_Clerk_Spec.md) | The owner's approved specification for version 1. It consolidates the first brief, the updated brief, and all owner decisions. | 2026-12-19 |
| [docs/intake/PDF_Sorter_Developer_Brief.md](../intake/PDF_Sorter_Developer_Brief.md) | The first owner brief: one drop folder, one archive folder, Copy or Move, and a run that the user starts. The owner spec replaced it. It is the earliest source of the scope baseline. | 2026-12-20 |

## Changes

| Date | Change | Reason | Approved by |
| --- | --- | --- | --- |
| 2026-12-19 | First version. | New project. | ext237 |
| 2026-12-19 | Feature map: CLERK-012 serves CLERK-G01, not CLERK-G03. | Clarity check. A settings backup saves setup work. It does not keep PDFs safe. | ext237 |
| 2026-12-20 | Added the Scope baseline, the Threat model, the Milestone column, the Milestones, and the size budget. Added open items CLERK-O04 to CLERK-O06, and the first owner brief in Sources. CLERK-006 depends on CLERK-004 only. | Adopted framework rules after the framework review. The Related section of CLERK-006 names only CLERK-004 as a dependency. | ext237 |
| 2026-12-20 | Milestone 1 builds only the core-path tasks of its features. The size budget changed to 28 tasks and 96 agent runs. Added the name variant check, CLERK-007-R28 and R29, to milestone 1. | The owner cut milestone 1 to the core path. | ext237 |
| 2026-12-23 | Milestone 2 holds CLERK-005, CLERK-007 (rest), and CLERK-009. CLERK-008, CLERK-010, CLERK-011, and CLERK-012 move to the new milestone 3. Added the milestone 3 to-do list. | Milestone 2 held six features, too many for one milestone. Undo comes before learned rules, because rules are built from corrections. | ext237 |
| 2026-12-23 | CLERK-009 moves to milestone 3. | Owner: other filing issues wait until the rules work. | ext237 |
| 2026-12-23 | CLERK-005 moves to milestone 3. Milestone 2 is CLERK-007 only. | Owner decision after the milestone 2 review. | ext237 |
| 2026-12-23 | New requirements CLERK-004-R38, R39 and CLERK-001-R36: a Rename files setting for each profile, and a duplicate gets the name of its match. Built first in milestone 3. | Owner request after the duplicate hand test. | ext237 |
| 2026-12-23 | New feature CLERK-013: the Ollama address field and the connection status in Settings. Built in milestone 3, after the Rename files setting. | Owner request: Ollama settings must be discoverable, not hard coded. | ext237 |
| 2026-12-24 | New feature CLERK-014: smaller PDFs, searchable scans, and the Original Copies folder. Milestone 4. | Owner request. | ext237 |
| 2026-12-25 | New feature CLERK-015: images, text documents and emails turned into PDFs on the Mac, with no other app. Milestone 4. | Owner request. | ext237 |
| 2026-12-23 | The duplicate check is removed (CLERK-005-R17 to R21, R10, R03; CLERK-004-R39). The index stays for tags and search, and refreshes when no PDF waits. | Owner: it missed duplicates whose bytes differ, and a list of hashes of thousands of PDFs is not wanted. Revisit with a better method. | ext237 |
| 2026-12-23 | CLERK-009 becomes the Filing Log only: undo, holds and review actions are removed. The log of each profile moves from the ingest folder to the app's container (CLERK-004-R30). | Owner: keep it simple and fast with thousands of entries. | ext237 |
