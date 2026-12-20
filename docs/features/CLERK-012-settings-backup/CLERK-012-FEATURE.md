# CLERK-012-FEATURE: Settings backup and restore

The user exports the settings to one backup file, and restores them on this Mac or on a new setup.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../../app-documentation/PDFiling_Clerk_Spec.md), sections 17 and 21.5
**Goals:** CLERK-G01

## Goal

When the Mac or the app data is lost, the user does not set up the profiles, categories, and rules again by hand. This keeps filing free of manual work (CLERK-G01).

## Digest and open items

**Digest:**
- Settings has **Export Settings Backup** and **Restore Settings Backup**.
- The backup has a version number.
- It holds the profiles and their settings, the folder paths, the categories, the rules, and the name lists.
- It also holds the model selections and the check interval.
- The backup never holds API keys, folder permissions, consent, document text, the index, or the log.
- The app validates a backup, then shows what it replaces. A restore replaces all settings, or changes nothing.
- After a restore, the user chooses the folders, enters the keys, and accepts each hosted-service warning again. Background watching stays off.
- No restore occurs during a run or an undo.

None.

## Scope

**Included:**

- The backup file format and its version.
- Export, validation, and restore.

**Not included:**

- Backup of the archive PDFs or the index. Reason: the user backs up the archive with other tools, and CLERK-005 rebuilds the index.
- Folder authorization. Reason: CLERK-001.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Export a backup, and restore a backup. | Restore during a run or an undo. |

## Data

**Entity:** `settings_backup` (new, a JSON file)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `format_version` | integer | Yes | 1 for this version. | Internal |
| `app_version` | text | Yes | The version that wrote the file. | Internal |
| `profiles` | list | Yes | 1 to 50. IDs, names, folder paths, links, enabled state, text settings, and model settings, with no keys. | Personal |
| `categories` | list | Yes | Up to 500 for each profile. Names, checked state, and removed state. | Internal |
| `rules` | list | Yes | Up to 10,000. The learned rules of CLERK-008. | Personal |
| `name_lists` | list | Yes | The entity names and document types of each profile. | Personal |
| `interval_seconds` | integer | Yes | The check interval of CLERK-011. | Internal |

A backup file must be 10 MB or less. The limits are author limits, far above a family setup.

**States:** None.

## Requirements

**CLERK-012-R01** The Settings window must have an **Export Settings Backup** action and a **Restore Settings Backup** action.

**CLERK-012-R02** When the user exports, the app must write one `settings_backup` file to the location that the user selects.

- The save panel says: "The backup holds your folder paths, category names, and rules. It holds no API keys."

**CLERK-012-R15** If the export fails, then the app must leave no partial file, and show the reason.

**CLERK-012-R03** The backup must hold each field of `settings_backup`.

**CLERK-012-R04** [security] The backup must never hold an API key, a security-scoped bookmark, or a folder permission.

**CLERK-012-R05** [security] The backup must never hold document text, the archive index, the log, or the consent of a hosted service.

**CLERK-012-R06** [security] When the user selects a backup to restore, the app must validate the format version, each field, each limit, and the file size.

- The same rules apply as in Settings, such as CLERK-003-R03 and CLERK-007-R12.

**CLERK-012-R07** If a backup is not valid, then the app must change no setting and show "This backup cannot be restored: [first error]."

**CLERK-012-R08** If the format version is newer than the app supports, then the app must show "This backup is from a newer version of PDFiling Clerk (format [n]). Update the app first."

**CLERK-012-R09** When the backup is valid, the app must show what it will replace, and ask for confirmation.

- Text: "Restore replaces all profiles, categories, and rules. [n] profiles in the backup. [m] current profiles that are not in the backup will be removed."

**CLERK-012-R16** When the user confirms, the app must replace all settings in one step, and keep the profile IDs of the backup.

- A current profile that is not in the backup is removed, as in CLERK-001. Its archive PDFs stay.

**CLERK-012-R17** If the restore fails before it completes, then the app must keep the settings from before the restore.

**CLERK-012-R10** While a run, a pause, or an undo is in progress, the app must not let the user restore a backup.

- A run is Start in the app, a manual command-line run, or a scheduled check.
- Text: "Wait until the current run ends, then restore."

**CLERK-012-R11** When a restore completes, the app must set each folder to `needs_folder_access` (CLERK-001), and ask the user to choose it again.

- The saved path is the start location of the folder picker.
- The app asks for each API key of a selected hosted service.

**CLERK-012-R12** When a restore completes, the app must set each watch checkbox to off, and remove the background job.

**CLERK-012-R13** [security] When a restore completes, the app must set the consent of each hosted service to not accepted.

**CLERK-012-R14** The app must let the user reach each backup action with the keyboard only, with a VoiceOver label.
**Why:** Quality target CLERK-N04.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | Clarity check fixes. Goal changed to CLERK-G01. Changed the Digest, the Data section, R02, R03, and R05 to R11. Added R15 to R17. | Clarity check. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-001-FEATURE](../CLERK-001-filing-profiles/CLERK-001-FEATURE.md) | Depends on | Gives the profiles and folder authorization. |
| [CLERK-007-FEATURE](../CLERK-007-filing-categories/CLERK-007-FEATURE.md) | Depends on | Gives the categories. |
| [CLERK-008-FEATURE](../CLERK-008-learned-rules/CLERK-008-FEATURE.md) | Depends on | Gives the rules. |
| [CLERK-011-FEATURE](../CLERK-011-cli-and-background/CLERK-011-FEATURE.md) | Related | Removes the job after a restore. |
