---
name: write-web-feature
description: Use when asked to write or extend a browser (UI) test with Neyron — crawls the real screen first, prepares data through the API, then writes the Cucumber feature with Selenium steps and its JSON locators, checking both the page and the stored result — e.g. "write the web test for sending an order to approval", "automate this screen", "UI automation for …", "selenium test", "end-to-end test through the UI", "add a locator". Azerbaijani — "web testi yaz", "UI testi", "ekranı avtomatlaşdır", "brauzer testi", "lokator əlavə et". Not for API-only tests (write-api-feature) or a missing step (add-neyron-step).
---

# Write a web feature

Read first: `knowledge/neyron/test-standard.md`, `knowledge/neyron/feature-style.md`, `knowledge/neyron/workflow.md`, the "Locators" and "Web" sections of `knowledge/neyron/framework-notes.md`, and the project's `locators/` (plugin root = two levels above this skill's base directory).

## Steps
1. **Know the screen.** If the project has no description of it, crawl it: headless Chrome (Selenium), log in, open the screen, list visible buttons/inputs/dialog texts and the API calls each action makes (Chrome performance log). Use only data you create; never confirm irreversible actions on real data.
2. **Prepare data through the API** inside the scenario (faster and stable). Do the UI part only for what the test is about. When the UI itself creates the object, take its id from the browser's call: `Wait up to "<s>" seconds for the browser to call "<url part>" and store the response body as "<key>"`.
3. **Look up every step** in `knowledge/neyron/steps/web.md` (and api, shared, database for set-up and checks). Missing and general → `add-neyron-step`.
4. **Write the feature** in `features/web-features/<area>/<business-action>.feature` (scenario titles: full sentences with the expected result) and its locators in `locators/<area>/<business-action>.json` (shared login locators in `locators/common.json`).
5. Locators: first the semantic types — `{"type": "role", "value": "button|Send"}`, `label`, `text`, `placeholder`, `testid` — then XPath/CSS with `{{…}}` placeholders for dynamic values (`//tr[contains(normalize-space(.), '{{orderNumber}}')]`), `normalize-space(.)` for text React splits, `shadow` (`host >>> inner`) for web components. Check that a locator matches one element (`web.strictLocators: true` while writing).
   Two users (sender → approver) in one scenario: `Switch to the browser "approver"` … `Switch back to the main browser`. Log in once per run where possible: `Save the browser session as "<user>"`, later `Restore the browser session "<user>"`.
6. Check both the screen and the result: status text on the page and the database/API state.
7. **Run headless** with retries off: `mvn -q clean test -Dneyron.web.headless=true -Dsurefire.rerunFailingTestsCount=0 -Dcucumber.features=<file>`. A failed step leaves "Page at failure", "Network at failure", the browser console, `page-at-failure.html` and a screenshot in the report; `web.video: failed` adds a step-by-step `video.gif` — look at them before changing the test.
8. Separate environment failures (blank login page, browser crash) from test or product failures; rerun the former.
9. Clean the environment and report.

Web `Verify …` steps retry up to `waits.default` by themselves — no wait step before them; for background loading wait for the browser's API call. Never a fixed `Wait for "<n>" seconds`. Several checks of one result → `@soft`; red because of a known bug → `@bug-<id>`. Before reporting, go through the self-check in `test-standard.md`.
