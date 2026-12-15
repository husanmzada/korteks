---
name: write-load-feature
description: Use when asked to write, extend or run a load / performance test with Overcell (Gherkin → Gatling) — a business flow put under many virtual users with a load profile (ramp, hold, stairs, spike, soak), SLA (p95, errors, rps), one login shared by all users, test data from tables, CSV or SQL — e.g. "write a load test for creating orders", "stress test this endpoint", "how many users can it take", "performance test", "Gatling", "Overcell". Azerbaijani — "yük testi yaz", "load test", "performans testi", "stress testi", "neçə istifadəçiyə dözür". Not for putting every endpoint of a module under load (cover-module-load), not for functional tests (write-api-feature, write-web-feature) and not for changing Overcell itself.
---

# Write a load feature

Read first (plugin root = two levels above this skill's base directory): `knowledge/overcell/load-testing.md` (rules), `knowledge/overcell/steps.md` (every step), `knowledge/overcell/authoring-guide.md` (capability choices, recipes and limits).

## Steps

1. **Agree the frame with the user before writing**: which business flow, which environment (real load only on a performance environment; a shared test environment only an agreed low smoke), which account (nobody may use it during the run), the target (users or requests per second, duration) and the SLA. Do not start load without this answer.
2. **Know the flow**: the requests in order, which values pass from one response to the next, which data must be unique, what the flow creates and how it is deleted. Existing functional API features of the system are the best source; probe unknowns with one functional call, not with load.
3. **Write the feature** in the load project, `features/<area>/<flow>.feature`: setup scenario "How the load is given" (authentication, `Send all requests to …`, how users arrive, targets), an `@before` scenario for data the whole load shares, one scenario per journey with `@weight` when there are several, and an `@cleanup` scenario that deletes everything created. Endpoints and users go into `env/<env>/*.properties`, data into `data/*.csv` or a read-only SQL feeder, shared steps into `blocks/`. Every created name starts with `LT_`. Every request gets `and call it "<business name>"`.
4. **Look up every step** in `knowledge/overcell/steps.md`; never invent one. A missing step is a framework change — tell the user instead of working around it.
5. **Choose the supported tools** using `authoring-guide.md`: open versus closed profile (or capacity search), OAuth2 / refresh / Basic / API key, finite versus streaming data, explicit retry/idempotency, deadlines and business measurement blocks. Use only the modules the feature needs. Capacity search cannot be combined with a normal injection profile, a request-rate cap or a separate hard-stop step. Data and account limits are not system capacity.
6. **Check, then smoke**: check (no login, no load), then a smoke (each journey once, warm-up skipped; preparation and cleanup still run). Exit code 2 lists feature mistakes with line numbers — fix them. Check 0 KO and that the created data is right, then clean it up.
7. **Then the agreed profile** (recipes in `steps.md`: load, stress with stairs, spike, soak), only on the agreed environment and window.
8. **Report**: profile, environment, users / rps reached, p95 / p99 / errors per request, SLA verdict, the HTML report path, what was created and whether it was cleaned up. Include the stop reason, capacity window / last passing / first failing level, achieved load and generator/account/429/data limits when they apply. For named measurements, report succeeded/failed/incomplete and wall time separately from HTTP attempts. A broken SLA is a performance finding, not a failed functional test.
