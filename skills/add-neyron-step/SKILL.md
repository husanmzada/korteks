---
name: add-neyron-step
description: Use when a feature needs a step that Neyron does not have and no combination of existing steps can do the job — e.g. "add a step to Neyron", "missing step", "extend the framework with …", "step yoxdur", "Neyron-a step əlavə et", "yeni step yaz". Adds the Java step to the right module of the local Neyron repo in its existing structure, updates the module README and step lock, builds and verifies it locally and prepares the change for review; the maintainer releases after the merge. Not for writing feature files (write-api-feature, write-web-feature).
---

# Add a step to Neyron

Read first: `knowledge/neyron/framework-rules.md`, `knowledge/engineering/framework-design.md` and the module's step list in `knowledge/neyron/steps/<module>.md` (plugin root = two levels above this skill's base directory). Framework repo: the local Neyron clone (ask for its path if it is not obvious). If it is not cloned, stop and tell the user.

## 0. Is a new step really needed?

- Search all `knowledge/neyron/steps/*.md` and the module READMEs in the repo for the behaviour, not only the wording. A step that does the same with other words is reused, not duplicated.
- A combination of existing steps that reads well in the feature wins over a new step.
- Anything technology-wide goes to its module (`shared`, `api`, `web`, `database`, `tools` …). A new module only for a new technology or integration.
- Tell the user in one line which step you will add, to which module and why nothing existing fits; continue unless they object.

## 1. Check the repo — stop on any surprise

1. `git status --porcelain` — any uncommitted change → **stop** and tell the user (it is their work in progress). Do not stash, commit or discard it.
2. Default branch: `git symbolic-ref --short refs/remotes/origin/HEAD`. If the user develops on another branch, ask which branch the step should start from.
3. `git fetch origin`, then `git switch -c feature/add-<short-step-name> origin/<base>`.
4. Version: the module version is the property `neyron.<module>.version` in the parent `pom.xml`. A released version never changes — the step goes into the next version. Ask the user before raising it.

## 2. Write the step

- Put it in the module's existing step class for that area (`<module>/src/main/java/<root>/steps/<area>/*Steps.java`); a new class only when the area has none, in the same package style as its neighbours.
- Copy the neighbours: annotation and wording pattern (`Store …`, `Verify …`, `Set …`, quotes around parameters), injected state and helper classes, error messages, logging to the report. Reuse the module's helpers instead of writing new utilities. Steps → session → state.
- **No comments** in the code.
- Update the module's `README.md` in the same change: the exact step text in the right table, an example value, and a recipe line if the use is not obvious. Add the pattern to `verify/steps/<module>.lock` and, for a new version, the changelog lines.

## 3. Build and prove it

1. `mvn -q -pl neyron-<module> -am install -DskipTests` from the terminal (IDE idle). A build error → fix it or stop; never push a broken build.
2. `mvn test` in `verify/` — catalogue, README and layer checks; add a smoke scenario for the new step to the module's smoke test.
3. Use the step in the project feature that needed it and run that scenario against the locally installed version. Show the user the green (or correctly red) result.

## 4. Commit and review

- Show the diff summary and ask before committing. After the user agrees: commit with a clear message (what the step does and why), push the branch and open a pull/merge request to the default branch.
- **Do not deploy or release.** The maintainer releases after the merge.

## 5. After the merge

- Refresh the step copies: `bash <plugin>/scripts/steps-sync.sh` regenerates `knowledge/neyron/steps/` and `knowledge/overcell/steps.md` from the framework READMEs.
- Continue writing the feature with the new step.
