# Knowledge index

How to write tests with the Neyron (functional) and Overcell (load) frameworks. Read the files that fit the task; the step copies are generated, everything else is hand-written.

## Always relevant for functional tests (Neyron)
| File | What it holds |
|---|---|
| `neyron/test-standard.md` | the quality bar every feature meets, kinds of tests, self-check |
| `neyron/feature-style.md` | files, names, scenario body, tags, env files |
| `neyron/workflow.md` | probe → write → run → classify; what every API feature covers; never leave data behind |
| `neyron/framework-notes.md` | placeholders, GPath limits, locators, web traps, running, reports |
| `neyron/steps/<module>.md` | exact step texts per module (generated from the Neyron READMEs) |

Modules: `core` (run, config, env, placeholders), `shared` (values, random, dates, text, JSON, files), `api` (REST, SOAP, GraphQL), `database` (SQL, Mongo, Redis), `tools` (Kafka, JMS, RabbitMQ, mail, SFTP, Excel, PDF), `web` (Selenium), `mobile` and `desktop` (Appium), `reporting` (results to PostgreSQL), `synaps` (results to a Synaps server).

## Load tests (Overcell)
| File | What it holds |
|---|---|
| `overcell/load-testing.md` | project layout, running, shape of a load feature, rules and traps |
| `overcell/authoring-guide.md` | choosing profiles, auth, data, retry, capacity, diagnostics |
| `overcell/load-coverage.md` | per-endpoint load coverage standard |
| `overcell/steps.md` | every step with examples (generated from the Overcell README) |

## Changing a framework
| File | What it holds |
|---|---|
| `neyron/framework-rules.md` | rules for editing Neyron |
| `engineering/framework-design.md` | step grammar, layers, extension points, versioning, verify module |
| `overcell/internals.md` | Overcell code layout and how a step is added (generated) |
