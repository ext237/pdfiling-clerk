# Notices for the owner

The coordinator adds one line for each event that needs the owner. Each line points to its source. Only the owner marks a notice as read: change `[ ]` to `[x]`.

- [ ] 2026-12-20: Decision for the owner, not blocking. When the app turns off a bad stored link (CLERK-001-R25), the profile keeps its own settings and gets no copy of the source settings. Tell the coordinator if you want a copy. Source: `docs/features/CLERK-001-filing-profiles/tasks/CLERK-001-T06-linked-settings.md`, **Questions**.
- [ ] 2026-12-20: Scope change for the owner to approve. The task files CLERK-001-T06 (adds CLERK-001-S04) and CLERK-002-T01 (adds CLERK-002-S01) cover a security case that their Approved task map rows do not list. CLERK-001-T02 has the same gap for CLERK-001-S06. Source: `check_tasks.py` warnings.
- [ ] 2026-12-20: Advisories from the CLERK-001-T06 security review. (A1) A tampered `settings.json` with two profiles of the same `profile_id` is read two ways in `ProfileLinks.swift`. Refuse or de-duplicate IDs at load, in a later task. (A2) `SettingsStore` now has `profiles`, `loadIfNeeded`, and `write` at module access. No misuse found. (A3) Nothing calls `repairLinks()` yet. CLERK-006 does it, as the task says. Source: the T06 security review hand-back.
- [ ] 2026-12-20: Tier note. CLERK-001-T03 went to `developer-t4`, but its task tier is t3. The coordinator made the mistake. Source: `docs/features/CLERK-001-filing-profiles/tasks/CLERK-001-T03-folder-bookmarks.md`.
