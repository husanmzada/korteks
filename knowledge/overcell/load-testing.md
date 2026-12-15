# Load testing with Overcell

Overcell is a no-code load test framework: Gherkin features → Gatling (open source). Every step with examples: `overcell/steps.md`. It is separate from Neyron — load features live in their own load project, never in a Neyron functional project.

## Project layout

- `pom.xml` (only `overcell-*` dependencies), `configuration.yaml`, `env/default/<project>.properties` (endpoints; addresses and accounts as `${VAR}`), `env/local/<project>-local.properties` (gitignored, real values), `blocks/*.feature` (`@block` steps shared by several features), `data/*.csv`, `files/`, `features/**/*.feature`.
- env works as in Neyron: `env/local/` is read automatically on top of the chosen environment, `{{env:key}}` also reads the UPPER_SNAKE CI variable (`app.password` → `APP_PASSWORD`, `APP_PASSWORD_B64`), and `${VAR}` in a value reads that CI variable. Passwords live only in `env/local` and in CI variables.
- **Every file a feature reads is committed with the feature** (`data/*.csv`, `files/`, blocks) — never gitignored, or the feature fails on every other computer (`CSV file … does not exist`, then `uses username, but nothing saves it earlier`). This includes generated CSVs of throwaway load-test accounts. Only env credential files stay gitignored. Before the merge request check that `git ls-files` lists every file the feature reads.
- `configuration.yaml` is committed too; it holds no secrets.

## Running

- `mvn verify` with the pom parameters (`overcell.env`, `overcell.tags`, `overcell.features`, `overcell.name`, `overcell.dry-run`), or IntelliJ ▶ next to a feature or scenario. Many projects add a small `./load` wrapper script: `check <name>` (plan only — no login, no load), `smoke <name>` (each journey once), `<name>` (one feature), `<name> <line>`, `clean <name>` (only the clean-up of a stopped run), `--env perf <name>`.
- Exit code 0 passed, 1 a target broken or run error, 2 nothing started (feature mistakes listed with line numbers).
- Results go to Synaps when `overcell-synaps` is on the classpath and a Synaps url and token are set; the run is live (every 5 s).
- Windows: when `PATH` has two `java.exe`, launcher scripts may break. Keep one Java on `PATH`.

## How a run goes and how long it takes

- Order of one run: Maven starts Overcell → the feature is compiled into a load plan (`check` stops here) → setup (logins, tokens) → `@before` once → warm-up if declared → **the measured load** (the profile) → `@cleanup` once → reports. Login, `@before` and `@cleanup` are not in the statistics.
- **The profile decides how long the load lasts, not `Stop the test after …`** — that step is only the upper limit. `1 user arrives at once` = one virtual user walks the journey **once** and the load is over; that is a smoke, not a load test.
- `smoke` does the same on purpose for every journey (profile and targets are skipped, warm-up too).
- A flow that one account can only do one at a time is measured with one user repeating it — `1 user arrives at once` and the journey inside `Repeat the steps below for 5 minutes` … `End the repeat` — or with more accounts. Read-only flows have no such limit: many virtual users can share one token (mind the 429 rule below).
- Results of one run in `target/overcell/<feature>/overcellsimulation-<timestamp>/`: `index.html` (Gatling report, per request), `business-operations.tsv` (per `Measure the steps below together` block), `simulation.log` (binary). `@before`, warm-up and clean-up have their own folders `before/`, `warm-up/`, `clean-up/`; smoke runs go to `target/overcell/smoke/<feature>/`; `pending-cleanup.tsv` appears after a stopped run.

## Shape of a load feature

- 1 feature = 1 load test. The first scenario ("How the load is given") holds the setup only: authentication, `Send all requests to …`, how many users arrive, the targets ("… must answer within …", "No more than 1% … may fail"). No `Background`.
- Every other `Scenario` = one user journey; `@weight=N` tags split the users between journeys (all or none, sum 100). Steps that several features need go into a `blocks/` feature (`Do the steps of "blocks/…"`).
- `@before` scenario (at most one, written before the journeys): runs once, by one user, before the load — it prepares what the load needs. Values it stores reach every virtual user and `@cleanup` as `{{key}}`. If it fails, the load does not start and `@cleanup` still runs.
- `@cleanup` scenario: runs once after the load and deletes what the load created (`Add "{{id}}" to the clean-up list "…"` in the journey, `For each value in the clean-up list …` in `@cleanup`). A stopped run saves the lists and the `@before` values in `target/overcell/<feature>/pending-cleanup.tsv`; the next run or a clean-only run finishes it.
- Give every request a business name with `and call it "<name>"`; targets per request use that name. Measure a business step as one with `Measure the steps below together as "<name>"` … `End the measurement`.
- Names of everything a load test creates start with `LT_` (functional tests use `QA auto…`), so it can be found and cleaned up.

