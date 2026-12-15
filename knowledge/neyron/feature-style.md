# How feature files are written

Applies to every test project that uses Neyron.

## Files and names
- One feature file per API: `features/api-features/<area>/<business-action>.feature`, all tests of that API inside it.
- Web features: `features/web-features/<area>/<business-action>.feature`.
- File names are business actions in English, no technical words: `create-draft-order.feature`, not `post-orders-create-temporary.feature`.
- `Feature:` title is a short business name ("Create a draft order"). No description lines under it.
- `Scenario:` titles are full English sentences that state the expected result, so a business user understands them without reading the steps: "A complete order is sent and becomes «In approval»", "An order with missing data is not sent", "An order in approval cannot be deleted". Short labels ("Incomplete order", "Unknown tab") are unclear.
- Same wording for repeated cases in every feature: "<action> cannot be … without logging in", "A <object> that does not exist is not found / cannot be <action>", "A <object> id that is not a number is not found", "<object> with <wrong thing> is refused". Outline titles keep the placeholder: "The form is not saved with a wrong value: <case>".
- The title says the correct behaviour even when the test is red because of a bug.

## Scenario body
- **No `Background`.** Every scenario is self-contained: login, base url, path, request, checks.
- Every operation is its own block: blank line + `# comment` + steps. Examples: `# Log in as the buyer`, `# Create the order`, `# Check the response`, `# Check the order in the database`, `# Clean up: delete the template`. Reports group steps by these comments.
- **Everything inline**: request payload (`Set the json payload below on the request` + DocString), response schema (`Verify the response matches the json schema written below` + DocString), SQL (`Run the sql below on the database "<name>"` + DocString). No payloads/, schemas/ or queries/ files.
- Always name the database: `on the database "shop"`, never the default.
- Typed JSON values: `"{{number:key}}"`, `"{{boolean:key}}"`; plain `"{{key}}"` gives text.
- Many cases of the same check → `Scenario Outline` + `Examples` (`<column>` works inside DocStrings).

## Tags
- `@api` / `@web` on the feature, plus the area tag (`@orders`, `@templates`, `@approval`).
- `@positive` / `@negative` on each scenario.
- `@mutating` on every scenario that creates or changes data (the project pom serializes them).
- `@bug-<id>` on a scenario that is red because of a known bug (several allowed). Cucumber tag expressions have no wildcard (`@bug-*` does not work), so also add `@known-bug`: `-Dcucumber.filter.tags="@known-bug"` / `"not @known-bug"` runs the known bugs alone or leaves them out. Remove both when fixed.
- `@soft` on a scenario whose `Verify …` steps should all run and be reported together.
- `@smoke` on the positive scenarios that make the quick check of the project.

## env files
- `env/default/<project>.properties` holds only stable infrastructure: api base url, api version, endpoint paths, web urls. Endpoints nest: `shop.endpoint.create-draft-order=/api/{{env:shop.api.version}}/orders/create-temporary`.
- Addresses, accounts, passwords, tokens and database values are written as `${UPPER_SNAKE}` in `env/default` (read from the CI variable of that name); real values for a local run live in the gitignored `env/local/<project>-local.properties`. Never in features, never in git.
- IDs and test data live in the feature, never in env.

## Test project rules
- Test projects contain only test material (features, locators, env, files, `configuration.yaml`, `pom.xml`). No helper code.
- The project pom depends only on `neyron-*` modules. A missing library goes into the right Neyron module.
- Locators: `locators/common.json` (loaded for every feature) + `locators/<area>/<feature>.json` (same name as the feature file, without the `web-features/` level).
