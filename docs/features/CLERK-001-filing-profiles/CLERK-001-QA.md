# CLERK-001-QA: Filing profiles and folder access

The acceptance tests that show that filing profiles and folder access work, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- One local user on the test Mac, with macOS 15 or later.
- Test folders: `~/ClerkTest/PDFs`, `~/ClerkTest/Work/Inbox`, `~/ClerkTest/Work/Archive`, and an external test drive with `Archive2`.
- Synthetic PDFs only. No real family documents.
- A fresh app install with no profiles, unless a case says otherwise.
- Cases that change a setting use a setting that the app has at test time. When CLERK-003 is not built, use a test setting that the test build adds.

## Cases

**CLERK-001-Q01** Create, rename, disable, and remove a profile

**Covers:** CLERK-001-R01, CLERK-001-R02, CLERK-001-R16
**Type:** Automated UI test
**Preconditions:** No profiles exist. `~/ClerkTest/PDFs` contains one PDF.

1. Create a profile with no name and no folders. Try to save.
2. Enter "Personal", select `~/ClerkTest/PDFs` as both folders, and save.
3. Rename the profile to "Home". Disable it. Enable it.
4. Select **Remove**, then **Cancel**.
5. Select **Remove**, then confirm.

**Expected:** Step 1 does not save, and names the three missing values. Steps 2 and 3 save. After step 4, the profile exists. After step 5, the profile is gone. The PDF and its folder are unchanged.

**CLERK-001-Q02** Name limits

**Covers:** CLERK-001-R03
**Type:** Automated
**Preconditions:** A profile named "Personal" exists.

1. Save a profile named "personal".
2. Save a profile with a 41-character name.
3. Save a profile named " Work ".
4. Save a profile with a 40-character name.

**Expected:** Steps 1 and 2 do not save, and give the reason. Step 3 saves the name "Work". Step 4 saves.

**CLERK-001-Q03** Picker and drag and drop

**Covers:** CLERK-001-R04, CLERK-001-R05
**Type:** Manual
**Preconditions:** No profiles.

1. Select the ingest folder with the folder picker.
2. Drag `~/ClerkTest/Work/Archive` from Finder onto the archive root field.
3. Try to type a path into a folder field.

**Expected:** Steps 1 and 2 set the folders, and the fields show the paths. Step 3 is not possible.

**CLERK-001-Q04** Folder access after a restart and after enable

**Covers:** CLERK-001-R06
**Type:** Manual
**Preconditions:** Profiles "Work" (enabled) and "Old" (disabled).

1. Quit the app. Open the app again.
2. Enable "Old".

**Expected:** After step 1, "Work" is ready, and the app asks for no folder permission. After step 2, "Old" is ready.

**CLERK-001-Q05** Lost folder access and recovery

**Covers:** CLERK-001-R07, CLERK-001-R19, CLERK-001-R29
**Type:** Manual
**Preconditions:** Profile "Work2" uses `Archive2` on the external drive. Profile "Work" is ready.

1. Disconnect the external drive. Start processing.
2. Quit the app. Move `~/ClerkTest/Work/Inbox` to the Trash. Open the app.
3. For each profile, select **Choose Folder**, and select a valid folder.

**Expected:** After step 1, "Work2" shows that the archive root is not available, and processing skips it. After step 2, "Work" shows that the ingest folder is not available, and no PDF goes to the Trash. After step 3, both profiles are ready.

**CLERK-001-Q06** Rename in Finder keeps access

**Covers:** CLERK-001-R08
**Type:** Manual
**Preconditions:** Profile "Work" is ready.

1. Quit the app. Rename `~/ClerkTest/Work/Inbox` to `Inbox2` in Finder.
2. Open the app.

**Expected:** "Work" is ready. The ingest folder path shows `Inbox2`. The app saved a new bookmark.

**CLERK-001-Q07** Folder combinations in one profile

**Covers:** CLERK-001-R09
**Type:** Automated
**Preconditions:** No profiles.

1. Save a profile with separate folders.
2. Save a second profile with its archive root inside its ingest folder, in another test folder.
3. Save a third profile with the same folder for both, in another test folder.

**Expected:** The app saves each profile.

**CLERK-001-Q08** Folders shared between profiles

**Covers:** CLERK-001-R11, CLERK-001-R36
**Type:** Automated
**Preconditions:** Profile A: ingest `~/ClerkTest/A/In`, archive `~/ClerkTest/A/Out`.

1. Save profile B with ingest folder `~/clerktest/a/in`, in different case.
2. Save profile B with archive root `~/ClerkTest/A/Out`.
3. Save profile B with ingest folder `~/ClerkTest/A/Out/Banks`.
4. Save profile B with ingest folder `~/ClerkTest/A/In/B` and archive root `~/ClerkTest/A/In/B/Out`.
5. Change the archive root of A to `~/ClerkTest/A/In/Out2`.

