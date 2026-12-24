# Contributing to GMSetzer

Start with [Docs/Development.md](Docs/Development.md): it explains requirements,
architecture, roadmap, checks and release procedure. The current package contracts
are in [Docs/README.md](Docs/README.md).

## Library boundary

Keep public types and current documentation independent of any consumer.
Application-specific adapters, session/revision models, UI and device test
reports belong in the consuming repository. Runtime library targets depend
only on this package's own modules and the Swift standard library; no sibling
checkout may be required. Preserve historical validation records as history.

## Workflow

1. Create a feature branch from `main` (`feature/m1-blocks`, `fix/…`).
2. Make the change with tests. Add newly passing specification example IDs to
   `Tests/SetzerSpecTests/Resources/baseline.json` in the same commit. Never
   remove a protected example to hide a regression.
3. Run `swift test` for library changes; after changes to the repository tools, run
   `swift test --package-path Tools/SetzerTools`. For speed-relevant changes,
   prepare the benchmark build/list and follow the measurement instructions
   in [performance measurements](Docs/Development.md#performance-measurements),
   including the direct driver for native Linux. Obtain the owner's confirmation before full benchmark runs
   or long test runs. Full CI runs for release tags and on manual dispatch.
   A separate Linux/Swift 6.2 PR lane builds ordinary and instrumented library
   code; local validation supplies the broader PR evidence.
   To include the separate `Tools/Package.swift` package in an authorized manual
   run, use `gh workflow run ci.yml --ref <branch> -f development_tools=true`.
   This adds Swift 6.2 macOS/Linux Debug and Release tool tests and Release
   benchmark listings without sampling. The default CI run only checks the
   library and `Tools/SetzerTools`. Development-tool jobs print their effective
   dependency pins because package-benchmark uses a different graph on Swift 6.2.
   If the library sources already have current qualification, use
   `-f development_tools_only=true` to run just the development-tool matrix.
   It uses an Intel macOS runner with Xcode 26.2 and an Ubuntu runner; the
   normal library tests also use Intel macOS with Xcode 26.2 to avoid ARM
   hosted-runner allocation failures. The optional Apple-target matrix still
   cross-builds every declared architecture; native Intel tests do not establish
   ARM runtime behavior.
   For maintenance-tool-only changes, `-f repository_tools_only=true` runs
   repository-tool Debug/Release tests on both native hosts. Native build caches
   require exact source/compiler/platform/SDK keys; tests still execute on a hit.
   Consumer-only checks never restore them. This focused profile cannot qualify
   a release. See the [cache scope](Docs/Plans/release-pipeline-efficiency.md#wp-r2-implementation-scope).
   To repeat only the eight documentation builds and frozen API check after
   unchanged runtime sources are qualified, use `-f documentation_only=true`.
   This mode takes precedence over the development-tool inputs. Documentation
   uses the same Intel/Xcode 26.2 image to avoid ARM runner allocation failures.
   For release qualification, add `-f apple_targets=true` to build all seven
   declared macOS/iOS/visionOS architecture/device/simulator variants with the
   existing Xcode 26.2 SDKs. This independent optional job builds all library
   modules at the deployment floors; it runs no device or simulator and installs
   no SDK. Include it with `development_tools=true` for the final release source.
   Add `-f release_consumer=true` to run the independent public-HTTPS consumer
   in Debug/Release on the existing library macOS/Linux lanes. Manual branch
   runs pin the exact checked-out revision. Releases first verify complete
   six-job main qualification of the exact tag commit through the Actions API,
   then call `consumer_only=true` with `consumer_tag=vMAJOR.MINOR.PATCH`. That
   mode runs fresh exact-version clients; manual rehearsals additionally test
   repository tools in Debug/Release. The mode
   omits repeated library, DocC, Apple and development-tool checks. To rehearse
   without creating a tag/draft/publication, dispatch `ci.yml --ref <branch>
   -f consumer_only=true -f consumer_tag=v1.3.0`. Rehearsal tooling must still
   have a runtime identity/client compatible with the selected published tag.
   Missing tag evidence, API errors, skipped steps or partial reruns fail closed.
   For an already qualified untagged branch, use `-f consumer_only=true` without
   `consumer_tag` to check only fresh revision consumers. This mode is restricted
   to manual branch dispatch, runs no library/tool/SDK suites and cannot qualify
   a release; tag calls still require complete exact-main evidence. The shell
   argument array stays nonempty for macOS Bash 3.2 with nounset.
   Its fifteen public-API groups extend the retained own WP25c consumer with WP12
   services, WP13 conversion, WP14 selections/extension writing and WP15 import
   transformation/combination plus standalone extension HTML. The current client
   requires the unreleased WP15 revision; older tags use their retained client.
   The dependency/cache/configuration paths are separate from the source checkout,
   and Git credentials plus SwiftPM netrc/keychain lookups are disabled.
4. Follow [feature-docs](.claude/skills/feature-docs/SKILL.md) to update the
   affected documentation with the implementation, including milestone,
   contract and validation changes.
   Build all eight DocC catalogs with `swift run --package-path Tools/SetzerTools setzer-tools build-docs`.
   Check the frozen 1.0 source API with `swift run --package-path Tools/SetzerTools setzer-tools check-api
   --graph-dir .build/documentation/symbolgraph`. Review behavioural/default/identifier
   changes separately; never regenerate the compatibility baseline to hide a break.
5. Open a pull request against `main`. The owner merges.
6. After a confirmed merge, follow
   [branch-cleanup](.claude/skills/branch-cleanup/SKILL.md) to verify and remove
   merged branches and clean worktrees. At every branch completion, reconcile
   README and affected documentation with current main. The owner authorised
   committing and pushing these descriptive documentation/skill corrections
   directly on main without another approval or docs PR (20 November 2026).
   This exception does not include code or executable workflows.

## Execution artifacts

Keep active contracts, API/spec baselines and deliberate regression fixtures in
Git. Full test/build logs, benchmark samples, profiles, generated inventories
and intermediate receipts belong in ignored `.artifacts/` or an explicit
external archive with a SHA-256 manifest. Record compact outcomes and remaining
gaps in Docs/Development.md; do not commit another run archive. See
`Docs/Validation/archive-index.json` for the pre-cleanup snapshot and backup.
Normal tests use small synthetic fixtures rather than historical measurement
campaigns. These fixtures never count as measured acceptance evidence.

## Rules

- English for code, comments, commits, pull requests and documentation.
- No runtime dependencies in the library targets. Development dependencies go
  into `Tools/` or test targets.
- Study other implementations for ideas and lessons only. Never copy, adapt,
  translate or port their implementation code, regardless of licence. Develop
  independently from specifications and our own requirements; preserve existing
  notices and the separate provenance of specification fixtures/generated data.
- Every bug fix comes with a regression test.
- The owner authorised macOS/Linux CI and source-only release preparation on
  20 November 2026. See [Releasing](Docs/Development.md#release-checklist) for checks and the draft
  release process. Releases, tags and making the repository public still
  require the owner's explicit confirmation before the step.
