# Handoff for the next coding agent

Read this file before you code a task. It gives the state of the work on 2026-12-20, and where to code each Ready task. The task maps in `docs/features/*/CLERK-*-TASKS.md` give the status of each task. When this file and a task map do not agree, the task map is correct.

## State

- Milestone 1 builds only the core-path tasks. `docs/project/PROJECT.md`, section **Milestones**, gives the scope. Each milestone 1 task map names its milestone 1 tasks on its **Plan estimate:** line.
- 7 tasks are Done: CLERK-001-T01, CLERK-001-T02, CLERK-001-T03, CLERK-001-T06, CLERK-002-T01, CLERK-002-T04, and CLERK-011-T01.
- 3 tasks are Ready. Code only a Ready task.
- The other milestone 1 tasks are Draft. The coordinator writes the next 3 task files after the Ready tasks are Done: CLERK-004-T02, CLERK-004-T05, and CLERK-002-T06.

## Ready tasks

| Task | Tier | Code it on | Run |
| --- | --- | --- | --- |
| [CLERK-001-T05](../docs/features/CLERK-001-filing-profiles/tasks/CLERK-001-T05-folder-layout-rules.md) | t3 | Branch `clerk-001-t05-folder-layout`, in the worktree `.worktrees/clerk-001-t05`. The code of commit `2eaec84` exists. Change only what the task names. | `swift test --package-path ClerkKit --filter FolderLayoutTests` |
| [CLERK-004-T01](../docs/features/CLERK-004-filing-engine/tasks/CLERK-004-T01-log-writer.md) | t3 | A new branch and worktree from commit `1d2bf3a`. | `swift test --package-path ClerkKit --filter FilingLogTests` |
| [CLERK-002-T02](../docs/features/CLERK-002-text-extraction/tasks/CLERK-002-T02-page-triage-and-ocr.md) | t2 | A new branch and worktree from commit `1d2bf3a`. | `swift test --package-path ClerkKit --filter PageTriageTests` |

Code CLERK-001-T05 first, then CLERK-004-T01. CLERK-002-T02 is the largest task.

## Rules for each task

1. Make the acceptance tests of the task pass. Do not change, skip, or weaken a test in the test file of the task.
2. Change only the files in the **Changes** section of the task.
3. Also run the test files in **Keep working**.
4. When the task is wrong or not complete, stop and report it. Do not guess.
5. Do not merge your own change. A different agent reviews it first.

## Files to leave alone in the main folder

The main folder has untracked files that are not part of a Ready task. Their tests fail on purpose, so a full `swift test` in the main folder fails. Code in a worktree from the commits above, where these files do not exist.

- The milestone 2 draft of CLERK-001-T04: `ClerkKit/Sources/ClerkStorage/FolderAccessVerification.swift`, `ClerkKit/Tests/ClerkStorageTests/FolderAccessVerificationTests.swift`, and its task file.
- Old copies of CLERK-001-T05: `ClerkKit/Sources/ClerkModel/FolderLayout.swift`, `ClerkKit/Tests/ClerkStorageTests/FolderLayoutTests.swift`, its task file, and the change in `ClerkKit/Sources/ClerkStorage/SettingsStore.swift`. Branch `clerk-001-t05-folder-layout` has the current versions.

## Known check result

The task check fails on the tag `[src: local]` in CLERK-002-T02. The tag is correct under the adopted framework rules. The installed checker does not know the tag yet. Do not change the tag.