**Expected:** Steps 1, 2, and 3 do not save. Each shows the rule and names A. Step 4 saves, because a nested profile inside the ingest folder of A is allowed. Step 5 saves, because the archive root is inside the ingest folder of A itself.

**CLERK-001-Q09** Link settings

**Covers:** CLERK-001-R12, CLERK-001-R13, CLERK-001-R14, CLERK-001-R15, CLERK-001-R24
**Type:** Automated
**Preconditions:** Profiles "Personal", "Work", and "Taxes", with their own folders.

1. Link "Work" to "Personal".
2. Change a shared setting of "Personal" while "Work" processes a PDF.
3. Open the link list of "Taxes". Open the link list of "Personal".

**Expected:** After step 1, "Work" uses each setting of CLERK-001-R13 from "Personal", and keeps its folders. In step 2, the PDF in progress finishes with the old setting, and the next PDF uses the new setting. In step 3, the list of "Taxes" shows "Personal" and not "Work". "Personal" cannot link.

**CLERK-001-Q10** Turn off a link, and remove a linked-to profile

**Covers:** CLERK-001-R21, CLERK-001-R27
**Type:** Automated
**Preconditions:** "Work" and "Taxes" link to "Personal". "Personal" uses a test setting value of 5.

1. Turn off the switch of "Taxes".
2. Remove "Personal", and confirm.

**Expected:** After step 1, "Taxes" keeps the value 5, and its switch is off. After step 2, "Work" keeps the value 5, and its switch is off.

**CLERK-001-Q11** Stored links with errors

**Covers:** CLERK-001-R25
**Type:** Automated (unit test with prepared profile data)
**Preconditions:** Stored data with a link to a missing profile, a link to a linked profile, and a loop of two profiles.

1. Load the profiles.

**Expected:** The app turns off each bad link, and shows one message for each. The app does not stop.

**CLERK-001-Q12** Changes during processing

**Covers:** CLERK-001-R26, CLERK-001-R32
**Type:** Automated
**Preconditions:** Profile "Work" processes a queue of 3 PDFs.

1. While the first PDF is in progress, change the ingest folder of "Work".
2. Repeat with disable, and with remove.
3. Remove the access to the archive root of "Work" before the second PDF.

**Expected:** In steps 1 and 2, the first PDF finishes before the change. In step 3, the engine does not start the second PDF, and the archive root shows `needs_folder_access`.

**CLERK-001-Q13** Starting settings and category folders

**Covers:** CLERK-001-R28, CLERK-001-R34
**Type:** Automated
**Preconditions:** No profiles.

1. Save profile "Personal" with no link.
2. Save profile "Work" linked to "Personal". File one test PDF in category Banks with each profile.

**Expected:** "Personal" has the defaults of spec section 16 and the 15 starter categories. Each profile has a `Banks` folder in its own archive root.

**CLERK-001-Q14** Bookmark and store errors

**Covers:** CLERK-001-R30, CLERK-001-R31
**Type:** Automated (unit test with failure injection)
**Preconditions:** One profile exists.

1. Make bookmark creation fail, and select a folder.
2. Make the profile store fail to write, and rename the profile.

**Expected:** Step 1 does not save the folder, and shows the reason. After step 2, the saved name is the old name, and the app shows the error.

**CLERK-001-Q15** Command-line tool and profiles

**Covers:** CLERK-001-R17, CLERK-001-R23
**Type:** Automated
**Preconditions:** Profile "Work" is ready. Its ingest folder bookmark is stale. The app is closed.

1. Run a manual command-line run on a test PDF.
2. Compare the stored profile data before and after.

**Expected:** The command-line tool opens the ingest folder and processes the PDF. The stored profile data is the same before and after.

**CLERK-001-Q16** [retired] Remove a profile with history

**Covers:** CLERK-001-R35
**Type:** Automated
**Preconditions:** Profile "Work" filed 2 PDFs.

1. Remove "Work", and confirm.

**Expected:** The index has no entries for "Work". Its log file is still in its ingest folder. Recent Activity still shows its 2 rows.

**CLERK-001-Q17** Keyboard and VoiceOver

**Covers:** CLERK-001-R18, CLERK-001-R20
**Type:** Manual, and the accessibility audit in the UI tests
**Preconditions:** Settings is open at the profiles page.

1. With the keyboard only, create a profile and select both folders.
2. With VoiceOver on, move through each control.

**Expected:** Each step works with the keyboard only. VoiceOver reads a label for each control. The accessibility audit reports no issues.

## Results

One row for each run of each case. Add new rows at the end. The `definition-of-done` skill explains the cleanup and the reviews.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-001-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
