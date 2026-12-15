# Overcell authoring guide

Exact step texts, settings and longer examples: `overcell/steps.md`. Environment, account and cleanup rules: `overcell/load-testing.md`.

## Choose the feature shape

| Need                                | Choose                                                | Important limit                                                                |
| ----------------------------------- | ----------------------------------------------------- | ------------------------------------------------------------------------------ |
| New visitors arriving independently | Open arrival profile                                  | Users/s is not HTTP requests/s; one journey can send many requests             |
| Fixed concurrent workers            | Closed concurrent-user profile                        | Do not mix open and closed steps                                               |
| Find the last passing load level    | Capacity search, recipe below                         | Each level is a separate run with fresh preparation and cleanup                |
| Several business journeys           | One scenario per journey, `@weight=N` on all journeys | Weights sum to 100; chance blocks are a separate per-entry random choice       |
| Real user decisions                 | if/otherwise, foreach, chance, bounded repeats        | Close with the matching `End the condition` / `End the repeat`                 |
| Bound one user's whole flow         | Journey deadline before its first action              | Checks action boundaries; does not interrupt an in-flight HTTP/compound action |
| Bound one HTTP attempt              | `Set the request timeout to 2 seconds` before Send    | Next request only; retry/poll attempts each receive their own timeout          |
| Repeat an eventually ready read     | Poll-until step                                       | Each actual attempt remains in request statistics                              |
| Retry a transient failure           | Explicit request/block retry                          | Write operations require an explicit safe idempotency rule                     |

## A minimal read flow

This complete feature needs `overcell-http` (and `overcell-core` transitively). Define `api.url` and `endpoint.documents` in the selected env files. It sends real HTTP requests: agree the environment and account before smoke/load.

```gherkin
Feature: Read documents
  Scenario: How the load is given
    * Send all requests to "{{env:api.url}}"
    * 1 user arrives at once
    * Stop the test after 1 minute at the latest
    * 95% of the requests must answer within 1 second
    * No more than 1% of the requests may fail

  Scenario: A user reads documents
    * The user has at most 20 seconds to finish the journey
    * Measure the steps below together as "Read documents"
    * Set the request timeout to 2 seconds
    * Send the "GET" request to "{{env:endpoint.documents}}" and call it "Documents"
    * Verify the response status code is "200"
    * End the measurement
```

Check first (compile only), then an agreed smoke. Replace the one-user profile only after checking the business response and cleanup. Add the final business assertion inside the measurement before using it as a completed-operation metric. For a mutating flow, add `@before` / tracked cleanup-list / `@cleanup` steps using the exact catalogue recipe.

## Retry, flow and measurement

- `Retry the request at most 3 times, waiting 200 ms between attempts, when the response status is "429, 503"` goes after Send and its checks. The count includes the first attempt. Only failed attempts matching the filter retry. Use 429 deliberately and report the rate limit; retry does not establish system capacity.
- `Try the steps below at most 3 times, waiting 200 ms between attempts` … `End the retry` restarts the entire block. It can consume another feeder row and repeat cleanup-list additions; Session changes are not rolled back. Select data before the block when every attempt must reuse it.
- Every HTTP attempt/KO remains in the statistics and affects SLA even after recovery. Journey deadlines are fatal and bypass Keep going.
- `Store all the values at json path "$.documents[*].id" of the response as "documents"` produces a list for `For each value in "{{documents}}" as "document"` … `End the repeat`. Empty lists skip the body; JSON text is not a Session list.
- `Do the steps below with a 30% chance` … `Otherwise do the steps below` … `End the condition` chooses on each entry; it does not promise exactly 30% of users. Use bounded random think time for realistic pacing; throttle disables pauses.
- Named `Measure the steps below together as "Create and approve"` blocks produce started/succeeded/failed/incomplete, success %, successful operations/s and wall-time mean/p95/max in `business-operations.tsv`. Include the final business validation. Wall time includes pauses/retry/polling; incomplete operations are excluded from duration distributions.

## Authentication and HTTP

