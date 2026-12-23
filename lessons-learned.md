# Lessons learned: getting tasks done

What worked, and what did not, when the developer framework was replaced by a supervisor (Claude) and local coders (qwen3-coder:30b) on 2026-12-22. Use it to improve the framework. The rules that came out of it are in [docs/project/supervising-code-agents.md](docs/project/supervising-code-agents.md).

## Results so far

- Before: 4 tasks marked Done had only stubs. The process produced logs and handoffs, but little working code.
- After: 9 tasks went from stub or nothing to working, tested and merged in one day (CLERK-001-T04, T05; CLERK-002-T02, T06; CLERK-003-T01; CLERK-004-T01; CLERK-007-T02; with CLERK-003-T02 and CLERK-004 in progress).
- The local coder spent about 2 minutes on each subtask: 32 minutes for the first 14. The bottleneck is now writing specs, not coding.
- By the end of the day: all engine tasks of milestone 1 Done and merged (PRs #4 to #11), 110 tests, 0 lint errors. Left for milestone 1: the two app screens.

## Process

1. **Process overhead stops work.** Handoffs, agent logs, stage gates and checkers cost more than they caught. A pre-push hook blocked every push. Remove any step that does not change the code or catch a real defect.
2. **Let the supervisor divide a task without asking.** The coder gets one try. When it fails, the supervisor splits the work into subtasks with explicit steps and hands them to a new coder. Do not tell the coder that a split is possible. Example: a 148-line validation function failed two tests. Split into two helpers, it passed with a one-line fix.
3. **Subtasks live next to their task.** `CLERK-003-T02-SUB4-clean-texts.md` sits in the same folder as its task. A failed subtask is marked "Replaced by SUB4, SUB5" and keeps its file. The parent task lists its subtasks.
4. **The owner checks in at testable features, not at tasks.** A task that only passes automated tests gives the owner nothing to try. Owner review waits until there is something to use by hand.
5. **The supervisor merges its own PRs when the checks pass.** Asking for each merge stalled the work.
6. **Ask the owner only about product behavior.** Build order, file layout, thresholds that the spec leaves open: the supervisor decides, and records the choice in the task under "Developer choices".
7. **Batch the specs.** Write the specs, tests and stubs of several tasks, then run them in one chain. While a chain runs, write the next batch.

## Reviews

8. **A local model is not a reliable reviewer.** It ignored the answer format, used up its tool calls trying to run tests, and once said "pass" on a build that failed. Dropped.
9. **Checks decide, and a script runs them, not a model.** Build, all tests and lint run in the runner. A task passes when its named tests pass and no test that passed before fails.
10. **Do the code review per feature, by Claude.** When the last milestone task of a feature is Done, one review of the whole feature. The first one (CLERK-002) found two real bugs that every test missed: a crash on a PDF page with an empty size, and OCR page images that stayed in memory.

## Specs for a local coder

11. **Keep a task small.** One thing, at most 2 files, about 60 lines of spec.
12. **The supervisor writes the tests and a compiling stub first.** The coder may not change tests. The stub must compile: the runner takes a baseline build before the coder starts, and a test that does not compile blocks every run.
13. **Give exact signatures, ordered steps, and one example.** "Validate the date" fails. "Split at `-`, each part all ASCII digits, month 1 to 12, then `isValidDate(in:)`" passes.
14. **Name the traps.** The coder fell into the same well-known mistakes: `calendar.date(from:)` turns February 30 into March 2; UTF-16 offsets used as character indexes; freeing memory it did not own; one huge function. A spec line such as "Do not use X: it does Y" prevents each one.
15. **Expect lint failures and fix them yourself.** Most failed runs were force unwraps, trailing whitespace, or a long function. A supervisor fix of a few lines is cheaper than a new run.

## The runner

16. **Make tool output readable for the model.** Color codes in the compiler output hid every error from the coder. Strip them.
17. **Give each role only its tools, with limits.** A time limit and a tool-call limit stop a coder that loops.
18. **Do not edit the working tree while a chain runs.** The runner records file hashes at the start, and counts any other change as the coder's work outside its files. Stage your own edits elsewhere until the chain stops.

19. **A hang looks like every test broke.** A shortening loop that never saved its result made the whole test run hang, and the record listed every suite as newly broken. When all tests fail at once, look for a crash or a hang in the new code first, not for many bugs.
20. **Watch what the coder does with "optional".** The coder made required answer fields optional with defaults, so a missing `date_precision` became "none" in place of an invalid result. The tests passed. Read the shape of decoding code even when the checks pass.

## The supervisor's own mistakes

21. **Specs have defects too.** One spec asked for a 3-member tuple that the lint rules forbid. One test had a wrong timestamp, caught before the run. One spec used the names `y`, `m` and `d`; the coder copied them, and lint refused them. The coder copies the spec literally, so the spec must already follow the lint rules. Lint and compile your own stubs and tests before the coder starts.
22. **A test that crashes hides every other result.** A test read `records[0]` of an empty log; against the stub it crashed the test process, so a correct fingerprint function looked broken. In tests, check the count with `#require` before indexing, so a stub fails cleanly. The supervisor made the same mistake again later (`#expect(ids.count == 3)`, then `ids[1]`); a lint rule or a grep for `[0]`/`[1]` after `#expect` in new tests would catch it.
23. **Check "Current state" against the code before writing a follow-up subtask.** A spec said a helper `key` existed; the earlier coder had nested it inside another function. The next coder searched for it until it ran out of tool calls, and wrote nothing. A wrong fact in the spec costs a whole run.
24. **For a tiny piece, give the code.** After a failed try, a subtask of 10 lines is cheaper to give as code than as steps. The coder's job is then to place it, build it, and run the tests.
25. **The feature review finds what passing tests miss.** In the CLERK-004 review, the coder had written the spec's `components` helper for case-free path comparison but never used it; it compared URLs directly, which can fail on letter case or a trailing slash. The pipeline also threw when the archive root was missing, where the spec said `try?`, and it made up a filename the spec never asked for. All tests passed. The supervisor's own spec put the "file exists" check before the folder rules, so an existing file could get past them. Each of these took a few lines to fix during the review.
26. **Check most tasks against the code before writing a spec.** Of the next 4 milestone tasks, 3 were already built by earlier tasks, and one needed only a timeout of 120 in place of 300. A short "built by other tasks" file, with the tests that cover each requirement, took minutes. 4 coder runs would have taken an hour.
27. **The runner reads the Tests line as test names.** A spec listed the test file path there. The coder's code passed all 4 tests, but the runner looked for a test named after the path and reported FAIL. Use the same task format each time, or have the runner refuse a Tests value it cannot find before the coder starts.

## For the original framework

What kept the framework from finishing the project, and what would fix it. Each point comes from this run.

28. **Plan a hand-testable path early.** The task maps put every screen last, so after a day of working engine code the owner still had nothing to try. Plan a thin vertical slice first: one folder pair, one Start button, one PDF filed. Fill in the features behind it.
29. **Re-check the plan against the code before each batch.** Task maps written days earlier listed 4 open tasks; 3 were already built by other tasks. A framework step that maps each requirement to the code and test that cover it, before any task is scheduled, saves whole runs.
30. **Find facts on the machine before asking the owner.** The plan needed an Apple Team ID and waited on the owner for it. Xcode already had it in its settings (`defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier`). Ask the owner only what the machine cannot answer.
31. **Check how-to steps against the installed tools.** Steps for the owner named Xcode's "Settings → Accounts"; Xcode 27 calls it "Apple Accounts". Check the installed version (`xcodebuild -version`) before writing steps for a person, and say when a step is not confirmed.
32. **Put code the checks cannot reach where they can.** The runner builds and tests the Swift package only, so app screens in the Xcode project would get no checks. The fix: screens and their view models live in a package library (`ClerkApp`), and the Xcode project is a thin shell with the entitlements. One check loop then covers everything.
33. **Requirements must fit the data the code has.** The banner table asks for "The disk of [folder] is full", but the engine's stop cause carries no folder. A framework review step should check each placeholder in a requirement against a field the design provides.
34. **Keep one task-file format, checked by a script.** The runner reads the **Files:** and **Tests:** lines. A spec in a slightly different format made a correct result look like a failure. Validate the format when the spec is written, not after the coder runs.
35. **Decide build mechanics without the owner, but record them.** The App Group ID, the bundle ID and the Xcode project layout were chosen by the supervisor and written down in the task file. The owner's time goes to product behavior and to trying the app.
