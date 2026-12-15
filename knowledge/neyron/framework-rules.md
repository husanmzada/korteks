# Rules for changing the Neyron framework

Only relevant when you edit the framework repo itself. For architecture, step contracts and verification also read `knowledge/engineering/framework-design.md`.

- **No code comments** in framework code (`//`, `/* */`, Javadoc). Explain in the README instead.
- **Never delete unused framework code on your own.** Unused code usually means a missing step; report it and propose the step. Delete only after the maintainer agrees.
- **Keep the repo lean**: framework checks live in the `verify` module (smoke features against local fixtures, step catalogue, layer rules); no other test projects or helper scripts.
- When a step is added, changed or removed, update that module's README in the same change, and the step lock in `verify/steps/<module>.lock`.
- Test project poms depend only on Neyron modules; libraries they need (JDBC drivers, PDF tools) are normal dependencies of the right module.
- **Build and deploy from the terminal**, never from the IDE while it rebuilds: an IDE build during `mvn deploy` can wipe `target/classes` and publish a partial artifact. After a deploy, projects need a Maven reload (`mvn -U` or the IDE's "Reload All Maven Projects").
- Local check before releasing: `mvn -q install -DskipTests -pl neyron-<module> -am`, run `mvn test` in `verify/`, and run a project scenario against it.
- **Versions** are the `neyron.<module>.version` properties of the parent pom; each module is versioned on its own. The module READMEs show the current version in their dependency snippet (checked by `verify`).
- A released version never changes: a new step or fix goes into the next version, with a line in the module README changelog and a row in `verify/steps/CHANGELOG.md`. A SNAPSHOT changes with every deploy; projects get it with `mvn -U`.
