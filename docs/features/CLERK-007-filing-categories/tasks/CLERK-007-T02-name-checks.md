# CLERK-007-T02: Name checks

**Status:** Ready
**Feature:** [CLERK-007](../CLERK-007-FEATURE.md)
**Covers:** CLERK-007-R09, CLERK-007-R10, CLERK-007-R12, CLERK-007-R13, CLERK-007-R14, CLERK-007-R23, CLERK-007-R28, CLERK-007-R29, CLERK-007-S01, CLERK-007-S02, CLERK-007-S03
**Subtasks:** [SUB1](CLERK-007-T02-SUB1-name-match.md) (match), [SUB2](CLERK-007-T02-SUB2-name-rules.md) (rules)

## Goal

`CategoryName.check(_:in:)` matches a proposed name with the existing categories, and checks a new name against the rules. It does no I/O.

## Setup (supervisor, done before the subtasks)

Stub `ClerkKit/Sources/ClerkModel/CategoryName.swift` with the public types, and the tests `ClerkKit/Tests/ClerkModelTests/CategoryNameTests.swift`.

## Developer choices

The feature asks for a refusal of "a money amount" and of an unsafe name, without a rule. This task uses: a currency sign next to a digit, a number with 2 decimals, or a number next to a currency code, is money. A name that starts with `.`, or has `/`, `:` or a control character, is unsafe.

## Done when

Both subtasks are Done.
