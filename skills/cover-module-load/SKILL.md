---
name: cover-module-load
description: Use when every endpoint of a service or module must be put under load with Overcell, not one business flow — for each endpoint that has a functional test, write a journey and generate baseline, stress, spike, soak and capacity features, in one loop without stopping, ending with a coverage check and one merge request — e.g. "load test every endpoint", "stress and capacity for all APIs", "make sure nothing is missing under load". Azerbaijani — "bütün endpointləri yük testinə sal", "hər API üçün capacity, stress, performans", "yük testində boşluq qalmasın". Not for one flow or one load test (write-load-feature), not for functional tests (cover-module, write-api-feature).
---

# Cover a module under load

Plugin root = two levels above this skill's base directory. Read first: `knowledge/overcell/load-coverage.md` (the standard, classes, layout), `knowledge/overcell/load-testing.md` (rules), `knowledge/overcell/steps.md` (every step — never guess one).

## 0. Prepare (once)
1. The functional Neyron project and the Overcell load project of the same system; a check of an existing load feature must work in the load project.
2. Branch in the load project from the fresh default branch: `feature/<system>-api-load-coverage`. Leave files the user changed and did not commit out of every commit.
3. If `blocks/api/profiles.conf`, `blocks/api/setup.txt` or the all-roles login block are missing, write them (`load-coverage.md` → Layout); the login block logs every role in once.

## 1. Find the gaps
`bash <plugin>/scripts/load-coverage-gap.sh <functional repo> <load repo> <openapi url> [path regex]` → `LOAD-MISSING` rows first. Endpoints already under load only inside mixed flows still get their own block, so every profile measures every endpoint. Write the plan `~/.cache/korteks/cover/<system>-load.md` (one row per operation: area, block file, class, status) and keep it current — it carries the loop over a context compaction. Show the user the area list and the counts in one short message, then start.

## 2. Loop — area by area
For each area (one functional folder / OpenAPI tag):
1. Read the functional features of the area: path, body, ids, expected status, who may call it, what it leaves behind. Never invent a body.
2. Write one block per endpoint or per self-cleaning cycle in `blocks/api/<area>/` with its `# load:` class (`load-coverage.md` → Writing a block). Classify honestly: anything that cannot be undone, notifies people, uses a quota or touches shared accounts or settings is `perf-only: <reason>`.
3. Endpoint keys go into `env/default/*.properties` (no duplicates); test files into `files/`.
4. `bash <plugin>/scripts/load-profiles.sh <load repo> <area>`, then check `perf/api/<area>-stress.feature` and smoke `features/api/<area>-api.feature`. A KO: read `target/overcell/smoke/<feature>/…/failure-details.jsonl` (never print `pending-cleanup.tsv`: it holds session tokens), fix the block, run again. Three failed attempts at the same journey: mark it `skipped: <reason>` and go on.
5. `perf-only` journeys: smoke once with `--name "<journey>"` when their leftovers equal what the functional tests already leave; otherwise check only. Say which ones were run.
6. Commit the area (blocks, generated features, env keys, files) with a message naming it.

## 3. Finish
1. Dry run all generated features at once; every load test valid.
2. `load-coverage-gap.sh` again → `LOAD-MISSING: 0`, or each remaining row has a written reason.
3. The environment is clean: every smoke clean-up passed; list what stays for good (from `perf-only` runs) for the user.
4. Push and open one merge request to the default branch.
5. Report: before → after counts, a table per area (journeys, uat-safe, perf-only and why, smoke result), what is not loaded and why, framework traps met, the merge request link. Never present a smoke as a load result; the heavy profiles still need the performance environment.
