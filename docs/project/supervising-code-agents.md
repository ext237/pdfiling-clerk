# Supervising code agents

This document says how Claude supervises the local models that write and review the code of PDFiling Clerk. Claude follows it in each session. The owner changes it.

## Goal

Build the software as quickly and efficiently as possible. Local models do the coding and the first review. The supervisor uses as few tokens as it can, so its usage limit never blocks the work. QA and security testing wait until there is something worth testing, such as a milestone.

## Roles

- **Owner:** decides what the product does. Approves task files, runs reviews, and merges.
- **Supervisor (Claude):** picks the next task, starts the coder and the reviewer, reads the review, and decides what happens next. To save tokens, the supervisor does not read or test the code itself, except when it decides on a broken result.
- **Coder:** a local model that writes the code of one task into the project. It gets [coder-instructions.md](coder-instructions.md) and one task file.
- **Reviewer:** a new run of a local model with an empty context. It checks the coder's work against the task file and reports the issues. The runner, not the reviewer, runs the checks. It gets [reviewer-instructions.md](reviewer-instructions.md).

Today both are `qwen3-coder:30b` in Ollama (`http://localhost:11434`). The Mac runs one model at a time, so coder and reviewer take turns.

## The runner

The local model cannot write files or run commands on its own. The runner, [scripts/agent_runner.py](../../scripts/agent_runner.py), gives it a fixed set of tools:

- Read a file in the project.
- Write a file. The coder may write only the files that the task lists under **Changes**. The runner refuses other paths, test files included.
- Run the tests. No other commands.
- List the files in a folder.
- For the reviewer only: show the diff since the task started. The reviewer cannot write files or run tests.

The runner does these steps itself, so no model can skip them:

- **Trims the task file** before it goes to a model. The model gets the goal, the changes, the examples, and the names of the test files. The runner drops planning lines (Tier, Estimate, Ready check, Covers, Automates) and the `[src: ...]` tags.
- **Runs the checks** after each coder run: `swift build`, all tests, and `swiftlint` on the changed files. It gives the results to the reviewer.
- **Stops a coder** that runs over 30 minutes or 80 tool calls. A stopped coder counts as a failed try.
- **Writes a short record:** the files changed, the result of each check, and whether the coder finished. The supervisor reads this record, not the code.

## Task size

A failed try is the most expensive step for the supervisor: it must read the code and the review, and write the subtasks. So the supervisor sizes each task for the local model before its first try. One task:

- does one thing, such as one function, one type, or one change to an existing call;
- changes at most 2 source files;
- has a trimmed task text of about 60 lines or less, without a long table of rules.

A task that is bigger is divided into subtasks before its first run.

## Subtasks

A subtask is one piece of a task that meets the task size. Subtask files live in the same `tasks` folder as their task, named `<task ID>-SUB<n>-<short-name>.md`. Example: `CLERK-002-T01-SUB1-page-loop.md`. The task file stays as it is and lists its subtasks.

How the supervisor divides a task:

1. **One piece for each item of the task's Changes list:** a type, a function, or one change to an existing call. Items that cannot work apart stay together.
2. **In order of use:** types and pure functions first, then the code that calls them. `SUB1` is built first.
3. **Each subtask file holds only what the coder needs:** a `**Files:**` line with the files the coder may write, and a `**Tests:**` line with the test or suite names that must pass, each in backticks. Then the goal in one or two sentences, the files and names to change, what must stay the same, the examples from the task that apply, and the names of the tests that must pass after it.
4. **Together the subtasks cover the whole task.** Each task or subtask that goes to a coder needs the `**Files:**` and `**Tests:**` lines; the runner refuses a file without them. Each requirement and each test of the task belongs to one subtask.

The tests of the task are not divided. A subtask passes when its named tests pass and no test that passed before it fails. The tests of later subtasks may still fail.