## Warm-up

- `Before measuring, 2 users warm up the system for 30 seconds` adds a separate phase: setup → `@before` → warm-up → measured load → `@cleanup`. The measured profile is still required.
- Warm-up uses the same journeys, weights, feeders and rate cap. Unique feeder rows are consumed in both phases; provision enough data.
- Warm-up requests are excluded from measured p95, error rate and SLA. A warm-up KO prevents measurement and still runs cleanup. Smoke skips warm-up.

## Current capabilities

- See `overcell/authoring-guide.md` for choosing profiles, authentication, data and diagnostics; exact syntax and recipes are in `overcell/steps.md` (its last section, "Step kataloqu", lists every step pattern by module). Changing Overcell itself: `overcell/internals.md`.
- Modules are versioned independently (`overcell-core`, `-http`, `-auth`, `-data`, `-metrics`, `-synaps`). **The current versions are the `<overcell.*.version>` properties of the Overcell parent pom.** A project pom has one property per module it uses — never one common version.
- `check` validates every step against the jars in the project pom: `unknown step "…"` means the project pom is older than the step — raise that module's version.
- A variable that a loop sets is not "saved" for the validator ("uses X, but nothing saves it earlier"). Store the value from a response instead.

## Rules

- **Real load only on a performance environment.** On a shared test environment only an agreed, low smoke — it is shared with functional tests and manual testers.
- **Start every new feature with a smoke**: one user, check 0 KO and the created data, then raise the profile.
- **Login is not load.** Log in once before the load and let all virtual users share the token.
- **Concurrent runs share the system's limits.** Login limiters, daily quotas and sessions count across every run at that moment. Run login-heavy or write-heavy features one at a time and keep write journeys at a low weight.
- **Read journeys must not read what write journeys delete.** Taking `$.data[0]` of a list while another journey creates and deletes the newest items gives 404. Read from page 2 on, or read items the load does not touch.
- **Two features with the same file name share one result folder** (`target/overcell/<slug>/` is built from the file name only). Give every load feature a unique file name.
- **One session per user**: when the system revokes old sessions on a new login, nobody else may log in with the load test's account during the run.
- **Data**: feeders read tables, CSV, JSON/XML or read-only SQL (`SELECT` / `WITH`, loaded before the load); streaming CSV steps use bounded memory. Use `unique` for finite data. Exhaustion fails by default; explicitly finishing users reduces achieved load and must be reported.
- **Cleanup** after creating data: through the API in `@cleanup`, never by guessing in the database.
- **Check the generator before trusting a run.** A run with a generator warning or generator-side errors (`BindException: Can't assign requested address`, `Too many open files`) measured the load machine, not the system — do not make it a baseline. At high rates use `Reuse connections between users`.
- **429 Too Many Requests = a rate limit, not a slow system.** All virtual users on one account usually hit a per-user gateway limit; report "one account hits the gateway limit", not "the system cannot take N users". Several accounts from a CSV feeder tell a per-user limit from a system-wide one.
- **A failed request ends that virtual user's journey** (unless it is set to keep going). The steps after it are not sent, so their counts drop. Read the per-request counts as a funnel.
- `Send at most N requests per second in total` caps the rate, but Gatling then ignores every `The user waits …` pause.
- Async APIs: `Send the "GET" request to … until the value at json path "…" equals "…", waiting up to … and trying every …` polls; a timeout is a failed request.
- Load results are not functional results: never report a load run as a test pass rate. Broken targets are performance findings with the report, profile and environment.

## Traps

- `--name` (and IDE scenario runs) builds the result folder from the scenario name, so a `:` in a scenario name stops the run on Windows (`InvalidPathException`) — use ` - ` in titles.
- A `@cleanup` whose clean-up lists are empty sends no request and fails ("There were no requests sent during the simulation"), saves `pending-cleanup.tsv` and blocks the next run — let every clean-up send one harmless GET first.
- `{{env:…}}` is not resolved inside profile step numbers ("unknown step"), so one feature per profile.
- A request name used in two journeys is refused at check time.
- `pending-cleanup.tsv` holds the `@before` values, session cookies included — never print or share it.
