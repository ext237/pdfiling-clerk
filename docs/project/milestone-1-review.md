# Milestone 1 review

**Date:** 2026-12-22. **Reviewer:** Claude (supervisor). **Scope:** all code of milestone 1, with a security pass. 147 tests pass, 0 lint errors, and the app builds signed with the Personal Team.

## Fixed in the review

| Finding | Kind | Fix |
| --- | --- | --- |
| The Ollama client followed HTTP redirects, so a request with document text could leave the loopback address (CLERK-003-R03). | Security | Each request refuses redirects. Test `aRedirectToAnotherHostIsNotFollowed`. |
| Two settings stores (the Settings window and a run) each kept their own copy, so one could overwrite a change the other had saved. | Bug | The store reads the file again before each change. Test `aSecondStoreDoesNotOverwriteTheFirstStoresChange`. |
| Folders added in an archive root, and new categories of the model, were not saved in the settings (CLERK-007-R11, R19). | Bug | `CategorySync` saves found folders when a run starts and when Settings opens, and saves a new category at once. Tests in `CategorySyncTests`. |
| The waiting count was counted once at Start, so PDFs dropped in during a run did not show. | Bug | The count is taken again after each PDF. |
| The folder picker and the remove dialog cleared their target before the completion ran, so a chosen folder or a removal could be lost. | Bug | The target is cleared one turn later. |
| A profile with no model showed " is not available". | Bug | The banner says to choose a model in Settings. |
| The destination check let an existing file get past the folder rules, and compared paths with letter case (CLERK-004 feature review). | Security | Fixed in PR #10. |

## Checked, no change

Settings, state and log files are written with mode 0600, by rename or with `O_NOFOLLOW`. Filenames from the model are cleaned of `/`, `:`, control characters and leading dots, and limited in length. Category names cannot be a path. Scans skip symbolic links and hidden files. The Ollama address must be loopback. The app runs in the App Sandbox with user-selected folders and security-scoped bookmarks. The log removes account numbers and amounts.

## Open, for milestone 2

- CLERK-006-R25: when another run holds the lock, the app shows the banner but does not wait and start again.
- A change saved by another process between the read and the write can still be lost; a file lock around settings writes would close it.
- The `clerk` command is not signed, sandboxed or given the App Group yet (CLERK-011).
- No screen lists the categories yet (CLERK-007 Filing Categories window).
- A Settings change during a run takes effect at the next run.
