# CLERK-013-FEATURE: Ollama address and connection status

Settings finds the local Ollama and its models, shows whether it answers, and lets the user give another address on this Mac.

**Status:** Approved
**Approved by:** ext237, 2026-12-23
**Sources:** Owner request, 2026-12-23: "lets start by just making the ollama settings discoverable, not hard coded. not everyone will have it installed the same way I do, or have all of the same models."
**Goals:** CLERK-G01

## Goal

A user with Ollama at the standard address, at another port, or not installed at all sees in Settings what the app found, and what to do next.

## Digest and open items

**Digest:**
- Settings > Model has an **Ollama address** field, filled in with the standard address `http://localhost:11434`.
- The app checks the address when the page opens, when the address changes, and on **Refresh**, and shows one status line.
- The model list is always the models installed at that address.
- Only an address on this Mac is accepted (CLERK-003-R03).

None.

## Scope

**Included:**

- The address field, the check, and the status line in Settings > Model.

**Not included:**

- Hosted services and Online mode. Reason: CLERK-003 owns them.
- Installing or starting Ollama. Reason: the user does it; the status line says how.

## Requirements

**CLERK-013-R01** Settings > Model must show an **Ollama address** field for each profile, filled in with `http://localhost:11434` for a new profile.

- The app saves the address in the profile's own settings (`ollama_address`, CLERK-003 Data) when the user presses Return or leaves the field.

**CLERK-013-R02** [security] If the address is not a loopback address, then the app must not save it, and must show "Use an address on this Mac, such as http://localhost:11434."
**Why:** CLERK-003-R03. Documents never leave this Mac.

**CLERK-013-R03** When Settings > Model opens, when the address changes, and when the user selects **Refresh**, the app must ask the address for its installed models, and show the result in one status line.

- Ollama answers: "Ollama is running. [n] models are installed." The model list shows them.
- Ollama answers with no model: "Ollama is running, but no model is installed. Install one with Ollama, then select Refresh."
- No answer: "Ollama is not running at [address]. Install it from ollama.com or start it, then select Refresh." The model list is empty.

**CLERK-013-R04** If the selected model is not in the list of installed models, then the status line must also say "[model] is not installed at this address."

**CLERK-013-R05** Where a profile is linked, Settings must show the address and the model of the profile it is linked to, and must not let the user change them.

**CLERK-013-R06** The app must give the address field and the status line VoiceOver labels, and announce a new status line (CLERK-003-R24).

## Changes

| Date | Change | Reason |
| --- | --- | --- |
| 2026-12-23 | First version. | Owner request. |

## Related

| Document | Type | Relation |
| --- | --- | --- |
| [CLERK-003-FEATURE](../CLERK-003-classification/CLERK-003-FEATURE.md) | Depends on | Owns `ollama_address`, the loopback rule (R03), and the model list. R25 asked for a "not running" message; this feature replaces its text. |
