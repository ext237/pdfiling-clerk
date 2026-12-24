# CLERK-004-FEATURE: Filing engine, log, and crash recovery

The filing engine finds PDFs in the ingest folders, files each PDF safely with a consistent name, logs each decision, and recovers after an interruption.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), sections 4.3, 5.1, 7, 11, 12, and 19
**Goals:** CLERK-G01, CLERK-G03, CLERK-C05

## Goal

Each PDF moves from an ingest folder to the correct category with a consistent name, or to a reserved folder with a clear reason. No PDF is lost or overwritten, also when the Mac stops during a move.

## Digest and open items

**Digest:**
- The engine scans each enabled ingest folder, and skips archive folders, reserved folders, and the folders of other profiles.
- The engine processes one PDF at a time, oldest first, after the copy into the folder is complete.
- Order of steps: duplicate check, password check, text, classification, filing.
- PDFs that need a person go to `Possible Duplicates`, `Password Protected`, or `Needs Review`.
- Each filed PDF gets the name `YYYY-MM-DD - Entity - Document Type.pdf`, or a shorter date.
- Each move has an intent record, a staged copy, and a verified publish before the source is removed.
- After a restart, the engine reconciles each interrupted move.
- A file error keeps the source, logs `error`, and skips the PDF for the rest of the run.
- A run is Start in the app, a manual command-line run, or a scheduled check. The engine works the same in each.

None.

## Scope

**Included:**

- Intake scans, the queue, and the order of steps.
- Routing to categories and reserved folders.
- Filenames, path checks, and collisions.
- The log file and crash recovery.

**Not included:**

- Duplicate detection. Reason: CLERK-005 owns the index.
- Text and OCR. Reason: CLERK-002.
- The classification result. Reason: CLERK-003 and CLERK-008.
- Category names. Reason: CLERK-007.
- Start, Pause, and Recent Activity. Reason: CLERK-006.
- Holds and review actions. Reason: CLERK-009.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Drop PDFs into an ingest folder. Add an old subfolder of a shared root to the queue. | Edit the log in the app. |
| Filing engine | Read, stage, move, and log PDFs in the selected folders. | Overwrite a file, or write outside the folders of the profile. |

## Data

**Entity:** `log_record` (new, one JSON line in `pdf-sort-log.jsonl`)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `operation_id` | UUID | Yes | One for each operation. | Internal |
| `timestamp` | date and time | Yes | ISO 8601 with time zone. | Internal |
| `record_type` | enumeration | Yes | `intent`, `staged`, or `result`. | Internal |
| `source_path` | text | Yes | The path in the ingest folder. | Personal |
| `source_fingerprint` | text | Yes | SHA-256 of the source. | Internal |
| `staged_fingerprint` | text | No | SHA-256 of the staged copy, in the `staged` record. | Internal |
| `planned_destination` | text | No | The planned path. | Personal |
| `final_destination` | text | No | The actual path. | Personal |
| `outcome` | enumeration | No | `filed`, `possible_duplicate`, `password_protected`, `needs_review`, `error`, or `undone`. | Internal |
| `reason` | text | No | One sentence. | Personal |
| `folder_created` | Boolean | No | True when the operation created a folder. | Internal |
| `provider_and_model` | text | No | For a filing by a model. | Internal |
| `rule_id` | text | No | For a Local Rules filing. | Internal |
| `duplicate_of` | text | No | The archive path of the matching PDF. | Personal |
| `tags_written` | Boolean | No | False when CLERK-005 did not write tags. | Internal |

**States:**

| State | Event | Next state | Who |
| --- | --- | --- | --- |
| Queued | The engine writes the intent record. | Intent | Engine |
| Intent | The engine writes and verifies the staged copy, and writes the `staged` record. | Staged | Engine |
| Staged | The engine publishes the copy with no overwrite. | Published | Engine |
| Published | The engine removes the source and writes the result record. | Completed | Engine |
| Intent, Staged, or Published | The app stops before the result record. | Interrupted | System |
| Interrupted | The reconciliation finds a clear state. | Completed, or Queued | Engine |
| Interrupted | The reconciliation finds an unclear state. | Needs review | Engine |

## Requirements

**CLERK-004-R01** When a run starts, and after each PDF, the engine must scan each enabled ingest folder and its subfolders for PDFs.

**CLERK-004-R02** Where the ingest folder and the archive root are the same folder, the engine must scan only the PDFs directly in that folder.
**Why:** Spec section 4.3. Subfolders of a shared root hold filed PDFs.

**CLERK-004-R03** When the user adds a subfolder of a shared root to the queue, the engine must scan that subfolder and its subfolders.

**CLERK-004-R36** Where the ingest folder and the archive root are the same folder, the profile settings must have an **Add Folder to Queue** action.

**CLERK-004-R04** If the user adds a category folder of the profile to the queue, then the app must refuse it and give the reason.

