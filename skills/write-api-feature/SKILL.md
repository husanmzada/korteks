---
name: write-api-feature
description: Use when asked to write or extend an API test with Neyron — one Cucumber feature per endpoint (RestAssured steps), probed on the test environment first, covering happy path with schema and database checks, auth, not found, validation (Scenario Outline), status rules and other users — e.g. "write the API feature for POST /orders/{id}/approve", "cover this endpoint", "add negative scenarios", "rest api test", "e2e flow through the API". Azerbaijani — "API testi yaz", "endpoint-i əhatə et", "neqativ ssenarilər əlavə et". Not for screens (write-web-feature), not for judging existing coverage (coverage-review), not for a missing step (add-neyron-step).
---

# Write an API feature

Read first: `knowledge/neyron/test-standard.md`, `knowledge/neyron/feature-style.md`, `knowledge/neyron/workflow.md` and `knowledge/neyron/framework-notes.md` (plugin root = two levels above this skill's base directory).

## Steps
1. **Understand the API**: swagger entry (path, body, documented responses) and what the project already knows about it. Note what swagger does not say.
2. **Probe** with a throwaway scenario in the project (delete the file afterwards): the happy path, then each unknown — real status codes, body, database rows. Use only objects the probe creates; clean them up.
3. **Plan the scenarios** (`workflow.md` → "What every API feature should cover"): happy path with schema + database checks, auth (no token, wrong token), not found (unknown id, id that is not a number), each validation rule (Scenario Outline), status rules, other users. Each scenario title is a full sentence with the expected result. Write the list of titles in chat first when the API is new.
4. **Look up every step** in `knowledge/neyron/steps/<module>.md` (api, shared, database). Missing and general → `add-neyron-step`; never invent one.
5. **Write the feature**: `features/api-features/<area>/<business-action>.feature`, style from `feature-style.md`, endpoints in `env/default/<project>.properties` (add missing keys there; a new address or account key is written as `key=${UPPER_SNAKE}`, its value goes into `env/local` and a CI secret).
6. **Run it** with retries off: `mvn -q clean test -Dsurefire.rerunFailingTestsCount=0 -Dcucumber.features=<file>`. Read failures from `target/neyron/report.json`.
7. Each red scenario is either a product bug (keep it red, `@bug-<id> @known-bug`, add to the bug list) or a test mistake (fix it). Never weaken an assertion to match a bug.
8. **Check the environment is clean**: no objects named `QA auto…` left behind by your runs.
9. **Report** to the user: scenarios, green/red with the reason of each red, new bugs and open questions.

Before reporting, go through the self-check in `test-standard.md` → "Self-check before saying done".

## Patterns
- Login: the auth steps of `steps/api.md` (OAuth2 password / client credentials, basic auth), or a login request whose token is stored and sent with `Add the bearer token "{{token}}" to the authorization header` before every request.
- Assertion that may fail before cleanup: store first (`Store the response status code as "x"`, `Store column … as "y"`), clean up, then `Verify text "{{x}}" …`.
- Waiting for an asynchronous result: the API polling steps (`Send the "<method>" request until json path … equals …`), not `Wait for "<n>" seconds`.
- Long setups are copied from an existing reference feature of the project, not reinvented.
