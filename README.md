# Korteks

A Claude Code plugin for writing tests with two open frameworks:

- [Neyron](https://github.com/husanmzada/neyron) — low-code functional tests: Cucumber + Spring, REST/SOAP/GraphQL, SQL/Mongo/Redis, Kafka/JMS/RabbitMQ/mail/SFTP, Selenium, Appium.
- [Overcell](https://github.com/husanmzada/overcell) — no-code load tests: Gherkin features compiled to Gatling simulations.

Korteks gives Claude the test standard, the feature style, every step of both frameworks and step-by-step workflows, so features come out the same way every time: probed against the real system first, self-contained scenarios, real assertions (response, schema, database), negative cases, clean-up and no secrets in git.

## Install

```bash
claude plugin marketplace add husanmzada/korteks
claude plugin install korteks@korteks
```

## Skills

| Skill | When |
|---|---|
| `framework-testing` | entry point: picks the kind of test and the next skill |
| `write-api-feature` | one Neyron feature per endpoint: happy path, schema, database, auth, not found, validation, status rules |
| `write-web-feature` | Neyron browser test with JSON locators, data prepared through the API |
| `write-load-feature` | Overcell load test for a business flow: profile, SLA, data, clean-up |
| `cover-module` | every uncovered endpoint of a module, in one loop, one merge request |
| `cover-module-load` | every endpoint of a module under baseline, stress, spike, soak and capacity |
| `coverage-review` | gap matrix of existing tests and the missing scenarios |
| `add-neyron-step` | a missing Neyron step, added the framework's way |
| `new-framework-step` | designing steps, modules and extension points of a framework |

## Knowledge

`knowledge/INDEX.md` lists everything. In short:

- `knowledge/neyron/` — test standard, feature style, workflow, framework notes and traps, rules for changing Neyron, and `steps/<module>.md` (generated).
- `knowledge/overcell/` — load testing rules, authoring guide, per-endpoint load coverage, `steps.md` and `internals.md` (generated).
- `knowledge/engineering/framework-design.md` — step grammar, layers, extension points, versioning.

## Scripts

| Script | What it does |
|---|---|
| `scripts/steps-sync.sh` | regenerates the step docs from the Neyron and Overcell READMEs |
| `scripts/step-check.sh [--overcell] <features>` | checks every step line against the step docs, without Maven |
| `scripts/coverage-gap.sh <project> <swagger> [regex]` | swagger operations without a Neyron feature |
| `scripts/load-coverage-gap.sh <functional> <load> <openapi> [regex]` | endpoints with a functional test but no load journey |
| `scripts/load-profiles.sh <load project> [area…]` | generates baseline/stress/spike/soak/capacity features from blocks |
| `scripts/progress.py` | live progress of a running Neyron suite |
| `scripts/guard-credentials.sh` | hook: keeps credentials out of edits and out of committed env files |

## Credentials

The `PreToolUse` hook lets Claude read `env/local/*`, `users.properties` and `database.properties` to run tests, but never edit them, and refuses hard-coded addresses, passwords and tokens in `env/default/*.properties` and `configuration.yaml`: those are written as `${UPPER_SNAKE}` / `"{{env:key}}"` and filled from `env/local` or CI secrets.