**CLERK-004-R05** [security] While the engine scans, it must skip category folders, reserved folders, and the folders of other profiles.

**CLERK-004-R06** [security] While the engine scans, it must not follow symbolic links or aliases.

**CLERK-004-R07** [retired] The engine must treat a file as a PDF when its name ends in `.pdf`, ignoring case, and its first bytes are `%PDF`.

**CLERK-004-R08** If two profiles contain the same PDF, then the engine must process it one time, with the profile of the deepest ingest folder.

**CLERK-004-R09** [retired] The engine must start a PDF only when its size and modification time stay the same for 3 seconds.
**Why:** A copy into the folder can take time. Author default.

**CLERK-004-R37** The engine must start a PDF only after the copy of the file into the ingest folder is complete.
**Why:** Spec section 5.1, item 6. The developer chooses how the engine finds that the copy is complete.

**CLERK-004-R10** The engine must process one PDF at a time, across all profiles, oldest modification time first.

**CLERK-004-R11** The engine must skip each PDF with a hold, or with an open issue in the Filing Log (CLERK-009).

**CLERK-004-R12** The engine must run these steps in order: password check, text extraction, classification, and filing. The duplicate check was removed on 2026-12-23.

**CLERK-004-R13** The engine must move each PDF to the place in the Routing table below.

| Result | Place |
| --- | --- |
| `password_protected` | `Password Protected` |
| `too_many_ocr_pages`, `insufficient_text`, `unreadable`, or `invalid_result` | `Needs Review` |
| No date, no `entity`, and no `document_type` | `Needs Review` |
| `no_rule_match` or `rule_conflict` | `Needs Review` |
| File error | Stays in place (CLERK-004-R34) |
| Valid result, also with only one or two of the date, `entity` and `document_type` | The category folder |

**CLERK-004-R14** When a PDF goes to a reserved folder, the engine must use the folder in the top ingest folder, and keep the filename, except as CLERK-004-R39 says.

- The engine creates the folder when it is missing. A PDF from a subfolder also goes there.
- A folder with the old name, `needs-review` or `password-protected`, gets the new name when no folder has it yet. The old names stay reserved.

**CLERK-004-R38** Each profile must have a **Rename files** setting, on by default. When it is off, the engine must keep the filename of each filed PDF, and add the next free number when the name is taken.
**Why:** Owner, 2026-12-23: some people do not want their files renamed.

- Example: with the setting off, `scan 3.pdf` is filed as `Banks/scan 3.pdf`, or `Banks/scan 3 (2).pdf` when that name exists.

**CLERK-004-R39** [retired] When a PDF goes to `Possible Duplicates` and the profile renames files, the engine must give it the filename of the archived PDF that it duplicates.
**Why:** Owner, 2026-12-23. The duplicate is the same document, so it gets the same name, with no model request.

- Example: `scan 3.pdf` duplicates `Banks/2021-03-31 - Citizens Bank - Statement.pdf`. It goes to `Possible Duplicates/2021-03-31 - Citizens Bank - Statement.pdf`.

**CLERK-004-R15** When the profile renames files, the engine must name each filed PDF with the precision of its date.

- Example: `2021-03-31 - Citizens Bank - Statement.pdf` for `day`.
- Example: `2021-03 - Citizens Bank - Statement.pdf` for `month`.
- Example: `2021 - City of Dayton - Tax Bill.pdf` for `year`.
- A part the model did not find is left out. A missing date is `Date Unknown`. When the entity and the document type are both missing, the original filename without `.pdf` takes their place.
- Example: `Date Unknown - Menu.pdf`, `2021-03 - Citizens Bank.pdf`, `2021-03-31 - Scan 0042.pdf`.

**CLERK-004-R16** [security] The engine must sanitize each name from the result as one path component.

