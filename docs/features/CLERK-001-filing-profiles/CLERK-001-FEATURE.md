# CLERK-001-FEATURE: Filing profiles and folder access

Filing profiles let the user keep separate sets of folders and settings, such as Personal and Work, with folder access that lasts across launches.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), sections 2, 4, 6.1, 10, and 16
**Goals:** CLERK-G01, CLERK-C03

## Goal

The user sets up each filing profile one time, with its own ingest folder and archive root. The app keeps access to these folders after a restart, so filing does not stop because of a lost permission.

## Digest and open items

**Digest:**
- The user creates, renames, enables, disables, and removes filing profiles in Settings.
- Each profile has a name, an ingest folder, and an archive root. The user selects each folder with the folder picker, or drags it from Finder.
- The app keeps folder access with security-scoped bookmarks.
- A profile can link to another profile, and then uses all its settings except its two folders. Links have one level only.
- Two profiles cannot share a folder. No folder of a profile can be in the output of a profile with separate folders.
- If the app loses access to a folder, the app skips that profile until the user selects the folder again.

**CLERK-001-O01** [closed] What happens to a linked profile when the user removes the profile that it uses?

**Source:** Author
**Options:** A) The linked profile keeps a copy of the settings and stops the link. B) The app does not allow the removal until no profile links to it.
**Recommendation:** A, because the user keeps working settings and the removal is not blocked.
**Decision:** A. Decided by ext237.

**CLERK-001-O02** [closed] How does the command-line tool get access to the folders of the profiles while the app is closed?

**Source:** Clarity check
**Options:** None.
**Recommendation:** None.
**Decision:** The command-line tool and the background job use the same folder access as the app. No other decision is necessary. Decided by ext237.

## Scope

**Included:**

- Create, rename, enable, disable, link, and remove filing profiles.
- Select and change the ingest folder and the archive root of each profile.
- Keep folder access across launches with security-scoped bookmarks.
- The **Use the same settings as** link between profiles.
- The folder rule between profiles.
- The starting settings of a new profile.
- Store the profiles where the command-line tool can read them.

**Not included:**

- Intake scans and the exclusion of folders during a scan. Reason: CLERK-004 owns the filing workflow. CLERK-004 uses the folder ownership that this feature records.
- The contents of each setting, such as the model and the categories. Reason: CLERK-003, CLERK-007, and CLERK-008 own them.
- The background watch checkbox and the background job. Reason: CLERK-011 owns them.
- Profile changes during an undo. Reason: CLERK-009 owns the undo lock.
- Export and restore of profiles. Reason: CLERK-012 owns the settings backup.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Create, rename, enable, disable, link, and remove profiles. Select folders with the folder picker or by drag and drop. | Give a folder to the app by typing a path. |
| Command-line tool | Read the profiles and open their folders. | Change a profile, or save a bookmark. |

## Data

**Entity:** `filing_profile` (new)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `profile_id` | UUID | Yes | Unique. Never changes. | Internal |
| `name` | text | Yes | 1 to 40 characters after spaces are removed at the start and the end. Unique among profiles, ignoring case. | Personal |
| `ingest_folder` | security-scoped bookmark | Yes | One folder. | Personal |
| `ingest_folder_path` | text | Yes | The resolved path, for display and for the backup. | Personal |
| `ingest_access` | enumeration | Yes | `ready` or `needs_folder_access`. | Internal |
| `archive_root` | security-scoped bookmark | Yes | One folder. | Personal |
| `archive_root_path` | text | Yes | The resolved path, for display and for the backup. | Personal |
| `archive_access` | enumeration | Yes | `ready` or `needs_folder_access`. | Internal |
| `enabled` | Boolean | Yes | Default true. | Internal |
| `linked_profile_id` | UUID | No | The ID of another profile that has no `linked_profile_id`. | Internal |
| `own_settings` | settings record | Yes | The settings of the profile. The app ignores them while `linked_profile_id` has a value. | Internal |

**States:**

| State | Event | Next state | Who |
| --- | --- | --- | --- |
| `enabled` true | The user disables the profile. | `enabled` false | User |
| `enabled` false | The user enables the profile. The app resolves its bookmarks. | `enabled` true | User |
| `ingest_access` or `archive_access` `ready` | The app cannot resolve or open the folder, or the folder is in the Trash or on a volume that is not mounted. | `needs_folder_access` | App |
| `ingest_access` or `archive_access` `needs_folder_access` | The user selects the folder again. | `ready` | User |

## Requirements

**CLERK-001-R01** The app must let the user create, rename, enable, disable, and remove filing profiles in Settings.

