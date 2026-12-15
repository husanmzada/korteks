# Workflow that produces correct tests

Swagger is often wrong (201 vs 200, types, missing routes, rules it does not mention). Tests written from swagger alone fail or, worse, pass for the wrong reason. Follow this order.

## 1. Probe before writing
- Send the bare request on the test environment first (a throwaway feature in the project, deleted afterwards, or curl with a token) and read the real status, body and database rows.
- Write assertions from the real response; note every difference from swagger.
- For unknown behaviour, measure it: wrong token, a user id header of another user, another user of the same organization, id that is not a number, unknown id, each status of the object.

## 2. What every API feature should cover
- Happy path: status, message, json schema, the key fields, **and the database side effects**.
- Auth: no token → 401; wrong token → 401; a foreign user id header is ignored (the token decides the user).
- Not found: unknown id → 404 with a readable message; id that is not a number → 404 or 400 (a 500 is a bug — keep the test red).
- Validation: each documented rule, one Outline row per rule.
- **Status rules**: whatever the UI hides in a status (delete, edit, upload) must also be refused by the API in that status. Test both sides.
- Other users: what a colleague of the same organization and a user of another organization can see or change.

## 3. Known bugs stay red
- A scenario expects the correct behaviour. If the system is wrong, the scenario fails and the bug goes to the project's bug list. Never "fix" a test to match a bug.
- When the correct behaviour is not known (question for analysts), still write the expectation you believe is right and mark it as a question in the bug list.

## 4. Never leave data behind
- Every created object is deleted at the end of the scenario.
- Steps after a failing step do not run. If an assertion may fail (known bug), **store the values first, clean up, then assert**:
  `Store the response status code as "x"` / `Store column ... as "y"` → cleanup → `Verify text "{{x}}" matches the whole pattern "4\d\d"`.
- Prefix every test name with `QA auto` plus a word of your feature — test accounts are shared, so sweeps must use your own prefix. Leftovers can then be found and removed safely, and colleagues' manual data is never touched.
- Never modify or delete data you did not create, and never another organization's data.
- Check cross-organization access with GET only. Never send a create/update with another organization's id to "see if it works" — if it does, the object lands in their organization and you cannot delete it.
- Objects the API cannot delete may be soft-deleted in the database at the end of the scenario with a `QA auto` name guard — only with the system owner's approval.

## 5. Run and report
- Leftovers multiply with the project pom's `rerunFailingTestsCount=1` — a red scenario runs twice. Run with retries off while developing: `mvn -q clean test -Dsurefire.rerunFailingTestsCount=0 -Dcucumber.features=<paths>`; web headless: `-Dneyron.web.headless=true`.
- For long runs show live progress: `scripts/progress.py` of this plugin reads `target/neyron/report.html` and prints each finished scenario (use it with a background monitor).
- Results: `target/neyron/report.json` (machine), `target/neyron/report.html` (people).

## 6. Keep what you learned
Facts that will help the next person (real behaviour, UI structure, rules, traps) go into the project's own notes, next to the tests.
