# CLERK-007-FEATURE: Filing categories

Each profile has one flat list of filing categories. The checked categories are the folders that the model can use.

**Wording:** the app shows categories as **folders** or **folder names**. "Category" is a word of the specs and the code only (owner, 2026-12-23).

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), sections 10 and 12
**Goals:** CLERK-G01

## Goal

The user controls which top-level folders the archive uses. The model reuses the same folders, so related PDFs stay together.

## Digest and open items

**Digest:**
- **Settings > Folders** shows one list with no headings. Each folder has a checkmark.
- The list mirrors the top-level folders of the archive root. A folder added, renamed, or deleted in Finder changes the list (owner, 2026-12-23).
- A new profile starts with 15 checked starter categories.
- The app creates the folder of a category when the first PDF uses it.
- The user can add, rename, remove, check, and uncheck categories.
- The model can use only checked categories. It can create a new category, which is checked at once.
- The app matches name variants, such as `Banks` and `Bank Documents`, to the existing category `Bank`.
- Unchecking or removing a category never moves the PDFs in its folder.
- Renaming a category renames its folder and changes the target of its rules.
- Each name must be safe and generic, and must not be a reserved folder name.
- Removing a category suspends its rules. The app adds folders that it finds in the archive root, and keeps the choices of the user.
- No rename or removal occurs during a run or an undo.

None.

## Scope

**Included:**

- The category list of each profile, and the Filing Categories page.
- The starter categories.
- New categories from the model, and folders that the app finds in the archive root.
- The effect of a rename or a removal on the folder and on the learned rules.

**Not included:**

- The folder layout and linked profiles. Reason: CLERK-001.
- The classification request. Reason: CLERK-003.
- The learned rules. Reason: CLERK-008.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| User | Add, rename, remove, check, and uncheck categories. | Use a reserved folder name as a category. |
| Model | Select a checked category, or propose a new one. | Select an unchecked or removed category. |
| App | Create folders, and add categories that it finds. | Move PDFs when a category is unchecked or removed. |

## Data

**Entity:** `category` (new, one list for each profile; a linked profile uses the list of its source)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `id` | UUID | Yes | Unique. | Internal |
| `profile_id` | UUID | Yes | The owner profile. | Internal |
| `name` | text | Yes | 1 to 60 characters. One safe path component. Unique in the profile, ignoring case. | Internal |
| `checked` | Boolean | Yes | Default true. | Internal |
| `removed` | Boolean | Yes | Default false. | Internal |
| `source` | enumeration | Yes | `starter`, `user`, `model`, or `found`. | Internal |

**States:**

| State | Event | Next state | Who |
| --- | --- | --- | --- |
| Checked | The user removes the checkmark. | Unchecked | User |
| Unchecked | The user adds the checkmark. | Checked | User |
| Checked or Unchecked | The user removes the category. | Removed | User |

## Requirements

**CLERK-007-R01** The **Settings > Folders** page must show the categories of the profile in one list with no headings, each with a checkmark.

**CLERK-007-R02** When the user creates a profile, the app must add the 20 starter categories, all checked.
**Why:** Spec section 10, item 2. The owner accepted the list.

- Banks, Credit Cards, Taxes, Investments and Retirement, Water, Electricity, Gas, and Internet and Phone.
- Housing, Insurance, Medical and Dental, Vehicles, Employment and Benefits, Receipts and Warranties, and Legal and Personal Records.

**CLERK-007-R03** The app must create the folder of a category in the archive root when the first PDF uses the category.

**CLERK-007-R04** If a folder with the name of the category exists, ignoring case, then the app must use that folder.

**CLERK-007-R05** The app must send only the checked categories to the classifier.

**CLERK-007-R06** The app must tell the model to use an existing category when it covers the document, also when the words differ.

- Example: a PDF from "National Grid" goes to `Electricity`, not to a new `National Grid` folder.

**CLERK-007-R07** If a result names an unchecked or removed category, then the app must report `invalid_result`.

**CLERK-007-R08** When the user unchecks or removes a category, the app must keep its folder and each PDF in it.

**CLERK-007-R09** When a result proposes a new category, the app must first compare the name with each existing name, ignoring case.

**CLERK-007-R28** When the app compares category names, the app must also ignore spaces, hyphens, underscores, and a final "s" on each word.
**Why:** Owner, 2026-12-20: "we don't want 'bank', 'banks', 'bank-documents'".

**CLERK-007-R29** When the app compares category names, the app must also ignore each filler word: `document`, `documents`, `docs`, `files`, `papers`, and `records`.
**Why:** Owner, 2026-12-20, as for R28.

- If a name has only filler words, the app compares the full name.
- Examples: `banks`, `Bank Documents`, and `bank-docs` match `Bank`. `Bank Statements` does not match `Bank`.

**CLERK-007-R10** If the compare finds a checked category, then the app must use that category, with its stored spelling.

**CLERK-007-R23** If the compare finds an unchecked or removed category, then the app must report `invalid_result`.

**CLERK-007-R11** When the app accepts a new category, the app must add it to the list at once, checked.

**CLERK-007-R12** [security] If a category name is not one safe path component, or has more than 60 characters, then the app must not accept it.
**Why:** The limit of `category` in CLERK-003. A short name stays readable in Finder.

- Not safe: a slash, a colon, a leading dot, a control character, or the names `.` and `..`.

**CLERK-007-R13** [security] If a new category name has a run of 6 or more digits, or a money amount, then the app must refuse it.
**Why:** A category name must be generic. The same limit applies to log reasons in CLERK-004-R32.

