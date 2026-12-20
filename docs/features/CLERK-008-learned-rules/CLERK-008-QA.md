# CLERK-008-QA: Learned rules and Local Rules mode

The acceptance tests for rule learning and Local Rules filing, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- Synthetic monthly statements from 3 issuers, 4 months each.
- A mock classifier that gives results and proposed rules.

## Cases

**CLERK-008-Q01** Rule from a model filing

**Covers:** CLERK-008-R01, CLERK-008-R02, CLERK-008-R03, CLERK-008-R04, CLERK-008-R05
**Type:** Automated
**Preconditions:** Offline mode with the mock.

1. File the March statement of issuer A. The mock also proposes an account number, a balance, a date, and the page text.
2. File a PDF where the mock proposes a term that is not in the text.

**Expected:** Step 1 saves a rule with the issuer terms and the date method, and with none of the private values. Step 2 saves no rule.

**CLERK-008-Q02** Update and duplicates

**Covers:** CLERK-008-R06, CLERK-008-R07
**Type:** Automated
**Preconditions:** A rule for issuer A, statement.

1. File the April statement of issuer A.
2. Let the mock fail once, then succeed, for the next statement.

**Expected:** One rule for issuer A, statement, stays after each step.

**CLERK-008-Q03** Sorting Rules page

**Covers:** CLERK-008-R08, CLERK-008-R09, CLERK-008-R10, CLERK-008-R11, CLERK-008-R12, CLERK-008-R13
**Type:** Automated UI test
**Preconditions:** 3 rules.

1. Open **Settings > Sorting Rules**. Search for issuer B.
2. Turn the rule off. Delete the rule.

**Expected:** Each rule shows its fields. The search shows only issuer B. The delete asks for confirmation with the rule name. No control creates or edits a rule. The rules are only in the app data container.

**CLERK-008-Q04** Local Rules filing

**Covers:** CLERK-008-R14, CLERK-008-R15, CLERK-008-R16, CLERK-008-R19
**Type:** Automated
**Preconditions:** Local Rules mode. Rules for issuers A and B. The rule of B is off.

1. File the June statements of A and B.

**Expected:** The app sends no model request. A is filed with its rule, and the log has the rule ID. `filed_count` adds 1. B is not filed with its rule.

**CLERK-008-Q05** No match and conflict

**Covers:** CLERK-008-R17, CLERK-008-R18
**Type:** Automated
**Preconditions:** Local Rules mode. Two rules match issuer C with different categories.

1. File a PDF from a new issuer.
2. File a PDF from issuer C.

**Expected:** Step 1 reports `no_rule_match`. Step 2 reports `rule_conflict`. Both PDFs go to `needs-review`.

**CLERK-008-Q06** Category rename

**Covers:** CLERK-008-R20
**Type:** Automated
**Preconditions:** A rule for `Water`.

1. Rename `Water` to `Water Bills`. File a matching PDF in Local Rules mode.

**Expected:** The rule shows `Water Bills`, and the PDF goes there.

**CLERK-008-Q07** Keyboard and VoiceOver

**Covers:** CLERK-008-R21
**Type:** Manual
**Preconditions:** VoiceOver is on.

1. With the keyboard only, search, turn off, and delete a rule.

**Expected:** Each action works. VoiceOver reads each label.

**CLERK-008-Q08** Rule quality, updates, and assign

**Covers:** CLERK-008-R05, CLERK-008-R06, CLERK-008-R22
**Type:** Automated
**Preconditions:** A rule for issuer A that is `off`. A suspended rule for issuer B.

1. The mock proposes a rule with only the term "statement".
2. File a new statement of issuer A with a different category.
3. Delete the rule of A. File the next statement of A.
4. Assign `Banks` to the rule of B.

**Expected:** Step 1 saves no rule. Step 2 replaces the terms and the category, and the rule stays `off`. Step 3 creates a new rule. In step 4, the rule of B is `active` with `Banks`.

**CLERK-008-Q09** Keep and File and linked profiles

**Covers:** CLERK-008-R01, CLERK-008-R16
**Type:** Automated
**Preconditions:** Profile B links to A. A has a rule for issuer C. Local Rules mode.

1. File a PDF of issuer C in B.
2. Keep and File a needs-review PDF with corrected details.

**Expected:** Step 1 files the PDF with the rule of A. Step 2 creates no rule.

## Results

One row for each run of each case. Add new rows at the end.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-008-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
