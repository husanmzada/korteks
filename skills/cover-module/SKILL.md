---
name: cover-module
description: Use when asked to automate a whole module, area or service API with Neyron in one go, without stopping after each endpoint — finds every swagger operation without a feature, plans them, then probes, writes, runs and fixes one feature per endpoint in a loop, and ends with one report and one merge request — e.g. "cover the payments module", "automate all missing endpoints", "write tests for everything that is not covered", "fill the gaps automatically". Azerbaijani — "modulu tam əhatə et", "bütün qalan endpoint-lərə test yaz", "əhatə olunmayanları avtomatlaşdır", "özün yaz, dayanma". Not for one endpoint (write-api-feature), not for strengthening tests that already exist (coverage-review).
---

# Cover a module end to end

The user gives a test project and a module or area (a path prefix such as `payments`, or "everything"). Work through it without asking between endpoints. Plugin root = two levels above this skill's base directory.

## 0. Prepare (once)
1. Load `framework-testing` and read what it lists, plus `skills/write-api-feature/SKILL.md` — every endpoint below follows that skill's steps.
2. Make sure one existing feature of the project runs green (login and environment work) before starting.
3. Create a branch now: `feature/cover-<area>` from the fresh default branch of the project.

## 1. Find the gaps
1. Swagger JSON url: ask once, or try `<api>/docs`, `<api>/api-docs`, `/v3/api-docs`, `/swagger/v1/swagger.json`.
2. `bash <plugin>/scripts/coverage-gap.sh <project> <swagger url> '<path regex of the area>'` → one line per operation, `MISSING` first, then `partial` (only error cases, no 2xx check in any scenario), with the env key and the feature files. Treat `partial` as work too: its happy path is missing.
3. Leave out, and list in the report: internal and integration endpoints called by other systems, flows that need real hardware or real signatures, operations that would write into another organization, and anything not testable on the test environment.

## 2. Plan
Write the plan file `~/.cache/korteks/cover/<project>-<area>.md`: one row per operation (`method path | target feature file | status: todo/done/red/skipped | note`). It keeps the loop going after a context compaction — read it first when resuming, update it after every endpoint.
Show the user the list of operations and their feature files in one short message, then start immediately; do not wait for an answer unless an operation would write outside the user's own organization.

## 3. Loop — two endpoints at a time where they do not depend on each other
For each operation, `write-api-feature` steps 1–8: swagger → probe with own data → scenario list → steps only from `knowledge/neyron/steps/` → feature file + env key → run with retries off → classify each red → environment clean.
- Probing tips: `Download the response body into the file "target/probe/<name>.json"` keeps each answer for reading (run `mvn` without `clean` afterwards); to see a database value, make a throwaway `Verify column "<c>" of the first row is exactly "show"` fail — the report shows the real value. Delete the probe feature before committing.
- Endpoints that share set-up (create → update → delete of one object) go into one feature in the order of the life cycle.
- A missing step: if a combination of existing steps works, use it; otherwise mark the row `skipped: needs step <text>` and continue — do not change Neyron from this loop. List those steps at the end for `add-neyron-step`.
- A product bug: keep the scenario red, add it to the bug list, mark the row `red`.
- Three failed attempts at the same test mistake: mark `skipped: <reason>` and move on.
- Login or environment failures: stop the loop, fix the environment, resume from the plan file.

## 4. Finish
1. Dry run all features of the area: `mvn -q test -Dcucumber.execution.dry-run=true -Dcucumber.features=<area folder>`; then one real run of the new features with retries off.
2. Run `coverage-gap.sh` again; before → after percentage.
3. Check the environment is clean (no `QA auto…` objects from this run).
4. Commit the features and env keys (check the staged files: never `env/local/` or a credentials file, and no plain address or credential in `env/default`), push, open the merge request to the default branch.
5. Report: coverage before → after, a table of operations (green / red with the bug / skipped with the reason), missing steps, the merge request link.
6. Offer the load layer for the same module: every endpoint that now has a functional test gets a load journey (`cover-module-load`, `knowledge/overcell/load-coverage.md`).