A subtask that fails is divided again in the same way. Its pieces get the next free numbers, and the failed subtask file names them: `Replaced by SUB4, SUB5.` These pieces also carry the explicit instructions from the review: what to change, where, and what the result must be.

The task is **Done** when each of its subtasks is Done and all of its tests pass.

## Before a run

1. The task file has **Status: Ready**, it meets the task size, and its tests and stubs are in `ClerkKit`.
2. The working tree is clean. Create the branch `task/<task ID>` from `main`. Each subtask of the task is a commit on this branch.

## The loop

The loop has no reviewer step. The owner dropped it on 2026-12-22: the local reviewer gave unreadable or wrong verdicts, and the checks decide. `agent_runner.py review` still exists for a review on request.

The supervisor writes the specs, tests and stubs of several tasks in one batch, then runs them in one chain (`agent_runner.py code` for each, in order, stopping at the first failure). While a chain runs, the supervisor writes the next batch.

1. **Code.** Start the coder with the coder instructions and the task file. The coder writes the files and ends with the list of files it changed.
2. **Check.** The runner runs the checks and writes its record.
3. **Decide.** The supervisor reads the runner's record:
    - **Pass:** accept the task.
    - **Minor:** the supervisor reads only the code of the failed check, fixes it, and has the runner run the checks again.
    - **Broken:** the supervisor reads the failures and the code involved. Then it divides the work into subtasks (see Subtasks) and hands each one to a new coder.

**Broken** means a check fails, the coder was stopped, or the code does not meet a requirement of the task. Everything else is **minor**: a name, a message text, a doc comment, a lint warning, or a fix of a few lines. The supervisor decides from the runner's record.

**The coder gets one try per task or subtask.** A failed one is never sent back unchanged. The supervisor divides it into subtasks. Coders and reviewers are never told about subtasks, retries, or limits.

## Accepting a task or subtask

1. The runner record shows that build and `swiftlint` pass, that no test file changed, and that the tests pass: all tests for a task, or the rules in Subtasks for a subtask.
2. The supervisor sets the task or subtask file to **Status: Done**.
3. The supervisor commits on the task branch: `<what the code does> (<task ID>)`. The body names the coder model. A subtask commit ends with its subtask ID, such as `(CLERK-002-T01-SUB1)`.
4. The supervisor tells the owner in one or two lines: the task and the result.

## Specs, pushes, and merges

The supervisor keeps working until it hits a roadblock. It writes task files and subtasks, with their tests and stubs, from the feature documents. When a task is accepted, the supervisor pushes its branch, opens a pull request to `main`, and merges it when the checks pass (build, all tests of the task, and `swiftlint`). Then it starts the next task from the new `main`.

## When the task is the problem

Some failures are not the coder's fault: a test contradicts the task file, the task file does not match the code, or the task needs a product decision. The supervisor stops and does not start a coder on it.

- A test that contradicts the task file: the supervisor fixes the test to match the task file, and says so in the report.
- A product decision: the supervisor asks the owner one short question about what the product should do. The owner is never asked how to build something.

## Code review at the end of a feature

When the last milestone task of a feature is Done, Claude reviews the code of that feature in one pass: the files the feature added or changed, against its requirements. It looks for bugs and broken requirements, not style. Each finding is fixed by the supervisor (minor) or becomes a new task (broken), before the next feature starts. No review runs after a single task.

## Owner reviews, QA, and security

These wait until there is something worth testing: a **testable feature** or a milestone. A testable feature is something the owner can use by hand, in the app or with the `clerk` command, and see it work. Automated tests alone do not make a feature testable. Then the supervisor tells the owner what to try, and the owner decides when to review. The supervisor does not start code reviews, QA, or security reviews on its own.

## What the supervisor never does

- Write large parts of the production code. It makes minor fixes only. Anything bigger goes to a coder as a subtask.
- Change a test so that wrong code passes.
- Change what a task asks for (its requirements or its contract) without the owner.
- Make up product behavior. When the feature documents do not say what the product does, the supervisor asks the owner.
