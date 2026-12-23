# CLERK-001-T09: Profile settings

**Status:** In progress
**Feature:** [CLERK-001](../CLERK-001-FEATURE.md)
**Covers:** CLERK-001-R01, CLERK-001-R04, CLERK-001-R12, CLERK-001-R16, CLERK-001-R18, CLERK-001-R19, CLERK-001-R20, CLERK-001-R21, CLERK-001-S01, CLERK-001-S02
**Subtasks:** [SUB1](CLERK-001-T09-SUB1-enable-and-remove.md) (store), [SUB2](CLERK-001-T09-SUB2-messages.md) (messages), [SUB3](CLERK-001-T09-SUB3-settings-actions.md) (actions), [SUB4](CLERK-001-T09-SUB4-new-profile-sheet.md) (new profile sheet), [SUB5](CLERK-001-T09-SUB5-settings-window.md) (window)

## Goal

Settings lists the profiles with create, rename, enable, disable, link, and remove. Folders come from the folder picker or from Finder. A folder with no access shows **Choose Folder**. Each control has a VoiceOver label and works with the keyboard.

## Developer choices

- The Ollama model of a profile is chosen in the same window (CLERK-003-T01 built the client but no screen). A linked profile uses the model of its source.
- A change in Settings during a run takes effect at the next run: the run reads the profiles when Start turns on (CLERK-001-R26 in its simplest form).
- The view code has smoke tests only. The owner checks the window by hand at the milestone.

## Done when

The five subtasks are Done, and `xcodebuild` builds the app.
