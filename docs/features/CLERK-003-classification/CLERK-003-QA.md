# CLERK-003-QA: Classification modes and model providers

The acceptance tests that show that classification works in each mode, for the QA agent and the owner.

**Status:** Draft
**Approved by:** Not approved.

## Test data and setup

- Ollama on the test Mac with one small model.
- A mock hosted service for each provider, with test API keys. No real keys in tests.
- Synthetic PDFs: a bank statement with several dates, and an electric invoice.
- A PDF with an instruction to the model in its text.
- A test profile with the starter categories.

## Cases

**CLERK-003-Q01** Modes and Ollama settings

**Covers:** CLERK-003-R01, CLERK-003-R02, CLERK-003-R03, CLERK-003-R04, CLERK-003-R05
**Type:** Automated, and Manual for the model list
**Preconditions:** A new profile.

1. Open the model settings.
2. Enter `http://192.168.1.5:11434` as the address.
3. Select **Check Connection** with Ollama on, then with Ollama off.

**Expected:** The mode is Offline. The installed models show. Step 2 is refused. Step 3 shows success, then the reason for the failure.

**CLERK-003-Q02** Hosted services and keys

**Covers:** CLERK-003-R06, CLERK-003-R07, CLERK-003-R11
**Type:** Automated
**Preconditions:** Online mode.

1. Select each provider, and enter a test key.
2. Enter `http://example.com/v1` as the compatible URL.
3. Search the settings files for the test keys.

**Expected:** Each provider works with the mock service. Step 2 is refused. The keys are only in the Keychain.

**CLERK-003-Q03** Warning and consent

**Covers:** CLERK-003-R08, CLERK-003-R09, CLERK-003-R10
**Type:** Automated
**Preconditions:** Online mode with the mock service, which records each request.

1. Select OpenAI. Refuse the warning. Start processing.
2. Accept the warning. Start processing.

**Expected:** Step 1 shows the warning text, and the mock service gets no request. In step 2, each request has only the text sample, the category names, and the name lists. No request has a file path or a filename.

**CLERK-003-Q04** Result and validation

**Covers:** CLERK-003-R13, CLERK-003-R14, CLERK-003-R15, CLERK-003-R16
**Type:** Automated
**Preconditions:** The mock service returns a valid result, then an invalid result two times.

1. Classify the bank statement.
2. Classify the electric invoice.

**Expected:** Step 1 gives a valid result with each field. In step 2, the app sends the request two times, then reports `invalid_result`.

**CLERK-003-Q05** Text as data

**Covers:** CLERK-003-R17
**Type:** Automated
**Preconditions:** The PDF with an instruction in its text. The mock service returns what the instruction asks.

1. Classify the PDF.

**Expected:** The app uses only the result fields. The result fails validation when a field breaks its limits.

**CLERK-003-Q06** Name lists

**Covers:** CLERK-003-R18, CLERK-003-R19
**Type:** Automated
**Preconditions:** The profile knows "Citizens Bank". A local model.

1. Classify a statement from "Citizens Bank, N.A.".
2. Classify and file an invoice from a new issuer "Lakeside Water".

**Expected:** Step 1 uses "Citizens Bank". After step 2, the entity list has "Lakeside Water".

**CLERK-003-Q07** Local Rules mode

**Covers:** CLERK-003-R12
**Type:** Automated
**Preconditions:** Local Rules mode. Ollama is off.

1. Classify a PDF.

**Expected:** The app sends no model request.

**CLERK-003-Q08** Model failures

**Covers:** CLERK-003-R20, CLERK-003-R21, CLERK-003-R22
**Type:** Automated
**Preconditions:** A queue of 3 PDFs.

1. Make the model take 121 seconds.
2. Make the mock service refuse the key.
3. Make the mock service send a rate limit of 5 seconds.

**Expected:** Steps 1 and 2 pause processing. The 3 PDFs stay in the queue. Step 2 asks the user to check the key. In step 3, the app waits 5 seconds, then the request succeeds.

**CLERK-003-Q09** Command-line tool without consent

**Covers:** CLERK-003-R23
**Type:** Automated
**Preconditions:** Online mode with no consent. The app is closed.

1. Run a manual command-line run.

**Expected:** The mock service gets no request. The output gives the reason.

**CLERK-003-Q10** Keyboard and VoiceOver

**Covers:** CLERK-003-R24
**Type:** Manual, and the accessibility audit in the UI tests
**Preconditions:** The model settings are open.

1. Change each setting with the keyboard only.
2. Move through each setting with VoiceOver.

**Expected:** Each setting works with the keyboard. VoiceOver reads a label for each setting.

**CLERK-003-Q11** Ollama not running, and refused warning

**Covers:** CLERK-003-R25, CLERK-003-R26, CLERK-003-R27, CLERK-003-R28
**Type:** Automated UI test
**Preconditions:** Ollama is stopped. The mode is Offline.

1. Open the model settings.
2. Select OpenAI, and refuse the warning.
3. Select an OpenAI-compatible URL, accept, then change the URL.
4. Save an OpenAI key.

**Expected:** Step 1 shows the Ollama text with the address. After step 2, the mode is Offline. Step 3 shows the warning again with the new host name. Step 4 shows only "Saved", **Replace**, and **Remove**.

**CLERK-003-Q12** Name list limits

**Covers:** CLERK-003-R29, CLERK-003-R30
**Type:** Automated
**Preconditions:** The entity list has "Citizens Bank" and 999 other names.

1. File a PDF whose result has "citizens bank".
2. File a PDF with a new entity. Make the next request.

**Expected:** Step 1 adds no name. In step 2, the list has 1,000 names, and the request has the 1,000 names used most recently.

**CLERK-003-Q13** Failure recovery

**Covers:** CLERK-003-R31, CLERK-003-R32
**Type:** Automated
**Preconditions:** A mock service that gives a rate limit for 90 seconds, then answers.

1. Turn Start on.
2. After processing turns off, turn Start on again.

**Expected:** After the 60-second wait, processing turns off, and the PDF stays in the ingest folder. Step 2 files the PDF.

## Results

One row for each run of each case. Add new rows at the end. The `definition-of-done` skill explains the cleanup and the reviews.

| Case | Date | Commit | Result | Duration | Run | Defect |
| --- | --- | --- | --- | --- | --- | --- |
| CLERK-003-Q01 | 2026-12-19 | `none` | NOT RUN | 0.0 s | `none` | None |
