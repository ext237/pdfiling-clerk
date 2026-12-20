# CLERK-ADR-004: Model clients with URLSession and no vendor SDK

`ClerkClassify` calls Ollama and each hosted service with `URLSession`, with one small client for each API.

**Status:** Accepted
**Accepted by:** ext237, 2026-12-19
**Replaces:** None.
**Replaced by:** None.
**Stated in:** [architecture.md](../architecture.md), "Model clients"

## Problem

The app supports Ollama, Anthropic, OpenAI, Gemini, and an OpenAI-compatible URL (CLERK-003-R06). Each request sends only the text sample, the category names, and the name lists (CLERK-003-R10). Each vendor SDK is a new dependency.

## Options

### Option 1: One `ModelClient` protocol, with a `URLSession` client for each API

- Gains: No new package. The code controls each field that leaves the Mac. One protocol makes the mock for tests simple.
- Costs: The team follows each API change.

### Option 2: The vendor SDKs

- Gains: The vendors follow their API changes.
- Costs: Four new dependencies. Less control of what each request sends.

## Decision

Option 1. The requests are small and the same in shape. A direct client shows each field that leaves the Mac, which the security requirements need.

## Effects

| Area | Effect |
| --- | --- |
| Security | Only `ClerkClassify` uses the network. A test checks that each request has only the allowed fields. |
| Performance | None |
| Operations | An API change needs a code change. |
| Accessibility | None |

## Going back

Replace one client with a vendor SDK behind the same protocol. Cost: one client at a time.

## Links

- Requirements: CLERK-003-R02, CLERK-003-R06, CLERK-003-R10, CLERK-003-R17.
- Tests: CLERK-003-Q03, CLERK-003-S02, CLERK-003-S04.
- Discussion: None.
