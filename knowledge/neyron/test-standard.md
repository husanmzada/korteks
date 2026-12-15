# Test standard

Every feature written by anyone (or anyone's Claude) meets this standard, so tests look and behave the same across projects. Style details are in `feature-style.md`, the working order in `workflow.md`.

## 1. Pick the kind of test from the requirement
| The requirement is about | Write | Skill |
|---|---|---|
| One API: its rules, errors, data it writes | API feature (`features/api-features/…`) | `write-api-feature` |
| What a user sees or does on a screen | web feature (`features/web-features/…`), data prepared through the API | `write-web-feature` |
| A business flow across several APIs and screens | E2E scenario: API set-up → API or UI action → database/API check | the skill of the main action |
| Data written by a job, an import or another system | API or database check after the trigger, waiting with a polling step | `write-api-feature` |

Ask one short question before writing only when the requirement does not say what must be checked (which result, which user, which status). When it does, write directly.

## 2. Steps
- Look the step up in `neyron/steps/<module>.md` (generated from the Neyron module READMEs) before writing it. Use the exact text. Never invent a step and never write a near-duplicate of an existing one.
- When nothing fits and the step is general, add it to Neyron with the `add-neyron-step` skill. Do not work around a missing step with fixed waits or several unrelated steps.

## 3. Independent scenarios
- No `Background`, no order between scenarios, no value carried from another scenario or feature. Each scenario logs in, creates its own data, acts, checks and cleans up.
- Created objects are named `QA auto <feature word> …` and removed at the end of the same scenario (`workflow.md` → "Never leave data behind"). If an assertion may fail, store the value, clean up, then assert.
- Unique values come from the generator steps (`Generate a random number of "<n>" digits …`, `Generate random text of "<n>" letters and digits …`, `Generate a random uuid …`), not from fixed numbers that collide when two people run the same feature.
- Fixed business data (amounts, codes, texts the rule is about) stays inline in the feature where the reader sees it. env files hold only addresses, endpoints and users (`feature-style.md` → "env files"); credentials only in the gitignored `env/local/`. Every data file a feature reads (`data/`, `files/`) is committed with the feature, never gitignored.

## 4. What a scenario proves
- Assert the business result, not only the status code: the key response fields, the json schema on the happy path, and the database row or the follow-up API state that the action must change.
- A fixed list (dictionary, statuses, types) is checked whole: its size and every value (`Verify the json paths below have the expected values` with `| data.size() | 3 |`, `| data[0].code | USD |` …), so an added or missing item turns the scenario red. "Contains" checks are only for lists that grow (registries, search results, data shared with other testers).
- Negative cases are part of the feature, not an extra: missing login, unknown and non-numeric ids, each validation rule (Scenario Outline), each status in which the action is not allowed, other users. List in `workflow.md` → "What every API feature should cover".
- A web scenario checks both the screen (text, status on the page) and the stored result (API or database). The id of what the UI created comes from the browser's own API call (`Wait … for the browser to call …`), not from a database search by name.
- Several independent checks of one result (status on the page, in the API, in the database) → `@soft`, so one red check does not hide the others.
- A flow between two users (sender → approver) stays in one scenario with `Switch to the browser "<name>"`, not split into dependent scenarios.
- A known bug keeps the scenario red; the title states the correct behaviour and the scenario gets `@bug-<id>`. Remove the tag when the bug is fixed.

## 5. Waiting
- Never a fixed sleep for something that can be checked. Use the polling steps: `Send the "<method>" request until json path "<path>" equals "<value>", waiting up to … ms and retrying every … ms`, `… until the status code is …`, the web wait steps (`neyron/steps/web.md`), `Wait up to "<s>" seconds for a file …`.
- Web `Verify …` steps poll by themselves — do not add a wait step just before them.
- For something the browser loads in the background wait for its API call: `Wait up to … for the browser to call "<url part>" …`.
- `Wait for "<n>" seconds` only when there is nothing to poll, with a comment saying why.

## 6. Names and tags
- File, `Feature:` and `Scenario:` names, `# blocks`, tags (`@api`/`@web`, area, `@positive`/`@negative`, `@mutating`) as in `feature-style.md`. Copy the conventions from the project's existing features; do not invent new tags.

## 7. Self-check before saying "done"
- [ ] Every step exists: `mvn -q test -Dcucumber.execution.dry-run=true -Dsurefire.rerunFailingTestsCount=0 -Dcucumber.features=<file>` fails with "step … is undefined" otherwise (runs nothing, sends no report).
- [ ] The feature runs: `mvn -q clean test -Dsurefire.rerunFailingTestsCount=0 -Dcucumber.features=<file>` (web: add `-Dneyron.web.headless=true`).
- [ ] Web locators use the semantic types (`role`, `label`, `text`, `testid`…) where the screen allows; XPath only when needed.
- [ ] Every red scenario is classified (read "Page at failure", "Network at failure", the console block and, with `web.video: failed`, `video.gif`): product bug (kept red, added to the bug list), open question, or test mistake (fixed).
- [ ] The test environment is clean: nothing named with your `QA auto` prefix is left.
- [ ] No credential, token or personal data in the feature, env or chat summary.
- [ ] Each scenario title states the expected result and matches what the scenario really asserts.