- Replace `/`, `\`, `:`, and control characters with `-`.
- Remove dots at the start of a name.
- Keep the full filename at 255 bytes or less. Shorten the entity and the document type. Keep the date, the suffix, and `.pdf`.
- Apply the rule of CLERK-004-R32 to the entity and the document type.
- An entity or a document type that is empty after these steps counts as missing (CLERK-004-R15).

**CLERK-004-R17** [security] When the engine plans a move, it must verify that the resolved destination is in an allowed folder.

- Allowed: a category folder directly below the archive root of the profile.
- Allowed: a reserved folder in the top ingest folder of the profile.

**CLERK-004-R18** [security] The engine must never overwrite a file.

**CLERK-004-R33** [security] If a resolved destination is in a folder of another profile, then the engine must not move the PDF.

**CLERK-004-R19** If the destination name exists, then the engine must add a numeric suffix to the new name.

- Example: `2021-03-31 - Citizens Bank - Statement (2).pdf`.

**CLERK-004-R20** When the engine creates a category folder, the engine must exclude it from intake scans before it moves a PDF into it.

**CLERK-004-R21** When the engine is about to change a file, it must first write and flush an intent record with the source fingerprint.

**CLERK-004-R22** The engine must write a staged copy in the destination folder, verify it, write the `staged` record, then publish it with no overwrite.

- A copy is verified when it opens, has the page count of the source, and its SHA-256 is `staged_fingerprint`.
- With no tags, `staged_fingerprint` is the source fingerprint.

**CLERK-004-R23** The engine must remove the source only after the published copy is verified and saved to disk.
**Why:** Constraint CLERK-C05.

**CLERK-004-R24** When the move is complete, the engine must write a result record with the same `operation_id` and the actual destination.

**CLERK-004-R25** If the engine cannot write the log, then the engine must stop all file changes and turn processing off.

**CLERK-004-R34** If a file step fails, then the engine must keep the source, remove the staged copy, and log `error` with the reason.

- The engine skips the PDF until the next run.

- Examples: a read error, a permission error, a folder that cannot be created, or a copy that fails verification.

**CLERK-004-R35** If the disk is full, or the app loses access to a folder of the profile, then the engine must turn processing off.

**CLERK-004-R26** When a run starts, before the first scan, the engine must reconcile each interrupted operation with the Recovery table below.

| State found | Action |
| --- | --- |
| Published copy verified, source matches the fingerprint | Remove the source. Write the result. |
| Published copy verified, source missing | Write the result. |
| No published copy, source matches the fingerprint | Remove the staged copy. Queue the source again. |
| Source does not match the fingerprint, or each copy is missing | Keep each file. Put a hold with the reason `recovery` on the source, if it exists. Show the operation as an issue in the Filing Log. |

**CLERK-004-R27** [security] If a file at the source path has another fingerprint, then the engine must not remove it.

**CLERK-004-R28** If the last line of the log is incomplete, then the engine must ignore it, and start each new record on a new line.

**CLERK-004-R29** The engine must let only one process write a log at a time.

**CLERK-004-R30** The engine must keep the log of each profile in the app's container, as `logs/<profile id>.jsonl`, as UTF-8 with one JSON record on each line.
**Why:** Spec section 19.1. Owner, 2026-12-23: no visible log file in the ingest folder. An old `pdf-sort-log.jsonl` in an ingest folder is left as it is.

**CLERK-004-R31** [security] The log must not contain credentials, extracted text, account numbers, or balances.

**CLERK-004-R32** [security] When the engine logs a reason, it must first replace each run of 6 or more digits, and each money amount, with `[removed]`.

- A run can have spaces or dashes between the digits, such as `1234 5678 9012`.
- A money amount is a number with a currency sign or code, such as `$1,204.55` or `1204.55 USD`.
**Why:** The reason comes from a model, and can contain an account number or a balance (spec section 19.1). Dates have fewer than 6 digits in a run.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Data section, R01, R08, R11, R13, R14, R16, R17, R22, R25, R26, R30, and R32. Added R34 to R36. The feature keeps 36 requirements. | Clarity check. |
| 2026-12-19 | The feature keeps 33 requirements. | The scan, the routing, the filenames, and the recovery share one operation record. A split would break the move into two features. |
| 2026-12-23 | R30: the log moves from the ingest folder to the app's container. | Owner: no visible log file. |
| 2026-12-23 | Removed the duplicate check from R12 and R13. Retired R39. | Owner removed the duplicate check. |
| 2026-12-23 | Added CLERK-004-R38 (the Rename files setting) and R39 (a duplicate gets the name of its match). Changed R14 and R15 to match. | Owner request after the duplicate hand test. |
| 2026-12-24 | R13: a PDF goes to `Needs Review` only when the model found no date, no entity and no document type. R14: the reserved folders are `Needs Review` and `Password Protected`. R15 and R16: a missing part is left out of the name. | Owner: menus and other PDFs with no date went to needs-review. |
| 2026-12-20 | Necessity review. Retired CLERK-004-R07 and R09. Added CLERK-004-R37. The feature keeps 35 active requirements. | Adopted framework rules. The PDF file test and the 3-second wait were author choices, so the developer chooses them. R37 keeps the owner rule of spec section 5.1, item 6. The other requirements come from the owner spec or protect against data loss. Owner approval: pending. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-001-FEATURE](../CLERK-001-filing-profiles/CLERK-001-FEATURE.md) | Depends on | Gives the profiles, the folders, and the folder access. |
| [CLERK-003-FEATURE](../CLERK-003-classification/CLERK-003-FEATURE.md) | Depends on | Gives the classification result. |
| [CLERK-005-FEATURE](../CLERK-005-archive-index/CLERK-005-FEATURE.md) | Related | Finds duplicates and writes tags into the staged copy. |
| [CLERK-009-FEATURE](../CLERK-009-review-and-undo/CLERK-009-FEATURE.md) | Related | Owns holds, review, and undo. |