**CLERK-001-R02** When the user saves a new profile, the app must require a name, an ingest folder, an archive root, and a Sort with choice, and a model when the choice is the Ollama model.

- The + button shows the Settings page with these values empty, in place of a separate window. Nothing is saved until Add Profile, and closing Settings drops the new profile.
- While a profile is made, the bar at the bottom of the window shows Cancel and Add Profile in place of Done, with one line that names what is missing. Add Profile stays off until nothing is missing. The new profile stays while other Settings pages are shown.
- Each folder row says what the folder is for. The name and the Ollama address are saved when the user leaves the field, shows another profile or page, or closes Settings.

**CLERK-001-R03** The app must limit `name` to 1 to 40 characters, unique among profiles, ignoring case.
**Why:** The name shows in Settings, the Recent Activity list, and the Filing Log, where a long name does not fit. Author default.

- Example: "Personal" and "personal" cannot both exist.
- Example: " Work " is saved as "Work".

**CLERK-001-R04** [security] The app must accept a folder only from the folder picker, or by drag and drop from Finder.
**Why:** The App Sandbox gives access only to folders that the user selects (CLERK-C03). The owner allowed drag and drop on 2026-12-19.

**CLERK-001-R05** [security] When the user selects a folder, the app must store a security-scoped bookmark and the resolved path of that folder.

**CLERK-001-R06** When the app opens, and when the user enables a profile, the app must resolve the bookmarks of that profile.

**CLERK-001-R07** [security] If the app cannot resolve a bookmark or open its folder, then the app must set that folder to `needs_folder_access`.

**CLERK-001-R08** If a bookmark is stale but resolves, then the app must create a new bookmark for the same folder and save the new bookmark.

**CLERK-001-R09** The app must accept an ingest folder and an archive root of one profile that are separate, nested, or the same folder.

- Example: ingest folder `PDFs`, archive root `PDFs`. The app saves the profile.

**CLERK-001-R10** [retired] [security] If the folders of a profile match a Blocked row of the Folder layout table, then the app must not save the profile.

**CLERK-001-R36** [security] If a folder of a profile meets one of these conditions, then the app must not save the profile:

- The ingest folder is the ingest folder of another profile.
- The archive root is the archive root of another profile.
- A folder is the archive root of another profile with separate folders, or is inside that archive root. The same applies with the two profiles changed.

The app compares the folder paths after it resolves symbolic links and firmlinks, ignoring case.
**Why:** Spec section 4.3, items 5 to 7. The app files each PDF with one profile, and a profile must not take PDFs from the output of another profile.

- Example: profile A has archive root `PDFs/Archive`. Profile B with ingest folder `PDFs/Archive/Banks` does not save.

**CLERK-001-R11** When the app blocks a save, the app must show the rule and name the other profile.

- Example: "The archive root is inside the archive root of Personal. Choose another folder."

**CLERK-001-R12** The app must give each profile a **Use the same settings as** switch, with a list of the other profiles that have no link.

**CLERK-001-R13** While the switch is on, the app must use the shared settings of the selected profile.

- Shared setting: the classification mode and the model.
- Shared setting: the categories, the learned rules, and the name lists.
- Shared setting: the page and OCR settings, and the background watch setting.

**CLERK-001-R14** When the user changes a setting of a profile, each profile linked to it must use the changed setting at once. A PDF in progress must finish with the old setting.
**Why:** Spec section 4.2 says that a linked profile gets a change at once. A change in the middle of a PDF can give a mixed result.

**CLERK-001-R15** The app must not let the user link a profile to a profile that has a link.

**CLERK-001-R16** When the user removes a profile, the app must ask for confirmation, and must not change, move, or delete a file in its folders.

**CLERK-001-R17** The app must store the profiles in a location that the command-line tool can read while the app is closed.
**Why:** The command-line tool uses the settings of the app (spec section 6.4). The tool uses the same folder access as the app (CLERK-001-O02).

**CLERK-001-R18** The app must let the user reach each profile control with the keyboard only.
**Why:** Quality target CLERK-N04.

**CLERK-001-R19** [security] While a folder is `needs_folder_access`, the app must skip its profile, and show the failed folder with a **Choose Folder** action.

- Example: the external drive of the archive root is not connected. The profile shows "The archive root is not available. Connect the drive or choose the folder again."

**CLERK-001-R20** The app must give each profile control a VoiceOver label.
**Why:** Quality target CLERK-N04.

**CLERK-001-R21** When the user removes a linked-to profile, the app must copy its settings into each linked profile, then turn off each link.

