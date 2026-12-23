# Lessons learned: getting tasks done with a supervisor and local coding models

Lessons from one software project that replaced a heavy multi-agent developer framework with a lighter setup. Each lesson says what went wrong or right, gives a short example, and says how to apply it in any framework where one agent plans and checks work and other agents write the code.

## The setup these lessons come from

- **Project:** a desktop app plus a code library, in a compiled language with a strict linter and a unit-test framework. Work was planned as features, each with numbered requirements and a task list.
- **Before:** a framework with many agent roles, stage gates, handoff documents, logs, checkers and a pre-push hook. After days of work, several tasks marked Done held only stub code.
- **After:** one capable model as **supervisor** (it plans, writes specs and tests, reviews, merges) and a smaller local model as **coder** (it writes production code). A plain script, the **runner**, gives the coder one task, then builds, runs all tests and lints, and reports pass or fail.
- **Result:** in one day, about 30 tasks went from stub or nothing to working, tested and merged, with over 100 passing tests. The coder took about 2 minutes per small task. The bottleneck moved from coding to writing specs.

## Process

1. **Process overhead can stop all work.** Handoffs, logs, stage gates and checkers cost more than they caught, and a pre-push hook blocked every push. *Apply:* keep only steps that change the code or catch a real defect. Remove any gate that has not caught a defect.
2. **Let the supervisor split a task without asking.** The coder gets one try per task. When it fails, the supervisor splits the work into smaller subtasks with explicit steps and gives them to a fresh coder. The coder is not told that splitting is possible. *Example:* one 148-line validation function failed two tests; split into two helpers, it passed. *Apply:* make splitting a supervisor decision, not an escalation.
3. **Keep subtasks next to their task.** A subtask file sits in the same folder as its task, named `<task-id>-SUB<n>-<slug>`. A failed subtask is marked "Replaced by SUB4, SUB5" and keeps its file, and the parent lists its subtasks. *Apply:* one predictable place and naming rule, so history stays readable.
4. **The owner reviews testable features, not tasks.** A task that only passes automated tests gives the owner nothing to try. *Apply:* bring the owner in when there is something to use by hand, and say exactly what to try.
5. **Let the supervisor merge its own changes when the checks pass.** Asking for each merge stalled the work for hours. *Apply:* define "checks pass" precisely, and give the supervisor merge rights for that case.
6. **Ask the owner only about product behavior.** Build order, file layout, identifiers and thresholds that the requirements leave open are the supervisor's choice, written in the task under "Developer choices". *Apply:* each question to the owner must be one that only the owner can answer.
7. **Batch the specs.** Write the specs, tests and stubs of several tasks, then run them as one chain that stops at the first failure. While a chain runs, write the next batch. *Apply:* keep the supervisor and the coder working at the same time.

## Reviews

8. **A small local model is not a reliable reviewer.** It ignored the answer format, used up its tool calls trying to run tests, and once said "pass" on a build that failed. *Apply:* do not use a small model as a gate. Use scripts for the checks and a capable model for review.
9. **A script decides pass or fail, not a model.** The runner builds, runs all tests and lints. A task passes when its named tests pass, no test that passed before now fails, lint has no errors, and no file outside the task's list changed. *Apply:* make the pass rule mechanical and the same for every task.
10. **Review once per feature, by the supervisor.** When the last task of a feature is done, the supervisor reviews the whole feature. *Example:* the first such review found two real bugs that every test missed: a crash on a document page with an empty size, and images that stayed in memory for every page of a long document. *Apply:* schedule a capable-model review at feature end, not after each task.

## Specs for a small coding model

11. **Keep a task small.** One thing, at most 2 files, about 60 lines of spec. *Apply:* if a spec needs more, split it before the first try.
12. **The supervisor writes the tests and a compiling stub first.** The coder may not change tests. The stub must compile, because the runner takes a baseline build before the coder starts, and one test that does not compile blocks every run. *Apply:* tests and stubs are part of the spec, not the coder's work.
13. **Give exact signatures, ordered steps and one example.** "Validate the date" fails. "Split at `-`; each part all ASCII digits; month 1 to 12; then check the day with the calendar" passes. *Apply:* write steps that a literal reader can follow without guessing.
14. **Name the traps.** The coder fell into well-known mistakes: a date library that silently turns February 30 into March 2; UTF-16 offsets used as character indexes; freeing memory it did not own; one huge function. *Apply:* add a line such as "Do not use X: it does Y" for each trap you know of in the language or library.
15. **Fix small lint failures yourself.** Most failed runs were force unwraps, trailing spaces or a long function. *Apply:* a supervisor fix of a few lines is cheaper than a new coder run. Record such fixes in the commit message.

## The runner