| Need                                 | Module / recipe                                                   | Scope and caveat                                                                   |
| ------------------------------------ | ----------------------------------------------------------------- | ---------------------------------------------------------------------------------- |
| OAuth2 client credentials            | `overcell-auth`, Define OAuth2 client settings                    | Shared token or per-user token; TLS, expiry renewal and bounded token calls        |
| Existing refresh credential          | Define OAuth2 refresh client settings                             | Shared only; rotation is in memory, next process needs a valid fresh seed          |
| Basic / API key                      | Auth helper immediately before each protected Send                | Next request only; no secret in URL, labels or features                            |
| Token from a login request           | Login request in `@before`, `Store … as "token"`, header per request | Login once; every user shares the stored token                                  |
| Cookie / CSRF                        | Native per-VU cookie jar, header/cookie capture                   | Extract CSRF from response, then set the required header/form value explicitly     |
| XML responses                        | Namespace + XPath checks/capture                                  | XPath node-set; default XML namespace needs an alias; DOCTYPE rejected             |
| Redirect inspection                  | Do not follow next request, check 302 and Location                | Following requests return to default; final-URL checks apply to the final response |

- OAuth2 setup tables use env-only credentials. Auth helpers are not accepted in `@before`/`@cleanup`. OAuth token traffic is excluded from HTTP load statistics but contributes to journey time. Auth failure is fatal; no automatic 401 recovery.
- Next-request timeout, auth and redirect settings survive that request's retry/poll attempts, then reset. Cookie jars remain separate even with shared connections. JSON/XML payload escaping is the feature author's responsibility.

## Choose and size data

| Source                      | Use                                                          | Trade-off                                                                                              |
| --------------------------- | ------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------ |
| Table / CSV / read-only SQL | next, random or unique rows                                  | Loaded in memory; SQL runs before load, not per VU                                                     |
| Large CSV                   | Explicit streaming next/unique step                          | Bounded memory; no random streaming; late corrupt row fails during execution                           |
| JSON / XML file             | Rows at JSON Pointer / XPath                                 | Flat, non-null scalar columns with matching schema; loaded in memory                                   |
| Parent/child rows           | Named datasets, `where "customerId" equals "{{customerId}}"` | Exact text join; choose distinct parent/child column names to avoid overwriting                        |
| All matching children       | Store dataset column values as a list, then foreach          | No matches gives an empty list; selecting a missing row is a fatal data error                          |
| Repeatable generated data   | `Use the data seed "12345"` once before random data steps    | Repeats data only under the same feature/input/VU path; not global uniqueness or deterministic traffic |
| Date / money                | Random date range / exact decimal amount                     | Inclusive bounds, ISO input dates, explicit output format and decimal precision                        |

- Unique exhaustion fails by default. `When unique data runs out, finish the user` permits a user to finish without another request; it lowers actual load. Set this policy before the relevant feeder.
- Provision enough unique data for warm-up plus measurement. For writes, use business-safe records and `LT_` names with tracked API cleanup.

## Live stop and capacity

Add a stop rule to setup when agreed. It observes completed HTTP attempts, requires enough samples and sustained breaches; generator warnings use a distinct reason. Stop prevents new journeys, gives active work a bounded finish time, then runs cleanup. Keep a finite profile and an independent hard maximum for ordinary runs.

For capacity, replace the ordinary profile with these setup steps (base URL and journeys remain):

```gherkin
    * Find capacity from 2 to 20 new users per second in steps of 2
    * At each capacity level, settle for 10 seconds and measure for 30 seconds
    * Capacity passes with at least 100 requests, 95% within 500 milliseconds and no more than 1% failed
    * Finish capacity search within 10 minutes
    * Stop new load when more than 10% of requests fail in the last 20 seconds, with at least 100 requests, for 5 seconds; give active journeys 30 seconds to finish
```

- Closed alternative: `Find capacity from 2 to 20 users working at the same time in steps of 2`. Do not combine capacity with ordinary injection, request-rate throttle or a separate hard maximum.
- Each level prepares/warms/loads/cleans independently. Capacity evaluates only its measurement window. Window verdicts, last passing and first failing levels are in `target/overcell/<feature>/capacity-summary.txt`.
- HTTP 429, insufficient samples, account/generator limits, runtime/cleanup failures and time-budget exhaustion are inconclusive. Report measured load and uncertainty, not a universal maximum. All passing levels give only a lower bound.

## Bounded diagnostics

- Enable with `-Dovercell.samples.enabled=true`; defaults: total 100, per-kind 3, every 1 (`-Dovercell.samples.total`, `.per-kind`, `.every`). JVM properties, not Gherkin steps.
- Each Gatling run directory gets `failure-samples.jsonl` (failed-attempt metadata) and `response-samples.jsonl` (HTTP 400–599). Files are written after the run.
- No raw URL, error text, headers or response body is stored. Labels and correlation values are SHA-256 keys. JSON keeps only a bounded, masked structural shape.
- With `overcell-synaps`, both files travel in the report zip; no extra step is needed.
