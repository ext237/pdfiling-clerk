# CLERK-003-T05: Model failures

**Status:** Done
**Feature:** [CLERK-003](../CLERK-003-FEATURE.md)
**Covers:** CLERK-003-R20, CLERK-003-R31 (CLERK-003-R21 waits for CLERK-003-T04)

## Built

- R20: `OllamaClient.chat` waits at most 120 seconds; a timeout or a closed port throws `OllamaError.notRunning`, and `ProcessingController` stops with `modelNotAvailable` and processing off. The supervisor changed the timeout from 300 to 120. Tests: `chatWaitsAtMost120SecondsThenTheModelIsNotAvailable`, `modelFailureTurnsProcessingOffAndKeepsThePdf`.
- R31: the pipeline throws before any file change, so the PDF stays in the ingest folder. Test: `modelFailureLeavesThePdfInPlace`.
- R21 (refused or missing API key) is for hosted services. It builds with CLERK-003-T04, in milestone 2.