- Example: "Work" links to "Personal". The user removes "Personal". "Work" keeps the same settings, and its switch is off.

**CLERK-001-R22** [retired] When the user changes a folder of an existing profile, the app must apply CLERK-001-R04, CLERK-001-R05, and CLERK-001-R10 before it saves.

**CLERK-001-R23** If the command-line tool finds a stale bookmark, then the command-line tool must use the resolved folder and must not save a new bookmark.

**CLERK-001-R24** The app must not let the user link a profile that other profiles link to.

- Example: "Work" links to "Personal". "Personal" cannot link to "Taxes".

**CLERK-001-R25** [security] If a stored link is not valid, then the app must turn off that link and show a message.

- Not valid: a link to a missing profile.
- Not valid: a link to a linked profile.
- Not valid: a link that is part of a loop.

**CLERK-001-R26** While processing is on, when the user changes, disables, or removes a profile, the app must first finish the current PDF.

**CLERK-001-R27** When the user turns off the **Use the same settings as** switch, the profile must keep a copy of the settings that it used.

**CLERK-001-R28** When the user saves a new profile with no link, the app must give it the defaults and the starter categories.
**Why:** Spec section 16 gives the defaults. Spec section 10 gives the 15 starter categories.

**CLERK-001-R29** [security] If a resolved folder is in the Trash or on an unmounted volume, then the app must set it to `needs_folder_access`.
**Why:** A bookmark follows a folder through a rename or a move, also into the Trash. The app must not file PDFs into the Trash.

**CLERK-001-R30** If the app cannot create a bookmark for a selected folder, then the app must not save the folder, and must show the reason.

**CLERK-001-R31** If the app cannot write the profile store, then the app must keep the last saved profiles and show the error.

**CLERK-001-R32** [security] When the engine starts each PDF, the app must first verify the access to both folders of the profile.
**Why:** Access can end during a run, for example when the user disconnects a drive. CLERK-001-R07 applies when the access fails.

**CLERK-001-R33** [retired] [security] The app must compare folder paths after it resolves symbolic links and firmlinks, ignoring case.
**Why:** The macOS file system ignores case by default, and one folder can have more than one path.

**CLERK-001-R34** Where profiles are linked, each profile must create a category folder in its own archive root at its first PDF in that category.

**CLERK-001-R35** [retired] When the user removes a profile, the app must remove its index entries, and must keep its log file and its Recent Activity rows.

**CLERK-001-R36** The profile settings must show a **Rename files** checkbox (CLERK-004-R38), with an example of the new filename below it.

- Text: "Rename files" and "Example: 2021-03-31 - Citizens Bank - Statement.pdf". With the box unchecked: "Files keep their names, such as scan 3.pdf."
- A linked profile uses the setting of the profile it is linked to.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | Added CLERK-001-R21 for open item CLERK-001-O01. | Owner decision. |
| 2026-12-19 | Fixed the 18 findings of the clarity check. Added the Folder layout table, CLERK-001-R22 to CLERK-001-R35, and open item CLERK-001-O02. Changed R03, R04, R06, R07, R10, R11, R13, R14, R19, and the Data section. | Clarity check. Owner decision on drag and drop. |
| 2026-12-19 | Closed open item CLERK-001-O02. | Owner decision. |
| 2026-12-19 | The feature keeps 35 requirements. | The profile rules, the link rules, and the folder access rules depend on each other. A split would put rules for one entity in two features. |
| 2026-12-20 | Necessity review. Replaced the Folder layout table with CLERK-001-R36. Retired CLERK-001-R10, R22, R33, and R35. Removed a Folder layout row that the owner did not approve. | Adopted framework rules. Write one rule sentence in place of a table of cases. Each requirement needs an owner sentence, a security control, or a data-loss risk. R36 also covers R22 and R33. The index feature (CLERK-005) owns index entries (R35). Owner approval: pending. |
| 2026-12-23 | Added CLERK-001-R36, the Rename files checkbox. | Owner request. |
| 2026-12-24 | R02: a new profile also needs a Sort with choice and a model, and is made in the Settings page. | Owner: a profile with no model gave an error, and the separate window repeated the folder choices. |
| 2026-12-25 | R02: Cancel and Add Profile in the bottom bar with the missing values; the new profile survives other pages; folder hints; the name and address save without Return. | Owner hand test: typing a name and clicking Done saved nothing, and the buttons were out of sight. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [PROJECT.md](../../project/PROJECT.md) | Related | The project goals, constraints, glossary terms, and the assumption about the background job. |
