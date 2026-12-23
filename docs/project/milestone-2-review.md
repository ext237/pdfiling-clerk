# Milestone 2 review

**Date:** 2026-12-23
**Scope:** every source change since the milestone 1 review (merge 4afea7b): Start watching, the Folders page and the Finder mirror, model loading and release, the model instructions and answer order, and the hand-test fixes. About 1,200 changed lines in 26 files.

## Checks run

| Check | Result |
| --- | --- |
| `swift test`, all suites | 176 tests pass. |
| `swift test --sanitize=thread` | No data race reported. |
| `swiftlint` | 0 errors. |
| Release build of the app | Builds. Signature verifies. |
| Entitlements | Sandbox, App Group, user-selected folders read-write, app-scope bookmarks, network client. No change from milestone 1. |
| Real model, owner's check text | Filed to the Check folder, twice. |

## Fixed in the review

| Finding | Severity | Fix |
| --- | --- | --- |
| An archive root that exists but cannot be read gave an empty folder list. The mirror then removed every folder name, so unchecked folders came back checked when access returned. | Important | `FolderMirror.readableFolderNames` returns nil on a read error, and the sync changes nothing. Test: `anUnreadableArchiveRootKeepsTheListAndItsCheckmarks`. |
| A case-only rename that failed on its second move left the folder under its hidden temporary name. | Minor | The folder moves back to its old name. |
| A folder action saved the whole profile settings from the copy in memory, so a folder found since the last read could be lost until the next look. | Minor | The action reads the saved settings first. |
| The + and − profile buttons and the folder "…" menu had no tooltip. | Minor, UX | Tooltips added. |
| VoiceOver did not announce a banner when Start turned off. The loading line was read as two items. | Minor, accessibility | The banner is announced. The loading line is one element. |

## Checked, no change

- **Folder names from Finder and from the user** pass the name rules before any file step: no slash, no colon, no leading dot, no control character, no reserved name. So `..` and path tricks are refused, and a folder name cannot add a line to the model input.
- **Remove** only trashes a folder that holds no visible file, and the Trash can restore it.
- **Rename** checks every archive root for a different folder with the new name before it moves anything, and moves back on a failure.
- **Run lock check** tries the real lock, opened without following links.
- **Ollama requests** go only to the checked loopback address, refuse redirects, and send the fixed answer schema unchanged.
- **Model release** waits at most 2 seconds when the app quits.
- **Accessibility:** every icon-only control has a VoiceOver label. Checkboxes say "In use" or "Not used for new PDFs", not only a strikethrough. Esc closes Settings. All actions work from the keyboard.

## Open, for later

- The settings file still has no lock across processes. A change saved by the command-line tool between a read and a write can be lost. This matters once the command-line tool files PDFs (CLERK-011, milestone 3).
- The run lock probe takes the lock for an instant. A run that starts in that instant reports "another run is filing" once.
- A linked profile's archive root is not mirrored; it uses the list of its source.
- A pet's vet bill still goes to "Medical and Dental". Sorting will be revisited with learned rules (milestone 3).
- A credit union account statement goes to "Credit Cards" instead of the bank folder. The statement never says "bank". The owner expects a bank or credit union folder. Revisit with learned rules (milestone 3), without naming document types in the model instructions.