16. **Make tool output readable for the model.** Color codes in the compiler output hid every error from the coder. *Apply:* strip formatting codes, and pass only the error lines.
17. **Give each role only its tools, with limits.** A time limit and a tool-call limit stop a coder that loops. *Apply:* set both for every model role.
18. **Do not edit the working tree while a chain runs.** The runner records file hashes at the start, and counts any other change as the coder's work outside its files. *Apply:* the supervisor stages its own edits in a scratch folder until the chain stops.
19. **When every test fails at once, look for a hang or crash.** A shortening loop that never saved its result made the whole test run hang, and the report listed every test suite as newly broken. *Apply:* treat "everything broke" as one crash or hang in the new code.
20. **Watch what the coder does with "optional".** The coder made required fields of a parsed model answer optional, with defaults, so a missing field quietly got a default where the spec required an "invalid result". All tests passed. *Apply:* read the shape of parsing and validation code even when the checks pass, and test missing required fields.

## The supervisor's own mistakes

21. **Specs have defects too.** One spec asked for a 3-member tuple that the lint rules forbid. One spec used one-letter variable names, which the coder copied and lint refused. One test had a wrong timestamp. *Apply:* the coder copies the spec literally, so the spec must already follow the lint rules. Compile and lint your own stubs, tests and code samples before the coder starts.
22. **A test that crashes hides every other result.** A test read the first item of a list that the stub left empty. Against the stub it crashed the whole test process, so a correct, unrelated function looked broken. The supervisor made the same mistake again later: it checked a list's count with a soft expectation, then indexed the list. *Apply:* in tests, stop the test (a hard "require") before indexing, unwrapping or casting. Add a script check for indexing that follows a soft check.
23. **Check the spec's "current state" against the code.** A follow-up spec said a helper function existed at file level; the earlier coder had nested it inside another function. The next coder searched for it until it ran out of tool calls, and wrote nothing. *Apply:* before writing a follow-up subtask, search the code for each name the spec says exists.
24. **For a tiny piece, give the code.** After a failed try, a 10-line subtask is cheaper to give as code than as steps. The coder's job is then to place it, build it and run the tests. *Apply:* when the steps would be as long as the code, give the code.
25. **The feature review finds what passing tests miss.** In one review, the coder had written a helper for case-insensitive path comparison that the spec asked for, but never used it, and compared paths directly. It also failed on a missing folder where the spec said to treat that as empty, and it invented a fallback filename the spec never asked for. The supervisor's own spec checked "file already exists" before the folder safety rules, so an existing file could get past them. All tests passed. *Apply:* review against the spec line by line, and look for helpers that are defined but unused.
26. **Check planned tasks against the code before writing specs.** Of 4 planned tasks, 3 were already covered by code from other tasks, and the fourth needed one constant changed (a timeout of 300 seconds where the requirement said 120). A short "built by other tasks" note, naming the code and tests that cover each requirement, took minutes. 4 coder runs would have taken an hour. *Apply:* map each requirement to existing code and tests before scheduling it.
27. **Validate the task-file format before the coder runs.** The runner reads a "Tests:" line as test names. One spec listed a test file path there. The coder's code passed every test, but the runner looked for a test named after the path and reported a failure. *Apply:* the runner checks, before the coder starts, that every named test exists in the test sources. This check was added after the mistake.

## For the original framework

What kept the original framework from finishing the project, and what would fix it.

28. **Plan a hand-testable path early.** The task plan put every screen in the last tasks, so after a day of working library code the owner still had nothing to try. *Apply:* plan a thin vertical slice first (one input, one button, one result the owner can see), then fill in the features behind it.
29. **Re-check the plan against the code before each batch.** Task lists written days earlier still listed tasks that other tasks had already built. *Apply:* add a framework step that maps each open requirement to the code and test that cover it, before any task is scheduled.
30. **Find facts on the machine before asking the owner.** The plan waited on the owner for a code-signing team ID that the developer tools already stored in their settings on the machine. *Apply:* before asking the owner for a value, look for it in local tool settings, config files and the environment.
31. **Check how-to steps against the installed tool versions.** Steps written for the owner named a settings tab that the installed version of the IDE had renamed, and the owner could not find it. *Apply:* check the installed version before writing steps for a person, and say when a step is not confirmed for that version.
32. **Put code where the automatic checks can reach it.** The runner builds and tests only the code library, so app screens in the separate app project would have had no checks. *Example fix:* screens and their view models went into a library inside the checked package, and the app project became a thin shell. *Apply:* arrange the code so that one check loop covers all of it.
33. **Requirements must fit the data the design provides.** A requirement asked for an error message naming the folder whose disk was full, but the error the engine reports carries no folder. *Apply:* in requirement review, check that each placeholder in a message or report maps to a field the design actually has.
34. **Keep one task-file format, and check it with a script.** A slightly different format made a correct result look like a failure. *Apply:* validate task files when they are written, not after the coder runs.
35. **Decide build mechanics without the owner, but record them.** Identifiers, signing settings and project layout were chosen by the supervisor and written in the task file. *Apply:* the owner's time goes to product behavior and to trying the product. Technical choices go in a visible "Developer choices" section that the owner can overrule.
36. **Design for concurrent use from the start.** The owner pointed out that files arrive while a run is going, and that the app and a command-line tool can be open at the same time. The review then found that two parts of the app each kept their own copy of the settings, so one could overwrite a change the other had just saved. New folders made during a run also were not saved to the settings. *Apply:* for each piece of shared state, write down who reads it, who writes it, and when each writer reads it again before writing. Test two writers.
