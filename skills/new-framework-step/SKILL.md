---
name: new-framework-step
description: Use when designing or changing steps, sessions, states, modules or extension points inside a test framework itself — Overcell, a new Neyron module or step family, or a future framework — or when reviewing a step's wording, layering and documentation against the framework standard. Phrases — "add a step to Overcell", "new Neyron module", "design the step grammar", "refactor the session", "new step family", "framework extension point". Azerbaijani — "Overcell-ə step əlavə et", "yeni Neyron modulu", "step qrammatikası", "framework-ü genişləndir". Not for the everyday case of one missing Neyron step while writing a feature — use add-neyron-step (it follows this standard); not for writing features.
---

# Design a framework step (Neyron, Overcell, future frameworks)

Plugin root = two levels above this skill's base directory. Read `knowledge/engineering/framework-design.md` and the module README.

## 0. Is it needed, and where?

- Search the step lists (`knowledge/neyron/steps/*.md`, `knowledge/overcell/steps.md`, module READMEs) for the behaviour.
- Overcell code layout (steps → session → state per module, Gatling DSL only inside lambdas, `LoadSession.share`) and how a step is added: `knowledge/overcell/internals.md`.
- A readable combination of existing steps wins. Integration-specific logic (a reporter, one product's login) goes into its own module.
- A new module only for a new technology or integration; tell the user first.

## 1. Write the sentence before the code

- One intention, one sentence: `<Verb> the <thing> [qualifier] [to|as|with|within <value>]`.
- Verb from the module's closed list; same sentence shape as its neighbours and as the other framework.
- Parameters quoted; counts and seconds `{int}`; domain values through a parameter type; lists as a table under `… listed below`; long text as a doc string under `… below`.
- No technical word a tester would not say. Negative form = a second step, not a flag.
- Show the sentence and two example lines of a feature to the user; continue unless they object.

## 2. Layers

1. State (only if new data or a resource is held): `state/<area>/XState`, reset through the scenario lifecycle.
2. Session: the verb as a method — resolve placeholders, validate now, call states, report. Error messages say what was expected, what was found and what to change.
3. Step: annotation + one session call. No `if`, `for`, `try`; no import of `state`. No comments. No new `ObjectMapper`, HTTP client without timeouts, `System.getProperty` outside the settings class, `RuntimeException("Failed to …")`, or swallowed parse error.

## 3. Public API care

Changing step text breaks existing feature files. Keep the old text as an alias for one minor version, mark the README row `(deprecated → …)`, add the changelog line. Configuration keys follow the same rule. Get the maintainer's approval before removing framework code.

## 4. Document

README table row with the exact text and an example value; a recipe line when the use is not obvious. After the merge, `scripts/steps-sync.sh` refreshes the copies in this plugin.

## 5. Verify

Local install of the module, then `mvn test` in the framework's `verify/` module: step catalogue (`steps/*.lock` updated on purpose), README match, layer rules, and the smoke test of the step family — add a scenario that uses the new step. Say exactly what ran and what it showed.

## 6. Hand over

Open a pull/merge request to the default branch. The maintainer releases from the terminal. Never release and never change a released version yourself.
