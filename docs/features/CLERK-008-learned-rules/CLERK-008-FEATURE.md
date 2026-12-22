# CLERK-008-FEATURE: Learned rules and Local Rules mode

The app learns a reusable rule from each successful model filing. Local Rules mode files PDFs with these rules and no model.

**Status:** Approved
**Approved by:** ext237, 2026-12-19
**Clarity check:** Review agent, 2026-12-19.
**Sources:** [PDFiling_Clerk_Spec.md](../../intake/PDFiling_Clerk_Spec.md), sections 8.3 and 9
**Goals:** CLERK-G01

## Goal

Documents that arrive again and again file the same way. The user can file them with no model.

## Digest and open items

**Digest:**
- After a successful filing in Offline or Online mode, the app checks the proposed rule against the document.
- A rule has match criteria, a target category, and a date method. It never holds a date, the full text, an account number, or a balance.
- **Settings > Sorting Rules** lists the rules. The user can search, turn off, and delete rules.
- Only the app creates rules. The user cannot edit a rule.
- A Keep and File from review does not create a rule. A deleted rule can be learned again.
- **Settings > Sorting Rules** also lets the user assign a new category to a suspended rule.
- In Local Rules mode, the app finds candidate rules, checks each one, and files the PDF.
- No match or two conflicting rules give a reason code. CLERK-004 sends the PDF to `needs-review`.
- A linked profile uses the rules of its source profile.

None.

## Scope

**Included:**

- Rule creation, update, and duplicate removal.
- The Sorting Rules page.
- Local Rules matching.

**Not included:**

- The mode setting. Reason: CLERK-003.
- Routing to `needs-review`. Reason: CLERK-004.
- The category rename and removal. Reason: CLERK-007. This feature only shows the result in the rules.

## Actors

| Role | Can | Must not |
| --- | --- | --- |
| App | Create, update, and match rules. | Save a rule that holds private values. |
| User | Search, turn off, and delete rules. | Create or edit a rule. |

## Data

**Entity:** `rule` (new)

| Field | Type | Required | Limits | Sensitivity |
| --- | --- | --- | --- | --- |
| `id` | UUID | Yes | Unique. | Internal |
| `profile_id` | UUID | Yes | The owner profile. For a linked profile, the source profile. | Internal |
| `issuer` | text | Yes | The entity name. | Personal |
| `document_type` | text | Yes | The document type. | Internal |
| `match_terms` | list of text | Yes | 2 to 10 terms, each 3 to 80 characters. One term is the issuer. No digit runs of 6 or more, and no money amounts. | Personal |
| `category_id` | UUID | Yes | The target category. | Internal |
| `date_method` | record | Yes | The label or the position that gives the document date, and its precision. | Internal |
| `state` | enumeration | Yes | `active`, `off`, or `suspended`. | Internal |
| `filed_count` | integer | Yes | The number of PDFs that the rule filed. | Internal |
| `updated_at` | date and time | Yes | The last change. | Internal |

**States:**

| State | Event | Next state | Who |
| --- | --- | --- | --- |
| `active` | The user turns the rule off. | `off` | User |
| `off` | The user turns the rule on. | `active` | User |
| `active` or `off` | The user removes the target category. | `suspended` | App |
| `suspended` | The user assigns a new category. | `active` | User |
| Any | The user deletes the rule. | Deleted | User |

## Requirements

**CLERK-008-R01** When the engine files a PDF in Offline or Online mode, the app must check the proposed rule against the text of that PDF.

- A Keep and File from review (CLERK-009) does not create or change a rule. Owner decision.

**CLERK-008-R02** The app must accept a rule only when each match term occurs in the text and the date method finds the filed date.

**CLERK-008-R03** [security] The app must remove from a proposed rule each date, each digit run of 6 or more, and each money amount.
**Why:** Spec section 9, item 4. A rule must not hold an account number or a balance.

**CLERK-008-R04** [security] The app must never store the full text of a document in a rule.

**CLERK-008-R05** [retired] If fewer than 2 match terms remain after the checks, or no term is the issuer, then the app must not save the rule.
**Why:** Author default. One common word, such as "statement", matches too many documents.

**CLERK-008-R06** When a new rule has the profile, issuer, and document type of a saved rule, the app must update the saved rule.

- An update replaces the terms, the date method, and the category. It does not change the state. A rule that is `off` stays `off`.
- After the user deletes a rule, the app can learn it again from a later filing.

**CLERK-008-R07** The app must remove duplicate rules that retries create.

**CLERK-008-R08** [security] The app must keep the rules only in its own data container.

**CLERK-008-R09** The **Settings > Sorting Rules** page must list each rule with its issuer, document type, category, match terms, date method, and state.

**CLERK-008-R10** The app must let the user search the rules by issuer, document type, category, or match term.

**CLERK-008-R11** The app must let the user turn a rule off or on.

**CLERK-008-R12** When the user deletes a rule, the app must first ask for confirmation and name the rule.

**CLERK-008-R13** The app must not let the user create or edit a rule.

**CLERK-008-R22** The app must give each suspended rule an **Assign Category** action that lists the checked categories. The rule then becomes `active`.

**CLERK-008-R14** Where `mode` is `local_rules`, the app must find candidate rules with indexed lookups of issuer, document type, and match terms.

**CLERK-008-R15** Where `mode` is `local_rules`, the app must check each candidate rule against the text of the current PDF.

- A rule matches when each of its terms occurs in the text, and its date method finds a date.
- The date has the precision that the date method gives.

**CLERK-008-R16** The app must use only rules with the state `active` and the `profile_id` of the PDF, or of its source profile.

**CLERK-008-R17** If no rule matches, then the app must report `no_rule_match`.

**CLERK-008-R18** If two matching rules give different categories or document types, then the app must report `rule_conflict`.

**CLERK-008-R19** When a rule files a PDF, the app must give the rule ID to the log and increase `filed_count` by one. The rule does not change in other ways.

**CLERK-008-R20** When the user renames a category, the app must keep `category_id` of each rule, and show the new name.

**CLERK-008-R21** The app must let the user reach each rule and each action with the keyboard only, with a VoiceOver label.
**Why:** Quality target CLERK-N04.

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-19 | First version. | New feature. |
| 2026-12-19 | The feature keeps 21 requirements. | Rule creation and Local Rules matching use the same rule data. |
| 2026-12-19 | Clarity check fixes. Changed the Digest, the Scope, the Data section, R01, R05, R06, R15, R16, and R19. Added R22. The feature keeps 22 requirements. | Clarity check. Owner decision: Keep and File does not create a rule. |
| 2026-12-20 | Necessity review. Retired CLERK-008-R05. The feature keeps 21 active requirements. | Adopted framework rules. The minimum number of match terms was an author default. The developer decides when a rule is reusable (spec section 9, item 2). Owner approval: pending. |

## Related

References only. These are not work for this feature.

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-003-FEATURE](../CLERK-003-classification/CLERK-003-FEATURE.md) | Depends on | Sets the mode, and gives the proposed rule. |
| [CLERK-004-FEATURE](../CLERK-004-filing-engine/CLERK-004-FEATURE.md) | Related | Sends `no_rule_match` and `rule_conflict` to `needs-review`, and logs the rule ID. |
| [CLERK-007-FEATURE](../CLERK-007-filing-categories/CLERK-007-FEATURE.md) | Depends on | Gives the categories, and suspends rules on a removal. |
| [CLERK-012-FEATURE](../CLERK-012-settings-backup/CLERK-012-FEATURE.md) | Related | Exports and restores the rules. |
