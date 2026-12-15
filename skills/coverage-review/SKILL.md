---
name: coverage-review
description: Use when asked how complete or effective existing Neyron tests are, or to improve tests that already exist — inventories the features of a module, builds a gap matrix (database side effects, auth, not found, validation, status rules, other users, UI side), measures the unknowns on the test environment and adds the missing scenarios to the existing files — e.g. "review the coverage of module X", "what are we missing", "make these tests better", "regression coverage". Azerbaijani — "nə dərəcədə əhatəlidir", "əhatəni yoxla", "nə çatmır", "testləri yaxşılaşdır". Not for a brand-new API or screen (write-api-feature, write-web-feature).
---

# Review and improve test coverage

Read first: `knowledge/neyron/workflow.md` (section "What every API feature should cover") and `knowledge/neyron/test-standard.md` (plugin root = two levels above this skill's base directory).

## Steps
1. **Inventory** the module: for each API its feature, scenario names, and what each scenario really asserts (status only? body? schema? database? side effects?). Include the web features of the module. `scripts/coverage-gap.sh <project> <swagger url> [path regex]` lists the operations without a feature.
2. **Gap matrix** per API, against: happy path + database side effects · auth (no token, wrong token, foreign user id header) · not found (unknown id, id that is not a number) · validation rules · status rules (what the UI hides must be refused by the API) · other users (same organization, other organization) · cleanup · UI side of the same rules.
3. **Measure the unknowns** before writing anything (throwaway probe on objects you create, then clean up). Do not assume the correct behaviour from swagger.
4. **Add scenarios to the existing feature files** (same style; no new files unless an API has none). Strengthen weak scenarios with the missing assertions. Rename titles that do not state the expected result (`feature-style.md` → "Files and names"), checking each new title against what the scenario really asserts.
5. **Run** the module's features with retries off; classify every red: product bug (keep red, add to the bug list), open question, or test mistake (fix).
6. **Report** a short table per feature: before → after, what was added, new bugs and questions.
