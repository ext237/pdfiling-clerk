# CLERK-012-QA: Settings backup and restore

The acceptance tests for export and restore, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- A setup with 2 profiles, changed categories, 5 rules, an Online mode with a test key, and background watching on.
- A second, new user account on the test Mac for the restore.
- Damaged backup files: bad JSON, a missing field, a value out of limits, and format version 99.

## Cases

**CLERK-012-Q01** Export

**Covers:** CLERK-012-R01, CLERK-012-R02, CLERK-012-R03
**Type:** Automated
**Preconditions:** The first setup.

1. Export a backup.

**Expected:** One file is at the selected location. It holds each field of `settings_backup`, and `format_version` is 1. The save panel shows the backup text.

**CLERK-012-Q02** Validation

**Covers:** CLERK-012-R06, CLERK-012-R07, CLERK-012-R08
**Type:** Automated
**Preconditions:** The damaged files.

1. Restore each damaged file.

**Expected:** No setting changes. Each file shows its first error. Version 99 names the version.

**CLERK-012-Q03** Restore in a new setup

**Covers:** CLERK-012-R09, CLERK-012-R11, CLERK-012-R12, CLERK-012-R13
**Type:** Manual
**Preconditions:** The backup from Q01. The new user account.

1. Restore the backup. Confirm.

**Expected:** The confirmation lists what changes. The profiles, the categories, and the rules are restored. Each folder asks for access, and each key is empty. Watching is off, and the hosted service asks for consent again.

**CLERK-012-Q04** Restore blocked during work

**Covers:** CLERK-012-R10
**Type:** Automated UI test
**Preconditions:** A run is in progress.

1. Select Restore Settings Backup.

**Expected:** The action is not available, and the reason shows.

**CLERK-012-Q05** Keyboard and VoiceOver

**Covers:** CLERK-012-R14
**Type:** Manual
**Preconditions:** VoiceOver is on.

1. With the keyboard only, export and restore a backup.

**Expected:** Each action works. VoiceOver reads each label.

**CLERK-012-Q06** Failed export and replace

**Covers:** CLERK-012-R15, CLERK-012-R16, CLERK-012-R17
**Type:** Automated
**Preconditions:** A current setup with profiles A, B, and X. A backup with A and B. Failure injection during the write and during the restore.

1. Export to a full disk.
2. Restore with a failure part way.
3. Restore with no failure.

**Expected:** Step 1 leaves no file, and shows the reason. After step 2, the settings are as before. After step 3, A and B have the IDs of the backup, X is removed, and the archive PDFs of X stay.

**CLERK-012-Q07** Excluded data

**Covers:** CLERK-012-R04, CLERK-012-R05
**Type:** Automated
**Preconditions:** A saved test key, folder bookmarks, accepted consent, and indexed PDFs with a known phrase.

1. Export a backup. Search the file for the key, bookmark data, consent, and the phrase.

**Expected:** The file has none of them.

## Results

One row for each run of each case. Add new rows at the end.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-012-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