**CLERK-007-R14** [security] The app must never accept a reserved folder name as a category, ignoring case.

- Reserved: `Possible Duplicates`, `password-protected`, and `needs-review`.

**CLERK-007-R15** When the user adds or renames a category, the app must apply the name checks, and show the reason for a refusal.

**CLERK-007-R24** [retired] When the user adds a name that matches a removed category, the app must restore that category, checked, and make its suspended rules active.

**CLERK-007-R16** When the user renames a category, the app must rename its folder in each archive root that uses the list.

- The app updates the index paths. The rules keep their target category (CLERK-008-R20).
- A change of case only, such as `water` to `Water`, renames the folder in place.

**CLERK-007-R25** If a folder rename fails, then the app must undo the renames that it made, keep the old name, and show the reason.

**CLERK-007-R17** [security] If a different folder with the new name exists, then the app must refuse the rename and move no file.

**CLERK-007-R18** [retired, see R33] When the user removes a category, the app must suspend its learned rules, and hide the category from the list.

- The user assigns a new category in Sorting Rules (CLERK-008-R22).

**CLERK-007-R19** When a run starts, or the user opens Filing Categories, the app must add each new top-level folder as a checked category.

**CLERK-007-R26** If a found folder fails R12 or R14, then the app must not add it, and must not index its PDFs.

**CLERK-007-R20** When the app scans the archive root again, the app must keep the unchecked and removed state of each category.

**CLERK-007-R21** While an undo, or a run of a profile that uses the list, is in progress, the app must block a rename or removal.

**CLERK-007-R30** The category list of a profile must hold one category for each top-level folder of its archive root that passes R12 and R14, and no other category.
**Why:** Owner, 2026-12-23: "new folders added to the archive location are automatically added to the list, someone may choose to do this using finder rather than the app, so we need to keep them in sync." The owner chose "mirror Finder exactly".

- A category whose folder is gone leaves the list. A folder renamed in Finder is a new category, checked.
- A category keeps its checkmark while its folder exists, matched by name, ignoring case.

**CLERK-007-R31** The first time the app looks at an archive root, if the archive root has no folder that passes R12 and R14, then the app must make a folder for each category of the list. Otherwise the categories with no folder leave the list.
**Why:** With R30, the starter categories (R02) need folders, but an archive that already has folders keeps only its own.

**CLERK-007-R32** When the user adds a folder name, the app must make the folder in the archive root at once.

**CLERK-007-R33** When the user removes a folder name, the app must move the folder to the Trash only if it holds no file, and otherwise refuse with "<name> has files. Move them in Finder first, or uncheck it so that no new PDF goes there."
**Why:** R08: the app never moves PDFs for a removal. With R30, a folder that stays would come back to the list.

**CLERK-007-R34** While the Folders page is open, the app must look at the folders again at least every 2 seconds. A run must look at them again before each PDF.

**CLERK-007-R22** The app must let the user reach each category and each action with the keyboard only, with a VoiceOver label.
**Why:** Quality target CLERK-N04.

**CLERK-007-R27** [retired] The category choices of Keep and File (CLERK-009) and of each rule must offer only checked categories.

**CLERK-007-R39** [data loss] When the ingest folder is inside the archive root, the app must not list it as a folder, and must not file a PDF into it.
**Why:** Owner, 2026-12-25: "never sort files into it's own injest, or they just process over and over again".

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | The feature keeps 22 requirements. | The name checks are separate requirements so that each has a test. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Data section, R02, R12, R15 to R19, and R21. Added R23 to R27. The feature keeps 27 requirements. | Clarity check. |
| 2026-12-20 | Necessity review. Retired CLERK-007-R24 and R27. Removed the Removed-to-Checked row from the States table. The feature keeps 25 active requirements. | Adopted framework rules. No owner sentence asks to restore a removed category when the user adds its name again, so the developer decides. The category choices of Keep and File and of the rules belong to CLERK-009 and CLERK-008. Owner approval: pending. |
| 2026-12-23 | Added CLERK-007-R30 to R34: the list mirrors the folders of the archive root. The page is **Settings > Folders**. R18 and R24 no longer apply: a removed folder name leaves the list (R33). The rules of a removed category stay a CLERK-008 item. | Owner hand test, 2026-12-23. Owner approval: 2026-12-23. |
| 2026-12-20 | Added CLERK-007-R28 and R29: the name compare also ignores spaces, hyphens, underscores, a final "s", and filler words. The feature keeps 27 active requirements. | Owner request, 2026-12-20. The model alone must not create `Banks` next to `Bank`. Owner approval: 2026-12-20. |
| 2026-12-25 | Added CLERK-007-R39: the ingest folder is never a filing folder. | Owner hand test: the ingest folder was listed on the Folders page. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-001-FEATURE](../CLERK-001-filing-profiles/CLERK-001-FEATURE.md) | Depends on | Gives the profiles, linked settings, and the archive root. |
| [CLERK-003-FEATURE](../CLERK-003-classification/CLERK-003-FEATURE.md) | Related | Sends the categories to the model. |
| [CLERK-005-FEATURE](../CLERK-005-archive-index/CLERK-005-FEATURE.md) | Related | Updates the paths after a rename. |
| [CLERK-008-FEATURE](../CLERK-008-learned-rules/CLERK-008-FEATURE.md) | Related | Changes or suspends the rules of a category. |
