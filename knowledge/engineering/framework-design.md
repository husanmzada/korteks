# Framework design (Neyron, Overcell and the next framework)

A framework is a product whose users are testers and whose public API is step text. Design it from the feature file inwards.

## Public API and what is internal
| Public — projects depend on it, it changes only with a deprecation | Internal — free to change |
|---|---|
| Step texts and their parameter types | `session`, `state`, `driver`, `utils` packages |
| `configuration.yaml` keys, `-D` properties, `env/*.properties` keys | Class and method names |
| Placeholder syntax `{{…}}` | Spring wiring |
| `RunListener` and other extension interfaces | Report HTML internals |
| Maven coordinates and versions | |

The catalogue of public step texts is `verify/steps/<module>.lock`: one sorted line per step pattern per module.
A change that removes or rewords a line without an alias fails the catalogue check.

**Deprecation:** the old text stays as a second annotation on the same method for one minor version; the README row is
marked `(deprecated → new text)`; the changelog line names the release that removes it.

## Step design
- One step = one intention a tester would say aloud. Two verbs joined by "and" are two steps.
- Grammar: `<Verb> the <thing> [qualifier] [to|as|with|within <value>]`. Verbs are a closed list (`Set`, `Send`, `Verify`, `Store`, `Wait`, `Click`, `Type` …); a new verb is added on purpose, never by accident.
- Parameters are quoted `{string}`; numbers that are counts or seconds are `{int}`; domain values get a parameter type (`{time}`, `{rate}`).
- Lists and maps come as a data table under a step ending with `listed below`; long text as a doc string under `… below`.
- Negative forms are separate steps with the same sentence shape (`is` / `is not`), never a boolean parameter.
- The same sentence means the same thing in every module and in both frameworks.

## Layers and module boundaries
```
steps/<area>/XSteps      annotation + one session call; no if / for / try; never imports state
session/XSession         facade of the module: resolve placeholders, validate, orchestrate states; exposes verbs, not states
state/<area>/XState      holds data or a resource; resets through the scenario lifecycle
config/                  typed settings
```
Module direction: integration modules (reporters, organisation-specific modules) → technology modules → shared → core. A technology module never knows another technology module; shared logic moves down.

## Extension points
- A new technology or integration = a new module with `module/<Name>Module` (`@ComponentScan` of its root package). No fork, no change in core.
- Lifecycle: implement `RunListener` (Neyron) / `ScenarioScoped`, `RunListener` (Overcell).
- Reporting: implement the capture receiver of `neyron-reporting` (as `neyron-synaps` does) / `overcell.core.report.RunListener` (as `overcell-synaps` does).
- Test projects contain test material only; logic a project needs becomes a step in a module.

## Configuration
One loader (`ConfigurationFile` → section → typed config). Unknown keys fail the run with the list of known keys.
System properties are read in one class (`RunSettings`). Secrets come from the environment or a gitignored file, never from a feature.

## Errors a tester understands
Every failure says **what was expected, what was found, where, and what to change**:
`Json path 'data.items[0].id' is a string, not a number — use {{number:…}} or fix the path`.
Raise `AssertionError` for a failed check and a framework setup error for a wrong step, locator, file or setting.
Never `RuntimeException("Failed to …", e)` and never swallow a parse error into an empty value.

## Reporting, versioning, performance
- Steps do not write to the report; sessions do, through one reporter facade.
- SemVer per module; a released version is immutable; one changelog line per release in the module README.
- Any change to a module's code needs its version raised in the parent POM property (`neyron.<module>.version` / `overcell.<module>.version`), a line in the module README changelog, the README dependency example, and a row in `verify/steps/CHANGELOG.md` (the verify tests check them).
- Startup budget: first step starts ≤ 5 s after JVM start on the reference machine; parallel scenarios share no mutable static.

## Docs from code
The README step tables stay hand-written for the meaning column, but the `verify` module proves both directions:
every annotation text appears in the README, and every README step exists in code. Korteks `steps/*.md` are generated from the same READMEs.

## The verify module
`verify/` in each framework repository depends on the framework version under test:
1. `StepCatalogueTest` — `steps/*.lock` match the annotations; no duplicate pattern in one runtime.
2. `StepReadmeTest` — README ↔ annotations.
3. `FrameworkLayerRulesTest` — ArchUnit over the jars: steps → session → state, no technology module cross-import.
4. Smoke tests — one feature per step family against a local mock server, database container and page fixture.
5. `SynapsIngestContractTest` — the payload sent to Synaps ingest matches the published schema.
6. `StartupBudgetTest`.

## Add a step — recipe
Session method → step method → README row → step lock → local install → `verify` green → merge request → maintainer releases.

## Java package names (Neyron)
Neyron keeps short package roots (`api`, `web`, `shared`, `module`). `neyron-core/src/main/resources/cucumber.properties` uses them as Cucumber glue, Spring discovers module configurations under `module`, and JUnit loads providers by class name. A library with overlapping package names can interfere with discovery; reconsider only when a real collision is reproduced.
