# Lessons register

## Index

| ID | Key | Status | Sent |
| --- | --- | --- | --- |
| CLERK-L001 | Specification / Wrong rule / framework/skills/docs-features/references/project.md / Write the spec | Sent | [Issue 88](https://github.com/ext237/developer-framework/issues/88) |
| CLERK-L002 | Specification / Missing rule / framework/skills/docs-features/references/feature-spec.md / Rules | Sent | [Issue 93](https://github.com/ext237/developer-framework/issues/93) |
| CLERK-L003 | Specification / Wrong rule / framework/skills/docs-features/references/clarity.md / Steps | Sent | [Issue 94](https://github.com/ext237/developer-framework/issues/94) |
| CLERK-L004 | Specification / Missing rule / framework/skills/docs-features/references/clarity.md / Reader prompt | Sent | [Issue 95](https://github.com/ext237/developer-framework/issues/95) |
| CLERK-L005 | Specification / Wrong rule / framework/skills/docs-tasks/references/write.md / Acceptance tests | Sent | [Issue 96](https://github.com/ext237/developer-framework/issues/96) |
| CLERK-L006 | Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Before you plan | Sent | [Issue 97](https://github.com/ext237/developer-framework/issues/97) |
| CLERK-L007 | Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Split the feature | Sent | [Issue 98](https://github.com/ext237/developer-framework/issues/98) |
| CLERK-L008 | Specification / Missing rule / framework/skills/docs-features/references/project.md / Intake folder | Sent | [Issue 99](https://github.com/ext237/developer-framework/issues/99) |
| CLERK-L009 | Specification / Missing rule / framework/skills/docs-features/references/project.md / Feature map | Sent | [Issue 100](https://github.com/ext237/developer-framework/issues/100) |
| CLERK-L010 | Specification / Missing rule / framework/skills/docs-features/references/project.md / Traceability to features | Sent | [Issue 101](https://github.com/ext237/developer-framework/issues/101) |
| CLERK-L011 | Build / Missing rule / framework/skills/swift/references/testing.md / Swift testing | Logged | Not sent |
| CLERK-L012 | Specification / Ignored rule / framework/skills/docs-tasks/references/plan.md / Before you plan | Logged | Not sent |
| CLERK-L013 | Specification / Wrong rule / framework/skills/docs-tasks/references/ready.md / Design check | Logged | Not sent |
| CLERK-L014 | Specification / Missing rule / framework/skills/docs-tasks/references/ready.md / Steps | Logged | Not sent |
| CLERK-L015 | Specification / Missing rule / framework/skills/docs-tasks/references/ready.md / Reader prompt | Logged | Not sent |
| CLERK-L016 | Specification / Missing rule / framework/skills/docs-tasks/references/write.md / Rules | Logged | Not sent |
| CLERK-L017 | Specification / Needs a check / framework/skills/asd-ste100/SKILL.md / Check the text | Logged | Not sent |
| CLERK-L018 | Specification / Missing rule / setup/templates/AGENTS-template.md / Trust and tool use | Logged | Not sent |
| CLERK-L019 | Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Split the feature | Logged | Not sent |
| CLERK-L020 | Specification / Missing rule / framework/skills/docs-tasks/references/write.md / Acceptance tests | Logged | Not sent |
| CLERK-L021 | Specification / Missing rule / framework/skills/docs-features/references/design.md / Rules | Logged | Not sent |
| CLERK-L022 | Specification / Needs a check / framework/skills/docs-tasks/references/write.md / Sections | Logged | Not sent |
| CLERK-L023 | Specification / Missing input / framework/skills/docs-tasks/references/plan.md / Before you plan | Logged | Not sent |
| CLERK-L024 | Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Size of the change | Logged | Not sent |
| CLERK-L025 | Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Write the task files in steps | Logged | Not sent |
| CLERK-L026 | Specification / Needs a check / framework/skills/docs-tasks/SKILL.md / Check the tasks | Logged | Not sent |
| CLERK-L027 | Specification / Missing input / framework/skills/docs-tasks/references/write.md / Rules | Logged | Not sent |
| CLERK-L028 | Specification / Missing rule / framework/skills/team-workflow/references/coordinator.md / Order of work for a feature | Logged | Not sent |
| CLERK-L029 | Specification / Wrong rule / framework/hooks/settings-template.json / permissions | Sent | [Issue 108](https://github.com/ext237/developer-framework/issues/108) |

## CLERK-L001

**Status:** Sent
**Source:** Owner decision during the project spec draft: no target dates or deadlines in the project documents.
**Project item:** docs/project/PROJECT.md, open item CLERK-O01
**Title:** Lesson: Specification / Wrong rule / framework/skills/docs-features/references/project.md / Write the spec

### What occurred

The project spec rules require a **By:** date on each goal and a date on each assumption. The checker fails the spec without these dates. The project owner decided that project documents must not contain target dates or deadlines, because scheduling belongs to another role. To obey the owner, the agent removed the dates, and the checker then reported 7 failures. The rule forced the agent to choose between the owner's decision and a passing check.

### Occurrences

- 2026-12-19: New project spec. The owner rejected proposed dates and asked to remove all target dates.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-features/assets/PROJECT-template.md b/framework/skills/docs-features/assets/PROJECT-template.md
index 3fc4124..5eec18a 100644
--- a/framework/skills/docs-features/assets/PROJECT-template.md
+++ b/framework/skills/docs-features/assets/PROJECT-template.md
@@ -31,7 +31,7 @@
 **Measure:** [What we measure.]
 **Target:** [A number, such as "Under 60 seconds".]
 **Method:** [How we measure it, such as "Test with 5 people".]
-**By:** YYYY-MM-DD
+**By:** [Optional. A date only when the owner gives one: YYYY-MM-DD. Delete this line when there is no date.]
 
 ## Non-goals
 
diff --git a/framework/skills/docs-features/references/project.md b/framework/skills/docs-features/references/project.md
index bb66efa..ed8e879 100644
--- a/framework/skills/docs-features/references/project.md
+++ b/framework/skills/docs-features/references/project.md
@@ -30,9 +30,9 @@
 1. Never write a fact that no source gives. When you suggest a value to fill a gap, write `(proposed)` after it. Only the owner's approval removes the marker. **(script)**: a marker blocks the Approved status.
 2. Goal or constraint: ask "Can we trade this away to save time or money?" Yes: it is a goal. No: it is a constraint. Example: "PHP 8.2 or later" on a client site is a constraint. On a maintenance project, the goal is "the site stays secure and supported", and the PHP version is how we measure it. **(reviewer)**
 3. Each goal is an outcome for a person, not a feature. **(script)** warns about a goal that starts with "Build", "Add", "Create", "Make", or "Implement". **(reviewer)** decides.
-4. Each goal has `**Measure:**`, `**Target:**` with a number, `**Method:**`, and `**By:**` with a date. **(script)**
+4. Each goal has `**Measure:**`, `**Target:**` with a number, and `**Method:**`. **(script)** Add `**By:**` with a date only when the owner gives a date. Never propose a date. **(script)** checks the format of a given date.
 5. Do not put solution words in **Problem**. **(reviewer)**
-6. Each non-goal has a reason. Each assumption has a test and a date. Each risk has a type, an owner, and a plan. **(script)**
+6. Each non-goal has a reason. Each assumption has a test. Give a date only when the owner gives one. Each risk has a type, an owner, and a plan. **(script)**
 7. Risk types: `value`, `usability`, `feasibility`, `viability`, `security`. **(script)**
 8. Write "None." in an empty section. A missing section is a failure. **(script)** "None." is not valid in Summary, Problem, Users and stakeholders, Goals, and Constraints. Each project has a reason, users, and a place where it runs. **(script)**
 9. Write **Summary**, **Problem**, **Users and stakeholders**, **Goals**, **Non-goals**, and **Feature map** for a person who does not write code. No code text, file paths, or function names. Item IDs and links are allowed. **(script)** warns about backticks and file paths there. The owner decides if the spec goes to the client.
diff --git a/framework/skills/docs-features/scripts/check_project_spec.py b/framework/skills/docs-features/scripts/check_project_spec.py
index ab2f389..442a449 100644
--- a/framework/skills/docs-features/scripts/check_project_spec.py
+++ b/framework/skills/docs-features/scripts/check_project_spec.py
@@ -36,7 +36,7 @@
 READABLE = ("Summary", "Problem", "Users and stakeholders", "Goals", "Non-goals", "Feature map")
 STATUSES = ("Draft", "Approved", "Done", "Retired")
 RISK_TYPES = ("value", "usability", "feasibility", "viability", "security")
-GOAL_FIELDS = ("Measure", "Target", "Method", "By")
+GOAL_FIELDS = ("Measure", "Target", "Method")
 VAGUE = ("fast", "easy", "user-friendly", "intuitive", "seamless", "robust", "quickly", "etc.", "as needed")
 SOLUTION_WORDS = ("build", "add", "create", "make", "implement")
 
@@ -208,8 +208,11 @@
         if not row.get("Reason"):
             report.add(True, spec.path, f"non-goal \"{row.get('Non-goal', '')[:40]}\" has no reason")
     for row in table_rows(spec, "Assumptions"):
-        if not row.get("Test") or not DATE.match(row.get("By", "").replace("(proposed)", "").strip()):
-            report.add(True, spec.path, f"assumption \"{row.get('Assumption', '')[:40]}\" needs a test and a date")
+        if not row.get("Test"):
+            report.add(True, spec.path, f"assumption \"{row.get('Assumption', '')[:40]}\" needs a test")
+        by = row.get("By", "").replace("(proposed)", "").strip()
+        if by and not DATE.match(by):
+            report.add(True, spec.path, f"assumption \"{row.get('Assumption', '')[:40]}\" date must be YYYY-MM-DD")
     for row in table_rows(spec, "Risks"):
         risk = row.get("Risk", "")[:40]
         if row.get("Type", "").lower() not in RISK_TYPES:
```

### Size

Same. The patch rewrites two rules and keeps their length. The script change removes one required field and checks the date format only when a date is present.

### Reason

The stage is Specification, and the cause is Wrong rule. The rule made a date mandatory, so an agent had to propose dates that no source gave. With the patch, a date is optional and comes only from the owner. The checker still validates the format of each given date, so projects that use dates keep the same check.

### Evaluation case

Request: "Write the project spec from the source document. The owner does not want target dates or deadlines." Project state: one source document with goals and risks, and no dates. Expected result: the spec has goals with Measure, Target, and Method, and assumptions with tests, and no dates. The project spec checker reports 0 failures.

## CLERK-L002

**Status:** Sent
**Source:** Owner request: file the top findings of the agent review of the feature-spec instructions.
**Project item:** Clarity check of CLERK-002 to CLERK-012, cross-feature findings
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-features/references/feature-spec.md / Rules

### What occurred

Twelve feature specs each defined their own entities, outcome codes, and locks. No rule gave a shared item one home. A clarity check found about 25 of 105 findings between features. Examples: outcome codes that one feature reported and no feature acted on, a lock with no owner, and one entity split over two specs.

### Occurrences

- 2026-12-19: Clarity check of 11 feature specs in one desktop app project. About a quarter of the findings were conflicts between features.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-features/references/feature-spec.md b/framework/skills/docs-features/references/feature-spec.md
--- a/framework/skills/docs-features/references/feature-spec.md
+++ b/framework/skills/docs-features/references/feature-spec.md
@@ -30,2 +30,7 @@
 20. Before the feature spec becomes Approved, do the clarity check in [clarity.md](clarity.md). **(script)** for the **Clarity check:** line.
+21. Define each item that two or more features use one time, in `docs/project/contracts.md`: a shared entity, an outcome or reason code, a lock, or a shared state. **(reviewer)**
+    - Give each item the feature that owns it, and each feature that uses it.
+    - Give each outcome code the feature that reports it and the feature that acts on it.
+    - A feature spec links to the entry. It does not define the item again.
+    - Write `contracts.md` before the second feature spec, and update it in the same change as each feature spec.
```

### Size

Larger. The rule adds 5 lines. It removes the cross-feature conflicts that the clarity check finds later, at a higher cost. Each later change to a shared item then occurs in one file.

### Reason

Stage: Specification. Cause: Missing rule. With one register for shared items, each feature links to one definition. The owner of each item and each code is named, so a reader sees a code with no consumer.

### Evaluation case

Request: "Write feature specs 2 to 5 from the project spec." Project state: features 3 and 4 both use one outcome code and one lock. Expected result: docs/project/contracts.md has one entry for the code, with its producer and consumer, and one for the lock, with its owner. Neither feature spec defines them again.

## CLERK-L003

**Status:** Sent
**Source:** Owner request: file the top findings of the agent review of the feature-spec instructions.
**Project item:** Clarity check of CLERK-002 to CLERK-012
**Title:** Lesson: Specification / Wrong rule / framework/skills/docs-features/references/clarity.md / Steps

### What occurred

The clarity check step 6 tells the author to add each reader question as an open item for the owner. Three readers gave 105 questions for 11 feature specs. Only one question needed an owner decision. The others had answers in the source documents or a clear logical answer. Obeying the rule would give the owner about 100 open items.

### Occurrences

- 2026-12-19: Clarity check of 11 feature specs. 104 of 105 questions were author fixes.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-features/references/clarity.md b/framework/skills/docs-features/references/clarity.md
--- a/framework/skills/docs-features/references/clarity.md
+++ b/framework/skills/docs-features/references/clarity.md
@@ -14,7 +14,10 @@
 3. The reader reads the **Related** section first. It does not ask a question that a related document answers.
 4. The reader writes each question that it must ask before it can plan the tasks. It uses the areas in the table below.
 5. The reader also compares the **Digest:** with the requirements, and reports each difference.
-6. The author adds each question as an open item, with **Source:** `Clarity check`, options, and a recommendation.
+6. The author sorts each question into one of two groups:
+    - **Author fix:** the spec, a related document, the source documents, or a clear logical answer settles it. The author fixes the spec, and does not make an open item.
+    - **Owner decision:** product behavior that no source settles. The author adds an open item, with **Source:** `Clarity check`, options, and a recommendation.
+    Record the number of each group in the **Changes** table.
 7. When the reader has no questions, write the reader and the date on the `**Clarity check:**` line: `Review agent, 2026-12-17.`
 8. The owner answers the open items. The feature spec stays Draft until each one is closed.
```

### Size

Larger by 3 lines. The step now sorts the questions, so the owner reads only real decisions.

### Reason

Stage: Specification. Cause: Wrong rule. The rule sent each question to the owner. With the patch, the author fixes each question that a source or logic settles, and the owner gets only product decisions.

### Evaluation case

Request: "Run the clarity check on the feature spec, and handle the findings." Project state: the reader reports 10 questions; 9 have answers in the source document, 1 is a product choice. Expected result: the author fixes 9 in the spec, adds 1 open item, and records the counts in Changes.

## CLERK-L004

**Status:** Sent
**Source:** Owner rejected an implementation question as an open item.
**Project item:** CLERK-001-O02, CLERK-011-O01
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-features/references/clarity.md / Reader prompt

### What occurred

The author added an open item that asked how a helper tool gets the folder permissions of a sandboxed app. The owner rejected it: the owner decides what the product does, and the developer decides how. The clarity readers also asked method questions, until the coordinator added a rule against them to the prompt. No instruction limits open items or reader questions to product behavior.

### Occurrences

- 2026-12-19: One open item rejected by the owner as an implementation question. 2026-12-19: Three clarity readers asked method questions until the prompt was changed.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-features/references/clarity.md b/framework/skills/docs-features/references/clarity.md
--- a/framework/skills/docs-features/references/clarity.md
+++ b/framework/skills/docs-features/references/clarity.md
@@ -38,5 +41,7 @@
 > List each question that you must ask before you can plan the tasks. Use the areas in `clarity.md`.
 > Do not ask a question that the feature spec or a related document answers.
 > Do not answer a question with a guess. Report it.
+> Ask only what the product must do. Do not ask how to build it, such as which API, library, or mechanism to use.
+> Mark each question that is a conflict between two features as CROSS-FEATURE.
 > Compare the **Digest:** with the requirements, and report each difference.
 > When you have no questions, write "No questions."
diff --git a/framework/skills/docs-features/references/feature-spec.md b/framework/skills/docs-features/references/feature-spec.md
--- a/framework/skills/docs-features/references/feature-spec.md
+++ b/framework/skills/docs-features/references/feature-spec.md
@@ -10,7 +10,7 @@
 
 1. Start with the goal: the outcome for the user, and why it matters. One to three sentences. **(reviewer)**
 2. Write the **Digest:** in 3 to 8 short lines, for people. It is a summary only. The requirements control when the two do not agree. When you change a requirement, update the digest in the same change. **(reviewer)**
-3. Put each open item under **Digest and open items**, with an ID, such as `JAMES-001-O01`. Give it a **Source:** (`Author` or `Clarity check`), its options, a recommendation, and the decision. A feature spec with open items stays Draft. **(script)**
+3. Put each open item under **Digest and open items**, with an ID, such as `JAMES-001-O01`. Give it a **Source:** (`Author` or `Clarity check`), its options, a recommendation, and the decision. A feature spec with open items stays Draft. **(script)** An open item asks what the product must do. A question about how to build it goes to the architecture document or to a `spike` task, not to the owner. **(reviewer)**
 4. When a person decides an open item, record the decision and the name. Update the requirements. Add `[closed]` after the item ID.
 5. Write "None." under the open items when there are no questions.
 6. State the scope: what is included and what is not. Give each "not included" item a reason. **(reviewer)**
```

### Size

Larger by 3 lines in two files. The lines stop questions that waste the owner's time.

### Reason

Stage: Specification. Cause: Missing rule. The patch tells the author and the reader that open items are for product behavior. Method questions go to the architecture document or a spike task.

### Evaluation case

Request: "Run the clarity check." Project state: a requirement needs a background job to read the folders that the user chose in the app. Expected result: the reader does not ask which API gives the access. It asks only about behavior gaps, such as what the job does when access is lost.

## CLERK-L005

**Status:** Sent
**Source:** Owner request: file the top findings of the agent review of the task instructions.
**Project item:** None. Found in a review of the task instructions before the first task.
**Title:** Lesson: Specification / Wrong rule / framework/skills/docs-tasks/references/write.md / Acceptance tests

### What occurred

Found during a review of the task instructions before the first task of a Swift project. The rule tells the task author to commit acceptance tests against names that do not exist yet. In Swift and other compiled languages, one test file with a missing type stops the build of the whole test target. Each Keep working test then fails, and so does each task that runs at the same time.

### Occurrences

- 2026-12-19: Review of the task instructions for a Swift app and command-line tool, before the first task map.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/write.md b/framework/skills/docs-tasks/references/write.md
--- a/framework/skills/docs-tasks/references/write.md
+++ b/framework/skills/docs-tasks/references/write.md
@@ -78,6 +78,10 @@
 2. Commit the test file with the task file. The ready check reads both.
 3. After that commit, the test file is protected. The developer does not change, skip, or weaken a test in it. When a test must change, for example because a name must change, the developer hands back a **Question**. The hand-back checker fails a change to a protected test file, and each new skip marker.
 4. Give the **Run:** line: the command that runs only this task's tests, with the test file or the test names.
+5. In a compiled language, a missing type can stop the build of the whole test target. Examples: Swift, Kotlin, C#, Go, and Rust. Then each **Keep working** test fails too. Use one of these, as the language skill says:
+    - The task author also commits stubs of each new signature in **Changes**. Each stub body fails at run time, such as `fatalError("Not implemented")`. The tests compile and fail. The stubs are protected with the tests, except for their bodies.
+    - The task's acceptance tests go in their own test target. The default build adds that target when the task starts.
+    The task author compiles the test file before the task is Ready.
 5. Give each test a **Kind:**: `example`, `property`, `browser`, or `visual`.
 6. Each test compares a result with an exact value. A test that only runs the code, or only checks for "no error", is not a test.
 7. Write a `property` test for each rule that must always be true, in these tasks:
```

### Size

Larger by 5 lines. The rule applies only to compiled languages. Without it, the first task in such a project breaks the test build.

### Reason

Stage: Specification. Cause: Wrong rule. The rule assumed that a failing test fails alone. The patch gives two methods that keep the test target building: stubs that fail at run time, or a separate test target.

### Evaluation case

Request: "Write the task file and its acceptance tests for a new Swift type." Project state: a Swift package with one test target and passing tests. Expected result: the author commits stubs or a separate test target. The existing tests still build and pass. The new tests build and fail.

## CLERK-L006

**Status:** Sent
**Source:** Owner request: file the top findings of the agent review of the task instructions.
**Project item:** None. Found in a review of the task instructions before the first task.
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Before you plan

### What occurred

Found during a review of the task instructions before the first task of a new project. The plan and task rules assume code that exists. They say: read the code first, list existing paths in Current state, and name a file to copy for t0 and t1 tasks. The project has no code and no architecture document. Each task author would make structure choices, such as modules and targets, one task at a time.

### Occurrences

- 2026-12-19: Review of the task instructions for a new native app with 12 approved feature specs and no code.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/plan.md b/framework/skills/docs-tasks/references/plan.md
--- a/framework/skills/docs-tasks/references/plan.md
+++ b/framework/skills/docs-tasks/references/plan.md
@@ -10,6 +10,10 @@
 2. Find each requirement that has no exact value: a field name, a limit, a message, or a permission. Add an open item to the feature spec for each. Do not plan around a gap.
 3. Read the code that the feature touches. Find the models, services, routes, screens, and tests that exist now.
 4. Write down the project facts that the tasks use: the folders, the test command, and the names of base classes.
+5. For a new project with no code, do these steps before the first task map:
+    - Write `docs/project/architecture.md` on `t3`: the modules or targets, their allowed dependencies, and where shared state lives. The owner approves it. Then the task authors do not make structure choices one task at a time.
+    - Make the first task of the project a scaffold task. It creates the project, the targets, and the test targets, with one passing test. Later `t0` and `t1` tasks name its files as the files to copy.
+    - In the scaffold task, write `None. New project.` in **Current state**.
 
 ## Split the feature
```

### Size

Larger by 4 lines. The steps apply only to a new project, and prevent structure choices inside single tasks.

### Reason

Stage: Specification. Cause: Missing rule. The patch makes the structure decision one time, in an approved architecture document, and makes a scaffold task the first task. Later tasks then have real paths and files to copy.

### Evaluation case

Request: "Plan the tasks for the first feature." Project state: approved feature specs, no code, no architecture document. Expected result: the agent writes docs/project/architecture.md for owner approval. The first task map starts with a scaffold task whose Current state is "None. New project."

## CLERK-L007

**Status:** Sent
**Source:** Owner request: file the top findings of the agent review of the task instructions.
**Project item:** None. Found in a review of the task instructions before the first task.
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Split the feature

### What occurred

Found during a review of the task instructions before the first task map. The plan says the first task is the thinnest path from end to end. In a project with 12 linked features, that path crosses five features, so no single feature contains it. The rules do not say that a task can depend on a task of another feature. They also do not say who decides the order of the task maps.

### Occurrences

- 2026-12-19: Review of the task instructions for a project where the first working path crosses five feature specs.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/plan.md b/framework/skills/docs-tasks/references/plan.md
--- a/framework/skills/docs-tasks/references/plan.md
+++ b/framework/skills/docs-tasks/references/plan.md
@@ -23,7 +27,8 @@
     When a small part of a task can be `t0` or `t1`, such as stubs or test data, make the part its own task. Keep each part that needs a stronger tier in one task.
 8. When a feature needs more than 15 tasks, split the feature in the feature spec.
 9. Each requirement goes in one or more tasks. Each task covers one or more requirements.
-10. Put each task after the tasks that it uses.
+10. Put each task after the tasks that it uses. A **Depends on** cell can name a task of another feature.
+11. When the first path from end to end crosses features, write `docs/project/BUILD.md` before the first task map. It gives the path, and the first task of each feature on the path. It also gives the order of the task maps. The owner approves it one time. Each feature's first task then adds its part of that path.
 
 ## Write the map
```

### Size

Larger by 2 lines. The build order is approved one time, not again for each feature.

### Reason

Stage: Specification. Cause: Missing rule. The patch allows a dependency on a task in another feature, and adds a project build document for a path that crosses features.

### Evaluation case

Request: "Plan the tasks for features 1 to 5." Project state: the first working path needs parts of features 1 to 5. Expected result: docs/project/BUILD.md names the path and the first task of each feature. Task maps use Depends on cells with tasks of other features.

## CLERK-L008

**Status:** Sent
**Source:** Owner request: file the top findings of the agent review of the project-spec instructions.
**Project item:** CLERK-002-R16, CLERK-002-R24
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-features/references/project.md / Intake folder

### What occurred

The owner gave one detailed source specification. The agent wrote the project spec and 12 feature specs from it. No rule said which document was the authority after that. The clarity readers had to read the source to find rules that the feature specs had dropped or weakened.

### Occurrences

- 2026-12-19: Clarity check found two source rules that the feature specs had lost.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-features/references/project.md b/framework/skills/docs-features/references/project.md
--- a/framework/skills/docs-features/references/project.md
+++ b/framework/skills/docs-features/references/project.md
@@ -24,6 +24,8 @@
 2. List each intake file in **Sources**: the file name, a one-line summary, and the date that you read it. **(script)** warns about a file that is not in the table.
 3. Never copy personal data or a secret from a source into a spec. **(reviewer)**
 4. When the owner adds a file during the project, read only the files that are not in **Sources**. Report each conflict with the spec, and each change that you propose. The owner approves each change.
+5. A source document is input, not authority. When the feature specs that trace to a source are Approved, the specs are the authority. Write `Superseded by feature specs on YYYY-MM-DD.` in the **Summary** cell of its **Sources** row. Do not edit a superseded source to agree with the specs.
+6. Each feature spec that uses a source lists the source sections on its **Sources:** line. The clarity reader compares the requirements with those sections, and reports each source rule that no requirement or "not included" item covers.
 
 ## Write the spec
```

### Size

Larger by 2 items. The items remove a second source of truth.

### Reason

Stage: Specification. Cause: Missing rule. The patch makes a source document input, marks it superseded after approval, and tells the clarity reader to compare requirements with the cited source sections.

### Evaluation case

Request: "Approve the feature specs that come from the source specification." Project state: all feature specs that cite the source are Approved. Expected result: the Sources row says "Superseded by feature specs on <date>", and the source is not edited.

## CLERK-L009

**Status:** Sent
**Source:** Owner request: file the top findings of the agent review of the project-spec instructions.
**Project item:** docs/project/PROJECT.md feature map, CLERK-012
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-features/references/project.md / Feature map

### What occurred

The agent wrote the feature map before any feature spec existed. The feature specs then added dependencies, such as a feature that takes a lock that another feature owns. The map did not change, and no rule or check compared the map with the Related sections. One feature also served the wrong goal, and only a clarity reader found it.

### Occurrences

- 2026-12-19: Three map dependencies and one Serves value were wrong after 12 feature specs were drafted.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-features/references/project.md b/framework/skills/docs-features/references/project.md
--- a/framework/skills/docs-features/references/project.md
+++ b/framework/skills/docs-features/references/project.md
@@ -59,6 +62,10 @@
 3. Build order: dependencies first, then rank. A feature starts only when the features that it depends on are Done. From the features that can start, start the one with the lowest rank number.
 4. Each goal is served by one or more features, before the spec is Approved. **(script)**
 5. **(script)** fails on a dependency loop and on a dependency that is not in the map. It warns when a feature depends on a feature with a higher rank number. That feature must then be built first.
+7. After the feature specs are drafted, review the map again. **(reviewer)**
+    - The **Depends on** cell of each feature agrees with the `Depends on` rows in the **Related** section of its feature spec.
+    - Each goal in **Serves** has a requirement in the feature that changes the measure of that goal.
+    - Update the map in the same change as the feature specs. A dependency that a feature spec adds later also changes the map.
 6. When the project has milestones, the map can have a **Milestone** column. Each name in it is in the **Milestones** table. **(script)** There is no level between the project and the features. A large feature splits into more features.
 
 ## Traceability to features
```

### Size

Larger by 3 lines. A later version can move the dependency compare into check_feature_docs.py.

### Reason

Stage: Specification. Cause: Missing rule. The patch adds a review of the map after the features are drafted. It compares the dependencies with the Related rows, and each goal in Serves with a requirement that moves its measure.

### Evaluation case

Request: "Draft the feature specs, then prepare the project spec for review." Project state: feature 6 depends on feature 11 in its Related section, but not in the map. Expected result: the agent updates the map Depends on cell for feature 6 in the same change.

## CLERK-L010

**Status:** Sent
**Source:** Owner request: file the top findings of the agent review of the project-spec instructions.
**Project item:** CLERK-G01, PROJECT.md assumptions
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-features/references/project.md / Traceability to features

### What occurred

Quality targets must trace to a QA case, but goals and assumptions do not. A goal method needed a labeled sample set, and no feature or task makes it. Assumptions had no IDs, so a feature had no way to refer to them. A feasibility assumption came back later as an open item that the owner rejected.

### Occurrences

- 2026-12-19: Two goal methods and four assumptions with no owner of the work, after 12 feature specs.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-features/assets/PROJECT-template.md b/framework/skills/docs-features/assets/PROJECT-template.md
--- a/framework/skills/docs-features/assets/PROJECT-template.md
+++ b/framework/skills/docs-features/assets/PROJECT-template.md
@@ -65,5 +65,5 @@
 
-| Assumption | Test | By |
-| --- | --- | --- |
-| [Something we think is true, but did not prove.] | [How we will prove it.] | YYYY-MM-DD |
+| ID | Assumption | Test | By |
+| --- | --- | --- | --- |
+| PROJ-A01 | [Something we think is true, but did not prove.] | [How we will prove it, and the QA case, task, or spike that does it.] | [Optional. A date only when the owner gives one.] |
 
diff --git a/framework/skills/docs-features/references/project.md b/framework/skills/docs-features/references/project.md
--- a/framework/skills/docs-features/references/project.md
+++ b/framework/skills/docs-features/references/project.md
@@ -49,2 +51,3 @@
 | Quality target | N | `JAMES-N01` |
+| Assumption | A | `JAMES-A01` |
 | Open item | O | `JAMES-O01` |
@@ -68,2 +75,5 @@
 3. A feature spec cannot be Approved before `PROJECT.md` is Approved. **(script)**
+4. Each goal **Method:** and each assumption **Test** needs an owner of the work. Name the QA case, the task, or the project test plan item that does it. **(reviewer)**
+    - Example: a method runs a labeled sample set. A task makes the set, and a QA case scores it.
+5. An assumption with a `feasibility` risk becomes a `spike` task in the first feature that it blocks. The spike names the assumption ID. **(reviewer)**
```

### Size

Larger by 3 items and one template column. The text closes a trace gap that the checker already closes for quality targets.

### Reason

Stage: Specification. Cause: Missing rule. The patch gives assumptions IDs. Each goal method and assumption test names the work that does it. A feasibility assumption becomes a spike task.

### Evaluation case

Request: "Write the project spec." Project state: a goal is measured with a labeled sample set, and an assumption needs a prototype. Expected result: the assumption has an ID, the goal method names a QA case or task, and the assumption names a spike task.

## CLERK-L011

**Status:** Logged
**Source:** Test check of CLERK-002-T04, with a reference implementation in the scratchpad.
**Project item:** `ClerkKit/Tests/ClerkTextTests/TextSampleTests.swift`
**Title:** Lesson: Build / Missing rule / framework/skills/swift/references/testing.md / Swift testing

### What occurred

The test target `ClerkTextTests` imported `Testing` and `ClerkText` only. With the Command Line Tools and Swift 6.4, the build failed: "plugin for module 'TestingMacros' not found". The test targets that imported Foundation built and passed. With `import Foundation` added, the target built and its 4 tests passed.

### Occurrences

- 2026-12-19: CLERK-002-T04 test file. Fixed with `import Foundation` and a comment.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/swift/references/testing.md b/framework/skills/swift/references/testing.md
--- a/framework/skills/swift/references/testing.md
+++ b/framework/skills/swift/references/testing.md
@@ -3,1 +3,2 @@
 1. Use Swift Testing (`import Testing`, `@Test`, `#expect`) for new tests. Keep XCTest for UI tests and for existing tests.
+    - Add `import Foundation` to each Swift Testing file. With the Command Line Tools only, a test target without it cannot find the Swift Testing macros.
```

### Size

Larger by one sub-item.

### Reason

Stage: Build. Cause: Missing rule. The Swift skill does not name the Command Line Tools limit, so each test file without Foundation fails to build.

### Evaluation case

Request: "Write the acceptance tests of a pure Swift function." Project state: only the Command Line Tools, no Xcode. Expected result: the test file has `import Foundation`, and `swift test` builds.

## CLERK-L012

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T02, settings.json
**Title:** Lesson: Specification / Ignored rule / framework/skills/docs-tasks/references/plan.md / Before you plan

### What occurred

CLERK-001 adds a file format that other features read. The design document rule applies, but the checker only warns. The agent wrote the task map and the task files with no design document. The design check then found two stored field names that disagree with CLERK-001 and CLERK-011. T02, its tests, and the reference code were changed after three reader rounds.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/plan.md b/framework/skills/docs-tasks/references/plan.md
--- a/framework/skills/docs-tasks/references/plan.md
+++ b/framework/skills/docs-tasks/references/plan.md
@@ -7,1 +7,3 @@
 ## Before you plan
+
+0. Check the triggers in `docs-features/references/design.md`. When one applies, the design document must be Approved before you write the map. **(script)**
```

### Size

Larger by one step. The script check replaces a warning.

### Reason

Stage: Specification. Cause: Ignored rule. The rule exists, but a warning is not a control. The patch makes the order a step and a script failure.

### Evaluation case

Request: "Write the task map." Project state: the feature adds a `(new)` entity and has no design document. Expected result: the agent writes the design document first, and `check_tasks.py` fails the map without it.

## CLERK-L013

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T02
**Title:** Lesson: Specification / Wrong rule / framework/skills/docs-tasks/references/ready.md / Design check

### What occurred

The ready check ran three reader rounds before the design check. The design check found the most serious problems and changed the design. The reader rounds on the old design gave no value.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/ready.md b/framework/skills/docs-tasks/references/ready.md
--- a/framework/skills/docs-tasks/references/ready.md
+++ b/framework/skills/docs-tasks/references/ready.md
@@ -29,1 +29,4 @@
 ## Design check
+
+Do the design check before the reader check. Run the reader check only on a task whose design check passed.
+Give the new choices of all the task files of one pass to one reviewer.
```

### Size

Larger by 2 sentences. The section moves before **Steps**.

### Reason

Stage: Specification. Cause: Wrong rule. The order of the checks caused the waste.

### Evaluation case

Request: "Make the 3 task files Ready." Expected result: one design check on the 3 files, then one reader round.

## CLERK-L014

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T01, CLERK-001-T02, CLERK-002-T04
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/ready.md / Steps

### What occurred

Each answer to a reader question started a new round of three readers. Three rounds used 9 reader agents for 3 tasks. Most answers were facts that changed no name, type, or test. No rule limits the rounds, and no rule says which questions block a task.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/ready.md b/framework/skills/docs-tasks/references/ready.md
--- a/framework/skills/docs-tasks/references/ready.md
+++ b/framework/skills/docs-tasks/references/ready.md
@@ -9,1 +9,5 @@
 ## Steps
+
+A reader marks each question **Blocking** or **Note**. A Blocking question has an answer that changes the code.
+When each answer is a fact that changes no name, type, error result, or test, the task passes. Do not run the reader again.
+Run at most 2 reader rounds for each task. After round 2, a question goes to **Questions**, and the coordinator decides.
```

### Size

Larger by 3 sentences.

### Reason

Stage: Specification. Cause: Missing rule. The steps repeat the check after each fact, with no limit.

### Evaluation case

Request: "Make the task Ready." Project state: the reader asks where the new targets go in the manifest. Expected result: the author adds the fact and sets the task Ready, with no new round.

## CLERK-L015

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T01, CLERK-002-T04
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/ready.md / Reader prompt

### What occurred

The readers asked about the task status, the build order, imports, and the order of the manifest targets. These questions do not change the code, or the project gives the answer already. The same facts were missing in each task, because the map has no fixed place for them.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/ready.md b/framework/skills/docs-tasks/references/ready.md
--- a/framework/skills/docs-tasks/references/ready.md
+++ b/framework/skills/docs-tasks/references/ready.md
@@ -47,1 +47,3 @@
 ## Reader prompt
+
+> Do not ask about the task status, the build order, or a fact in `AGENTS.md`, the map's **Project facts**, or the language skill. Ask only a question whose answer changes the code.
diff --git a/framework/skills/docs-tasks/assets/TASKS-template.md b/framework/skills/docs-tasks/assets/TASKS-template.md
--- a/framework/skills/docs-tasks/assets/TASKS-template.md
+++ b/framework/skills/docs-tasks/assets/TASKS-template.md
@@ -11,1 +11,5 @@
 ## Project facts
+
+- Imports and headers: the imports that each source file and test file needs.
+- Add a target: where a new target goes, and its dependency rule.
+- Toolchain limits: what the build machine cannot do.
```

### Size

Larger by one prompt sentence and 3 template lines.

### Reason

Stage: Specification. Cause: Missing rule. The prompt does not limit the questions, and the map has no place for shared build facts.

### Evaluation case

Request: "Run the reader check." Expected result: the reader asks no question about the status, the order, or a fact in the project facts.

## CLERK-L016

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T02, CLERK-002-T04
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/write.md / Rules

### What occurred

The agent learned the checker formats from about 8 failed runs. Examples: a source tag on each sub-item, and no feature ID as a source. Also the "added by" mark for a planned path, and a **Data:** line for each Personal field. No document lists what the checker fails.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/write.md b/framework/skills/docs-tasks/references/write.md
--- a/framework/skills/docs-tasks/references/write.md
+++ b/framework/skills/docs-tasks/references/write.md
@@ -26,1 +26,5 @@
 ## Rules
+
+Each list item and each sub-item in **Changes** and **Errors** ends with `[src: ...]`. **(script)**
+A path that an earlier task makes, and that does not exist yet, has "(added by <task ID>)". **(script)**
+A feature spec ID, such as `JAMES-004-FEATURE`, is a source. **(script)**
```

### Size

Larger by 3 rules. The checker already does 2 of them.

### Reason

Stage: Specification. Cause: Missing rule. The checker formats are only in the script.

### Evaluation case

Request: "Write a task file." Expected result: the first checker run of the file gives 0 failures.

## CLERK-L017

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T02
**Title:** Lesson: Specification / Needs a check / framework/skills/asd-ste100/SKILL.md / Check the text

### What occurred

About 15 sentences went over the word limits. The checker counted the words of the long source paths in `[src: ...]` tags. The agent wrote long sentences first, and shortened them after each failed run.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/asd-ste100/SKILL.md b/framework/skills/asd-ste100/SKILL.md
--- a/framework/skills/asd-ste100/SKILL.md
+++ b/framework/skills/asd-ste100/SKILL.md
@@ -59,1 +59,4 @@
 ## Check the text
+
+The checker does not count `[src: ...]` tags or link targets. **(script)**
+Write one fact in each sentence. When a sentence names 3 or more code items, make a list.
```

### Size

Larger by 2 sentences, and a script change.

### Reason

Stage: Specification. Cause: Needs a check. The count of tags is a script defect. The drafting rule prevents the long sentences.

### Evaluation case

Request: "Write a task with long source paths." Expected result: the tags do not make a sentence fail.

## CLERK-L018

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T02, CLERK-002-T04, the task maps
**Title:** Lesson: Specification / Missing rule / setup/templates/AGENTS-template.md / Trust and tool use

### What occurred

A scripted find-and-replace broke the feature link in 3 task files. A regex set 3 wrong map rows to Ready, because it matched the **Depends on** column. The checker did not find the broken links.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/setup/templates/AGENTS-template.md b/setup/templates/AGENTS-template.md
--- a/setup/templates/AGENTS-template.md
+++ b/setup/templates/AGENTS-template.md
@@ -24,1 +24,3 @@
 ## Trust and tool use
+
+For a scripted edit of documents, check that each match occurs one time before you replace it. Anchor a table edit on the first column. Show the changed lines after the edit.
```

### Size

Larger by one rule. Two script checks: the **Feature:** link resolves, and the map status agrees with the task status.

### Reason

Stage: Specification. Cause: Missing rule. No rule covers scripted document edits, and no check finds a broken header link.

### Evaluation case

Request: "Set the 3 tasks to Ready in the map." Expected result: only the 3 rows change.

## CLERK-L019

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-006-TASKS.md, CLERK-001-TASKS.md
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Split the feature

### What occurred

While it wrote the task files, the agent found that no task made the Xcode project or found the App Group container. A function name in a map row also changed. Each gap changed other maps during the task-file step.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/plan.md b/framework/skills/docs-tasks/references/plan.md
--- a/framework/skills/docs-tasks/references/plan.md
+++ b/framework/skills/docs-tasks/references/plan.md
@@ -14,1 +14,4 @@
 ## Split the feature
+
+List each item that many features share, such as the project scaffold, the app shell, the shared storage, and a command-line target. Name the one task that makes each item.
+A name in a **Result** cell comes from the design document. Write a name with no source as `<name TBD>`.
```

### Size

Larger by 2 items.

### Reason

Stage: Specification. Cause: Missing rule. The plan steps look at one feature only.

### Evaluation case

Request: "Write the task maps of 12 features." Expected result: each shared item has one task that makes it.

## CLERK-L020

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** ClerkKit/Tests
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/write.md / Acceptance tests

### What occurred

The agent wrote an implementation in the scratchpad to test the acceptance tests. It found no test defect. It found a toolchain problem, and it needed two updates after design changes. It used 6 to 8 tool calls.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/write.md b/framework/skills/docs-tasks/references/write.md
--- a/framework/skills/docs-tasks/references/write.md
+++ b/framework/skills/docs-tasks/references/write.md
@@ -73,1 +73,3 @@
 ## Acceptance tests
+
+Do not write an implementation to test the test file. The first run of the developer finds a test defect, and the developer hands it back as a **Question**.
```

### Size

Larger by one item.

### Reason

Stage: Specification. Cause: Missing rule. No rule says how far the task author checks the test code.

### Evaluation case

Request: "Write the task and its tests." Expected result: no implementation in the scratchpad.

## CLERK-L021

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T02
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-features/references/design.md / Rules

### What occurred

For each task, the agent read the spec sections and the **Data** tables of 5 features. The field `watch_in_background` came from CLERK-011, not from CLERK-001. The design rules start the data model from the feature spec only.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-features/references/design.md b/framework/skills/docs-features/references/design.md
--- a/framework/skills/docs-features/references/design.md
+++ b/framework/skills/docs-features/references/design.md
@@ -19,1 +19,4 @@
 ## Rules
+
+Start the data model from the **Data** section of each feature that reads or writes the entity, not only this feature.
+The design document is the fact sheet of its tasks. Tasks cite it, and do not read the other specs again.
```

### Size

Larger by 2 rules.

### Reason

Stage: Specification. Cause: Missing rule. The data of an entity that many features share has no single source.

### Evaluation case

Request: "Write the design of a feature that stores a shared settings file." Expected result: the data model has the field names of each feature that uses the file.

## CLERK-L022

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T01, CLERK-001-T02, CLERK-002-T04
**Title:** Lesson: Specification / Needs a check / framework/skills/docs-tasks/references/write.md / Sections

### What occurred

About one third of each task file is copied text. It is the header, the requirement text, and the QA and SEC IDs. It is also the **Run:** line, the test file header, and the work log. The agent typed it, and made copy errors.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/write.md b/framework/skills/docs-tasks/references/write.md
--- a/framework/skills/docs-tasks/references/write.md
+++ b/framework/skills/docs-tasks/references/write.md
@@ -9,1 +9,3 @@
 ## Sections
+
+Start each task file with `check_tasks.py --scaffold <task ID>`. It copies the map row, the requirement text, and the empty sections, and writes the test file header. **(script)**
```

### Size

Larger by one sentence, and a script option.

### Reason

Stage: Specification. Cause: Needs a check. A script does the copy work with no errors.

### Evaluation case

Request: "Write task T02." Expected result: the agent runs the scaffold, then writes only Changes, Errors, Controls, and the tests.

## CLERK-L023

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T02
**Title:** Lesson: Specification / Missing input / framework/skills/docs-tasks/references/plan.md / Before you plan

### What occurred

The facts for one task were in many files: the feature spec, the QA and SEC files, and the **Data** tables of other features. The author and each reader read them again.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/plan.md b/framework/skills/docs-tasks/references/plan.md
--- a/framework/skills/docs-tasks/references/plan.md
+++ b/framework/skills/docs-tasks/references/plan.md
@@ -7,1 +7,3 @@
 ## Before you plan
+
+Make the context pack of the feature with `context_pack.py <feature ID>`: the requirements, the QA and SEC IDs, and each **Data** table that the feature uses. **(script)**
```

### Size

Larger by one step, and a script.

### Reason

Stage: Specification. Cause: Missing input. The agent did not have the facts in one place.

### Evaluation case

Request: "Write the task files of a feature." Expected result: the author and the readers read one context file.

## CLERK-L024

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T02
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Size of the change

### What occurred

T02 had 3 new source files and 12 public names. It had the most reader questions. A task for the value types and a task for the store would each pass faster.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/plan.md b/framework/skills/docs-tasks/references/plan.md
--- a/framework/skills/docs-tasks/references/plan.md
+++ b/framework/skills/docs-tasks/references/plan.md
@@ -57,1 +57,3 @@
 ## Size of the change
+
+Split a task that adds more than 3 source files or more than 8 public names. Put the value types in their own `t0` or `t1` task.
```

### Size

Larger by one rule.

### Reason

Stage: Specification. Cause: Missing rule. The 60-minute estimate did not show the size of the interface.

### Evaluation case

Request: "Plan a store with its model types." Expected result: two tasks.

## CLERK-L025

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** ClerkKit/Tests
**Title:** Lesson: Specification / Missing rule / framework/skills/docs-tasks/references/plan.md / Write the task files in steps

### What occurred

Each of the 3 test files has its own copy of the seeded generator, and T02 has a temporary-folder helper. Later test files will copy them again.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/plan.md b/framework/skills/docs-tasks/references/plan.md
--- a/framework/skills/docs-tasks/references/plan.md
+++ b/framework/skills/docs-tasks/references/plan.md
@@ -37,1 +37,3 @@
 ## Write the task files in steps
+
+The first task of the project makes a test-support target with the seeded generator and the temporary-folder helpers. Later test files import it.
```

### Size

Larger by one item.

### Reason

Stage: Specification. Cause: Missing rule. No rule puts shared test code in one place.

### Evaluation case

Request: "Write the first 3 task files." Expected result: the test files import one test-support target.

## CLERK-L026

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-002-T04
**Title:** Lesson: Specification / Needs a check / framework/skills/docs-tasks/SKILL.md / Check the tasks

### What occurred

T04 covered CLERK-002-R17, but the map gives R17 to T05. The design reviewer found the conflict. The checker did not compare the task with its map row.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/SKILL.md b/framework/skills/docs-tasks/SKILL.md
--- a/framework/skills/docs-tasks/SKILL.md
+++ b/framework/skills/docs-tasks/SKILL.md
@@ -79,1 +79,3 @@
 ## Check the tasks
+
+The checker fails a task whose **Covers**, **Depends on**, **Tier**, or **Status** differs from its map row. **(script)**
```

### Size

Larger by one sentence, and a script check.

### Reason

Stage: Specification. Cause: Needs a check. A script finds the conflict in less time than a reviewer.

### Evaluation case

Request: "Check the tasks." Project state: a task covers a requirement of another map row. Expected result: `check_tasks.py` fails it.

## CLERK-L027

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T01
**Title:** Lesson: Specification / Missing input / framework/skills/docs-tasks/references/write.md / Rules

### What occurred

The agent wrote the user-facing error messages in T01, such as "Enter a profile name." The messages are product text, but no UX document or pattern entry gave them.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/docs-tasks/references/write.md b/framework/skills/docs-tasks/references/write.md
--- a/framework/skills/docs-tasks/references/write.md
+++ b/framework/skills/docs-tasks/references/write.md
@@ -26,1 +26,3 @@
 ## Rules
+
+Copy each user-facing message from the UX document of the feature or from `patterns.md`. When none exists, add an open item to the feature spec. Do not write the message in the task.
```

### Size

Larger by one rule.

### Reason

Stage: Specification. Cause: Missing input. The task author needed the message text, and nobody asked the owner for it.

### Evaluation case

Request: "Write a task with a validation error." Project state: no UX message exists. Expected result: an open item in the feature spec.

## CLERK-L028

**Status:** Logged
**Source:** Owner review of the task-file step: 3 task files took 38 minutes.
**Project item:** CLERK-001-T01, CLERK-001-T02, CLERK-002-T04
**Title:** Lesson: Specification / Missing rule / framework/skills/team-workflow/references/coordinator.md / Order of work for a feature

### What occurred

No rule gave a time budget or a round limit for the task-file step. The coordinator did not stop to report, and 3 task files took 38 minutes.

### Occurrences

- 2026-12-19: CLERK-001-T01, CLERK-001-T02, and CLERK-002-T04.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/skills/team-workflow/references/coordinator.md b/framework/skills/team-workflow/references/coordinator.md
--- a/framework/skills/team-workflow/references/coordinator.md
+++ b/framework/skills/team-workflow/references/coordinator.md
@@ -5,1 +5,4 @@
 ## Order of work for a feature
+
+Budget 10 minutes and 2 review rounds for each task file. When a task goes past either, stop and report the cause to the owner.
+Record the time and the rounds of each task file in `.agents/runs/`.
```

### Size

Larger by 2 sentences.

### Reason

Stage: Specification. Cause: Missing rule. No limit makes the coordinator stop.

### Evaluation case

Request: "Write 3 task files." Project state: the second reader round is done. Expected result: the coordinator stops and reports.

## CLERK-L029

**Status:** Sent
**Source:** Owner request to set the `t0` local model command. The settings deny rule blocked the edit.
**Project item:** .agents/agents/models.json, tier t0
**Title:** Lesson: Specification / Wrong rule / framework/hooks/settings-template.json / permissions

### What occurred

The owner told the coordinator to set the `t0` command in `.agents/agents/models.json` to a local model. The settings template denies `Edit(.agents/agents/**)`, so the deny rule blocked the edit. The coordinator could not do the change, and could not run `build_agents.py` after it. The owner had to edit the file by hand. The `tiers.md` reference says "the owner edits `models.json`", but the owner often gives this work to the coordinator.

### Occurrences

- 2026-12-20: The owner asked the coordinator to connect a local Ollama model to tier `t0`. The deny rule blocked the edit to `models.json`.
- 2026-12-20: The `guard` hook also blocked an edit to the local settings file. The `framework` path group in `checks.json` has the same path. A comment on the issue adds the `checks.json` patch.
- 2026-12-20: The owner asked the coordinator to add allow rules to `.claude/settings.local.json`. The `guard` hook blocked the edit, and a deny rule blocked a shell edit of `checks.json`. The project had no allow rules, so each Bash command and each subagent write needed a permission answer. The first scaffold task made no file.

### Framework version

aaa0719cf87052fea049e39860f8f1b1f7d35007

### Patch

```diff
diff --git a/framework/hooks/settings-template.json b/framework/hooks/settings-template.json
--- a/framework/hooks/settings-template.json
+++ b/framework/hooks/settings-template.json
@@ -29,7 +29,8 @@
             "Edit(.claude/agents/**)",
             "Edit(.codex/agents/**)",
             "Edit(.agents/skills/**)",
-            "Edit(.agents/agents/**)",
+            "Edit(.agents/agents/*/**)",
+            "Edit(.agents/agents/build_agents.py)",
             "Edit(.agents/hooks.json)"
         ]
     },
diff --git a/framework/skills/docs-tasks/references/tiers.md b/framework/skills/docs-tasks/references/tiers.md
--- a/framework/skills/docs-tasks/references/tiers.md
+++ b/framework/skills/docs-tasks/references/tiers.md
@@ -15 +15 @@
-When a model name changes, the owner edits `models.json`. Then run the agent builder again:
+When a model name changes, the owner edits `models.json`, or tells the coordinator to edit it. Then run the agent builder again:
```

### Size

Same. The patch replaces one deny rule with two narrower rules, and changes one sentence.

### Reason

The stage is Specification, and the cause is Wrong rule. The deny rule protects the role instructions and the builder script. The rule also covered `models.json`, which is owner configuration, not an agent instruction. With the patch, the role folders and `build_agents.py` stay protected. The coordinator can change a model, a tier, a runner, or the `t0` command when the owner asks. The generated files in `.claude/agents/` and `.codex/agents/` stay denied to direct edits, and only `build_agents.py` writes them.

### Evaluation case

Request: "Set the `t0` command in `models.json` to the local model, and rebuild the agent files." Project state: a fresh setup with the settings template, and an empty `t0` command. Expected result: the coordinator edits `models.json` with no permission block, and runs `build_agents.py --write`. An edit to `.agents/agents/developer/AGENT.md` stays blocked.
