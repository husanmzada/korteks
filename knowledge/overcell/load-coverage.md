# Load coverage of every endpoint

A standard for full API load coverage: **every endpoint that has a functional test also has a load journey**, and every journey runs under five profiles — baseline, stress, spike, soak and capacity. Business-flow load tests (`load-testing.md`) stay; this adds the per-endpoint layer, so no API is left unmeasured. Workflow: the `cover-module-load` skill.

## Mindset

- The functional suite is the list of what must be loaded: an endpoint with a functional test and no load journey is a gap (`LOAD-MISSING`). Check it with `scripts/load-coverage-gap.sh <functional repo> <load repo> <openapi url>`; the goal is `LOAD-MISSING: 0`.
- Push every endpoint until it bends: the same journey runs as a safe baseline on the shared test environment and, on the performance environment, as stress (steps to 100 users), spike (150 users in 10 s), soak (22 min) and capacity search (10…150 users).
- Every endpoint gets its own journey and its own request name, so p95 and errors are read per endpoint, not hidden in a mix.
- Writes are loaded too: a write journey creates `LT_` data and deletes it in the same journey (create → change → delete), with `@cleanup` for what a broken journey left.
- Loading an endpoint must never break the shared environment. Each journey is classified, and the class is written in the block (`# load: …`):

| Class | When | Where it runs |
|---|---|---|
| `uat-safe` | reads; writes that delete what they create; idempotent writes (read a value, save the same value back); calls refused by design (wrong token, unknown id, a status change the API must refuse) | baseline on the shared test environment and every perf profile |
| `perf-only: <reason>` | leaves data that can never be deleted, notifies or e-mails real people, uses a daily quota, revokes sessions or resets passwords, replaces shared settings | perf profiles only; the reason is the comment |
| not loaded | real side effects outside the system under test even on a perf environment (e-mail to a real address, directory sync, cache flush, publishing all drafts) | written down with the reason; the refused path (unknown id → 404) may still be loaded |

- A `perf-only` journey is still run **once** as a smoke when its leftovers are what the functional tests already leave; otherwise only checked.

## Layout in a load project

- `blocks/api/<area>/<endpoint-or-cycle>.feature` — one `@block` per endpoint (a read) or per self-cleaning cycle (create → change → delete). First comment line: `# load: uat-safe`, `# load: perf-only: <reason>`, `# load: before` / `perf-before` (prepared once in `@before`), `# load: cleanup` / `perf-cleanup`.
- `blocks/api/profiles.conf` (`tag=`, `title=`, `login=` setup block, `area.<area>=<title>`) and `blocks/api/setup.txt` (the "How the load is given" lines before the profile: base URL, headers, authentication).
- `bash <korteks>/scripts/load-profiles.sh <load repo> [area …]` writes `features/api/<area>-api.feature` (baseline, uat-safe journeys only) and `perf/api/<area>-stress|spike|soak|capacity.feature` (all journeys). Never edit these by hand; change a block and generate again. The profile numbers are fixed in the script (Overcell does not take `{{env:…}}` inside profile step numbers).
- One login block for all roles: each role logs in once, every virtual user shares the cookie or token.

## Writing a block

- Take the request (path, body, ids, expected status) from the functional feature for that endpoint; the load block asserts the same status, including refusals (409, 403, 404).
- Request names are unique across the whole feature (`"<Area>: <what>"`); Overcell refuses a name used in two journeys. Feature titles use `<Area> - <what>`, never `:`.
- Reads open items from page 2 on: page 1 holds the newest items that the write journeys delete (404).
- Dates of write journeys are random and far ahead (years apart per module) so parallel users and the functional suite never collide.
- Unique values: random digits for reference numbers, `LT_` + random letters for names.
- A value from `@before` reaches every user and `@cleanup`; put shared preparation there, not in every journey.
- Every clean-up block sends one harmless GET first (Overcell fails a clean-up that sends no request).
- A clean-up that deletes a parent first deletes what blocks it (children that would give 409); read the children from a list and loop over them.

## Verifying

1. Check every generated file (or a dry run of `features/api perf/api` at once) — every load test valid.
2. Smoke `features/api/<area>-api.feature` for every area — 0 KO, clean-up 0 KO.
3. `perf-only` journeys: once with `--name`, when allowed (above).
4. `scripts/load-coverage-gap.sh` → `LOAD-MISSING: 0`.
5. Real profiles only on the performance environment and in an agreed window (`load-testing.md`).
