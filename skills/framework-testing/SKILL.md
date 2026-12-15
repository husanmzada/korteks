---
name: framework-testing
description: Entry point for test-automation work with the Neyron framework (Cucumber + Spring: RestAssured, Selenium, Appium, SQL, Kafka …) or the Overcell load framework (Gherkin → Gatling) — writing, fixing, reviewing or running feature files, scenarios, steps and locators, or choosing which kind of test to write (API, web, E2E, regression, smoke, load). Loads the test standard and the step docs, then hands over to write-api-feature, write-web-feature, write-load-feature, cover-module, cover-module-load, coverage-review or add-neyron-step. Azerbaijani — "test yaz", "feature yaz", "ssenari əlavə et", "avtomat test", "Neyron", "Overcell", "yük testi".
---

# Testing with Neyron and Overcell

This plugin holds the knowledge for writing tests with Neyron and Overcell. It is in `knowledge/` at the plugin root (two levels above this skill's base directory).

## Before doing anything
1. Read `knowledge/INDEX.md`.
2. Read `knowledge/neyron/test-standard.md` — the quality bar every test meets (load tests: `knowledge/overcell/load-testing.md`).
3. Identify the test project (current directory or ask) and read its existing features: their tags, folders and env keys are the conventions to follow.
4. Find the exact step texts in `knowledge/neyron/steps/<module>.md` / `knowledge/overcell/steps.md`. Never guess a step.

## Choose the kind of test
Decide from the requirement, not from a fixed template (`test-standard.md` → "Pick the kind of test"):
- rules, errors and data of one API → API feature;
- what a user sees or does on a screen → web feature, data prepared through the API;
- a business flow over several APIs or screens → E2E scenario: API set-up → API or UI action → database/API check;
- data produced by a job or another system → poll the API or database after the trigger;
- how much traffic the system takes → load feature (Overcell).
Ask one short question only when the requirement does not say what must be checked; otherwise write directly.

## Hard rules
- Never put credentials (passwords, tokens, personal ids, emails of test users) into features, knowledge, commits or chat summaries. They live only in the project's gitignored `env/local/<project>-local.properties` and in CI secrets; `env/default/<project>.properties` references them as `${UPPER_SNAKE}` and keeps only endpoints and fixed values in plain text.
- Never change or delete data the tests did not create; never another organization's data.
- Every test object name starts with `QA auto` (load tests: `LT_`); every scenario cleans up what it created.
- Known bugs stay as red tests that expect the correct behaviour.
- Do not commit or push unless the user asks.

## Which skill next
- Writing an API feature → `write-api-feature`.
- A whole module or every uncovered endpoint in one go → `cover-module`.
- Writing a web feature → `write-web-feature`.
- A load / performance test → `write-load-feature`.
- Every endpoint of a module under load → `cover-module-load`.
- Checking how good existing tests are → `coverage-review`.
- A step is missing in Neyron → `add-neyron-step`; designing steps or modules of a framework → `new-framework-step`.
