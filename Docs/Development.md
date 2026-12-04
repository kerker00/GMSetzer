# GMSetzer development and releases

[Package guide and source contracts](README.md) · [Contributing](../CONTRIBUTING.md)

- [Current state](#current-state)
- [Requirements](#requirements)
- [Architecture](#architecture)
- [Validation](#validation)
- [Performance measurements](#performance-measurements)
- [Release checklist](#release-checklist)
- [Roadmap](#roadmap)
- [Licences and origins](#licences-and-origins)
- [Historical records](#historical-records)

## Current state

**4 December 2026 planning update:** the owner selected comprehensive native linting as 1.1 and paused further consuming-editor implementation until that library milestone is ready. Vale is excluded. The [1.1 execution plan](#11--comprehensive-native-markdown-linting) defines scope, pinned references, API boundaries, packets, PR-sized work packages and acceptance gates. It is planned work; released runtime remains 1.0.0 and no new validation is claimed. The existing parser-throughput branch is independent and preserved.

23 November 2026: M8 merged through PR #30 at `5f81308`. Release preparation
PR #31 merged at `418882f`, setting identity `1.0.0`, finalising the notes and
freezing the reviewed source API. The first stable source release is now 1.0.0.
Annotated `v1.0.0` now points to owner-confirmed `9d87e68`; the GitHub release
is published as the latest stable source release. Index submission remains open.
The 1.0 syntax scope is implemented; later syntax is roadmap work.

The prepared implementation at `4c21547` passes 263 Swift tests / 31 suites on
minimum Swift 6.2 macOS/Linux CI, optimized builds, 61 Python checks, six DocC
archives and the 610-declaration source API check. A fresh public-HTTPS consumer
resolves that revision without credentials and passes the retained probe.
The evidence-only follow-up at `8c42dae` also passes all three CI jobs in
[run 45134446590](https://github.com/kerker00/GMSetzer/actions/runs/45134446590).
The [1.0 preparation record](Validation/Release/1.0.0.md) retains exact receipts,
commands, hashes and limits. Documentation consolidation changes no runtime
source, API baseline, package manifest, fixture, dependency or workflow.

Documentation cleanup PR #32 merged at `a8ca98b`; merged-main
[CI run 45138594331](https://github.com/kerker00/GMSetzer/actions/runs/45138594331)
passes all three jobs. The two handbooks replace the old standalone documents;
there is no archive folder. Tagged [release CI](https://github.com/kerker00/GMSetzer/actions/runs/45157785373),
an independent exact-version public-HTTPS consumer and both source archives pass.
Next: follow the Index inclusion checks and submission steps. Owner confirmation
for an external inclusion request remains explicit. Warning-free DocC does not claim every member has a source summary;
minimum Apple OS runtime and consumer UI/device acceptance are not established
by CI.

## Requirements

- Preserve CommonMark 0.31.2 and the pinned GFM corpus with explicit profiles.
  Protect all recorded 652 CommonMark and 672 GFM example IDs; one new pass
  never compensates for a regression. Fixture/pin updates need separate review.
- Keep six pure Swift products, Swift 6.2, macOS 15 / iOS 18 / visionOS 2
  deployment declarations and Linux support. Library targets use only this
  package and the Swift standard library, with no Foundation or runtime dependency.
- Retain original source bytes, immutable validated trees, exact source/token
  coordinates, portable diagnostics and advisory edits. Validation stays active
  in Release. New syntax is opt-in through the existing extension boundary.
- Keep safe-default HTML, explicit raw-HTML/hook trust and original-byte fix
  preconditions. Protect legal literal fallbacks rather than treating unfinished
  Markdown as syntax errors.
- Use iterative built-in traversal, checked limits, hostile-input tests and
  measured performance. Arbitrary callbacks remain trusted compiled code.
  Depth limits do not promise bounded time/output or total peak memory.
- Keep application sessions/revisions, scheduling, themes, localization choice,
  file/network loading and UI/device tests with consumers. No sibling checkout
  may be required to build, test or release this package.
- Follow the [1.x source-compatibility policy](README.md#source-compatibility).
  Binary ABI, persistent trees/IDs, fixed timings and cross-edit identity are
  outside that contract.

## Architecture

| Product | Responsibility | Library dependencies |
| --- | --- | --- |
| `SetzerSyntax` | Validated tree, original ranges/tokens, source/index queries, portable diagnostics and fixes | Swift standard library |
| `SetzerParser` | Block/inline parser, profiles, checked custom rules and transforms | `SetzerSyntax` |
| `SetzerExtensions` | Optional front matter, footnotes, math, alerts and callouts | `SetzerParser`, `SetzerSyntax` |
| `SetzerHTML` | Full/prepared HTML, safe defaults, anchors and hooks | `SetzerSyntax` |
| `SetzerAnalysis` | Three opt-in native rules over an existing document; optional English/German messages | `SetzerSyntax` |
| `GMSetzer` | Re-exports, validated `MarkdownHTML`, footnote/admonition HTML composition | All five products |

Parsing works over contiguous UTF-8 bytes and a flat value tree. The pipeline
is block parsing, pre-inline transforms, inline resolution, post-inline
transforms. Block continuation uses projected physical lines over the original
source; inline delimiter/bracket state stays internal to one parse. References
resolve over the complete block tree. GFM syntax is core built-in selection;
optional syntax exercises the custom-node boundary.

`Document`, `SourceIndex`, `DocumentIndex`, findings and fixes are snapshot-bound.
Optional indexes/analysis are built only when needed; reparsing and rebuilding
services for a new snapshot remain linear work. There is no incremental parser
or input-streaming API. Progressive HTML starts after a complete parse and
retains its document; a soft group budget is not a memory cap.

Runtime table generation is reproducible from pinned source data under
`Scripts/Data`; Unicode/HTML tables carry versions, hashes and notices.
`Tools/` alone contains development/reference/benchmark package dependencies.
DocC builds use the installed toolchain; the library gains no plugin dependency.
Keep the portable byte-buffer path: adopting `Span`/`UTF8Span` requires an
availability check against deployment targets, not merely a current host build.

## Validation

Run from the repository root:

```sh
swift test
swift test -c release
python3 -I -m unittest discover -s Scripts
python3 -O -I -m unittest discover -s Scripts
python3 -I Scripts/build_documentation.py
python3 -I Scripts/check_public_api.py --graph-dir .build/documentation/symbolgraph
python3 -I Scripts/check_release_version.py v1.0.0
```

The last command is a version/notes preflight; it creates no tag. Use isolated
writable scratch/cache/config/security/module paths in restricted environments.
Do not replace public tree validation with an unchecked benchmark-only path.
Full benchmarks and long test campaigns follow existing owner authorisation.

`.github/workflows/ci.yml` runs minimum Swift 6.2 library/specification tests,
optimized builds and Python checks on macOS and Linux, plus warning-as-error
DocC/API checks. Local Debug/Release validation and independent consumers have
separate receipts. Current M8 cross-builds cover arm64 iOS 18 and visionOS 2;
these and host tests do not establish minimum-OS execution or consumer UI behavior.

Test source/token positions across LF/CRLF/CR, BOM, tabs, escapes/entities,
Unicode, invalid UTF-8/NUL, empty ranges and nested projections. Exercise
extension switches independently and in combinations, transform ownership,
strict/tolerant configuration, raw HTML/URL/hook policies, grouped/full equality,
cancellation, stale fixes and snapshot independence. Distinguish random/mutated
ASan runs from coverage-guided fuzzing, and retain exact source identities.

Reference tests live in `Tools/`, for example:

```sh
swift test --package-path Tools --filter 'ContainerReferenceTests|InlineReferenceTests'
```

Use the authoritative CommonMark/GFM fixtures for their different specification
versions; explain oracle differences instead of changing fixtures to match a
reference parser. The optional normalizer only removes generated void-tag closing
slashes, never text whitespace, attributes, code or original raw HTML.


Documentation consolidation removes the 36 superseded standalone documents
from the current tree after folding their active contracts into the two
handbooks. Historical prose remains in Git history, without an archive copy.
All 223 local links/fragments and 14 immutable historical Git targets pass.
All 61 Python checks, six warning-as-error DocC archives, the 610-declaration
API comparison and `v1.0.0` version/notes preflight pass. Non-Markdown source
and evidence bytes remain unchanged. No additional local runtime test,
benchmark or stress campaign is claimed for this documentation-only change.

## API compatibility checks

Build DocC and check the inventory with:

```sh
python3 -I Scripts/build_documentation.py
python3 -I Scripts/check_public_api.py --graph-dir .build/documentation/symbolgraph
```

The checker rejects removed/changed declarations, lost conformances and cases
added to existing enums, while allowing additive methods/types. Regression
tests exercise these boundaries. Further checks cover extraction-format
normalisation without accepting removal of the defining type or its extension
members. A new baseline is created only with
`--write-baseline`, which refuses to overwrite an existing file. Do not reset
the baseline to hide a breaking change.

Swift 6.2 omits `@Sendable` in some callback display signatures. Only this
display omission is accepted, and only when the complete actual source header
matches the baseline's lexical tokens, including each annotation's position.
A missing annotation, an annotation on another parameter or one found only
inside a function body still fails. The reviewed baseline is not rewritten
to accommodate the older compiler.

Symbol graphs do not establish behavioural compatibility, default-argument
values, raw string identifiers, binary ABI or specification correctness. Those
remain source review, protected tests and release-review responsibilities.

## Performance measurements

The [package README](../README.md#performance) gives a bounded M7 snapshot.
Its rows retain their measured source/runtime identity and are not timings for
the published 0.6.0 tag or fresh 1.0 results. Read the
[inline-input report](Validation/M7/inline-input-2026-11-22.md#completion),
[README control check](https://github.com/kerker00/GMSetzer/blob/418882ff66357ce17e968d389b62d77296d665db/Docs/Benchmarks.md#readme-control-check-23-november-2026)
and [historical measurement ledger](https://github.com/kerker00/GMSetzer/blob/418882ff66357ce17e968d389b62d77296d665db/Docs/Benchmarks.md) for exact scopes.

Compare matching CommonMark/GFM profiles over identical actual bytes with source
positions on for GMSetzer and C, including equivalent parse/tree teardown.
`swift-markdown` is context: its default features/tree differ. Keep parse,
pre-parsed render, optional annotations/indexes/analysis and composed pipelines
separate. Allocation request count, gross bytes, retained heap and peak RSS
are different measurements; do not infer one from another.

Commit the harness before a measured run. Record clean/dirty state, source and
executable hashes, Swift/OS/CPU/RAM, `Tools/Package.resolved`, options, actual byte
counts, sampling/warmup settings, units and raw output. Keep setup outside the
clock, avoid competing workloads and retain failed attempts. Build/list first:

```sh
swift package --package-path Tools benchmark list --target ParserBenchmarks
```

On native Linux, invoke the built `BenchmarkTool` directly after build/list,
following the [direct-driver report](Validation/M7/linux-x64-2026-11-21.md).
The SwiftPM parent caused measurable CPU competition in earlier runs. Run full
series only under the owner's applicable authorization; this documentation
cleanup runs no new benchmark or stress campaign.

The ratio goal remains at most 2× matching C time, aiming for parity. Original
Mac pure-parse absolute limits are 4 / 60 / 300 ms at nominal 100 KB / 1 MB /
5 MB; with all optional services they are 10 / 200 / 1000 ms. These are acceptance
goals on the declared measurement scope, not portable device guarantees. The
frozen M2 extra-total-parse allowance is 0.5 / 8 / 40 ms against its hashed M1
baseline. Selected callbacks and validation count inside it; an optimization
creates headroom rather than enlarging the allowance. New workloads require
explicit scoped acceptance rather than silently widening existing budgets.

Existing gates and inputs remain in place:

```sh
python3 -I Scripts/check_benchmark_budget.py /path/to/raw-results.md
python3 -I Scripts/check_m2_budget.py /path/to/raw-results.md
```

Use each script's `--help` and the archived receipt for baseline/variant options.
Progressive resource checking requires matching runtime/tool inventories and
raw records; never relabel old hashes as a measurement of newer code. The
[HTML-copy report](Validation/M7/html-copies-2026-11-22.md) and
[inline-input report](Validation/M7/inline-input-2026-11-22.md) link their actual
42-case / 126-check progressive resource results. No general C parity,
constant-memory or minimum-device latency claim follows from them.

## Release checklist

The owner merges. Existing source-preparation and push/PR authorization does
not create authorization for tags, release publication or Index submission.
Follow each explicit confirmation at its corresponding step.

1. Prepare `Docs/Releases/<version>.md` and the matching
   `GMSetzerVersion.current`. Review the source-compatibility policy and baseline,
   limitations, platform evidence, examples and notices. Merge the preparation
   PR and require successful merged-main checks.
2. After owner confirmation of the exact merged commit/version, fetch `main`,
   check a clean checkout and create/push an annotated immutable `vMAJOR.MINOR.PATCH`
   tag at that commit. Never move or overwrite a published tag.
3. `.github/workflows/release.yml` verifies tag shape, main ancestry, runtime
   identity and final nonempty notes; it reruns CI and creates a draft. Versions
   below 1.0 are prereleases. A rerun leaves an existing release untouched.
4. Verify the draft's exact notes, tag target, flags and zero uploaded assets,
   successful tagged checks, a fresh unauthenticated public-HTTPS exact-version
   SwiftPM consumer and both automatic GitHub source ZIP/tar.gz URLs. A revision
   consumer before tagging does not replace this exact-version check.
5. Publish after owner confirmation and record the URL, checks and immutable
   target under `Docs/Validation/Release/<version>.md`. Releases are source only;
   SwiftPM resolves Git tags, not release assets or a package registry. A tag
   is already publicly resolvable while a GitHub release remains a draft.
6. Prepare Swift Package Index inclusion with canonical URL
   `https://github.com/kerker00/GMSetzer.git`, checking an existing listing first.
   Review the exact externally visible request and obtain confirmation before
   submitting. After real builds exist, verify the six documentation targets
   and add only verified package/documentation/badge URLs to the README.
7. After a confirmed merge, follow the repository's
   [branch cleanup](../.claude/skills/branch-cleanup/SKILL.md): prove tip containment,
   protect open PRs and dirty worktrees, remove only verified merged branches
   and reconcile current documentation. The owner retains merge/publication control.

The [1.0 preparation record](Validation/Release/1.0.0.md) links local and minimum-
compiler checks, the retained independent consumer probe and prepared Index data.
Published [0.4.0](Validation/Release/0.4.0.md), [0.5.0](Validation/Release/0.5.0.md)
and [0.6.0](Validation/Release/0.6.0.md) records describe their own tags.

The Index's [inclusion requirements](https://swiftpackageindex.com/add-a-package)
are a public root Swift package, a SemVer tag, valid latest-toolchain
`swift package dump-package` JSON and a compiling package. Version 1.0 is not
required merely for inclusion. Root `.spi.yml` lists all six documentation
products with `GMSetzer` as the landing target. SPI injects its documentation
plugin; no runtime/plugin dependency is added to this library. Local catalogs
and CI establish package readiness, not an accepted SPI listing/build.

## Roadmap

Later stages are proposed work packages, not published capabilities or dates.
Minor-version labels express sequence and can be split by acceptance needs.
Finish the existing stable release before introducing more syntax. Preserve
CommonMark/GFM and 1.x source compatibility: new syntax is independently opt-in
with exact original-byte provenance and a defined safe HTML policy. Use custom
nodes; adding cases to existing public enums is outside the minor-release policy.

### 1.0 — publish the existing scope

CommonMark/GFM, optional front matter/footnotes/math/alerts/callouts, original-byte
trees/tokens, position/query/analysis services and full/progressive HTML are
implemented. M8's validated HTML facade, six DocC catalogs and API guard are
merged. Complete owner review of the declared API/documentation and M7 robustness/
performance scope, verify the exact merged release source and follow the release
checklist. No intermediate 0.7 tag is required; new syntax stays outside 1.0.

### 1.1 — comprehensive native Markdown linting

**Owner direction, 4 December 2026:** make GMSetzer the common native analysis
engine; complete this library milestone before resuming the consuming editor's
feature work. Vale is excluded for now. This section is the implementation plan,
not a claim that 1.1 exists. Released identity remains 1.0.0 until release
preparation. Baseline: `origin/main` `819e7d8`; the separate, unmerged
`feature/parser-throughput` work is preserved and is not an implicit prerequisite.

The former 1.1 proposal for new wikilink/attribute grammar moves to the following
syntax milestone. Linting must not silently activate that grammar. Existing
heading source anchors remain distinct from content-derived fragment identifiers.

#### Scope and release boundary

The goal is one analysis API for Markdown structure, consistency, accessibility,
document metadata and project integrity, with independently selectable rules,
exact original-source locations, explanations and advisory edits. Rules operate
on the same parse semantics as rendering. Valid literal Markdown fallbacks are
not parser errors; style rules can explicitly flag suspicious forms.

The reference inventory below freezes **427 overlapping reference entries**,
not 427 distinct GMSetzer rules: 53 active markdownlint rules, 80 maintained
remark-lint packages, 74 mdsmith rules, 91 rumdl entries, 68 documented
obsidian-linter rules, 38 mado entries and 23 gomarklint rules. Count and option
claims apply to those exact revisions, not the comparison website's moving
headlines. The mdsmith comparison is discovery material; upstream rule documents
and independently authored acceptance fixtures define each reference comparison.

Conflicting upstream defaults are separate named option profiles, not rules to
activate simultaneously. Track feature coverage, option/default parity, finding
parity and fix parity independently. Record deliberate differences with fixtures;
a faster or newer tool is not automatically a correctness oracle for another.

1.1 includes native equivalents of the document-local Markdown rules within
CommonMark/GFM and GMSetzer's already supported extensions; deterministic
front-matter/schema/metric rules; project checks over caller-supplied snapshots;
and explicit, safe source-edit planning. Equivalent findings from several
references map to one canonical rule rather than duplicate messages.

The following boundaries are deliberate and must appear in the coverage ledger:

- **Vale, general grammar/style-guide engines and LLM judgment:** outside 1.1.
  Literal terminology/replacement lists and deterministic numeric metrics remain
  possible without a language model. No built-in claims of linguistic correctness.
- **New foreign grammars:** full MDX/JSX, Quarto, Pandoc/MyST and directive grammars
  are not smuggled into this lint release. Rules requiring them are marked
  `unsupported-syntax`; recognised opaque regions or caller-supplied, validated
  facts may be checked, with that narrower scope named. No full flavour-parity claim.
- **Execution/distribution products:** CLI/LSP servers, editor plugins, npm custom
  JavaScript execution, CI hooks, build execution and embedded-code formatters are
  host products, not new runtime dependencies or library targets. Deterministic
  checks of their supplied data can still use the analysis API.
- **Networking/files:** hosts load files, resolve permissions and obtain HTTP or
  build receipts. The library neither crawls the filesystem nor fetches URLs.
  Missing, inaccessible, excluded and unknown targets are distinct outcomes.
- **Schema dialects:** provide the named declarative schema subset below; do not
  advertise complete CUE, JSON Schema, TOML or YAML language compatibility.
- **Formatting:** provide local fixes and explicit batch plans. A whole-document
  Markdown writer, general Prettier/Panache parity and formatting embedded code
  remain separate work. Syntax-preserving fixes cover overlapping lint functions.

These boundaries do not remove rows from the inventory. Every row must receive
one of `native`, `alias`, `host-input`, `unsupported-syntax`, `host-product` or
`excluded`, with rationale, own rule ID, options, fixtures and evidence. A row
cannot be labelled compatible merely because its name resembles an existing rule.
Any proposed removal of an in-scope behaviour is a scope decision, not a way to
make the release gate pass.

#### Public API and ownership contract

All work stays in the existing six products, primarily `SetzerAnalysis` and
`SetzerSyntax`. Keep Swift 6.2, declared Apple deployment floors, Linux, no
Foundation in library targets, no runtime dependencies and no consumer checkout.
The frozen 1.0 API and protected specification IDs are not regenerated to hide
changes. Existing public enums, including `NativeRule`, `DiagnosticCategory` and
`DiagnosticLocation`, do not acquire cases that break exhaustive client switches.

Preserve `NativeAnalyzer`, its three rules, identifiers, configuration identity,
default-off behaviour, message arguments, suppression semantics and existing fix
behaviour. New markdownlint-compatible behaviour must not change a legacy rule
silently; for example, the legacy first-heading and duplicate-heading semantics
need not equal an upstream rule's defaults. Legacy parity covers semantic fields
and configuration identity; the documented parser/provider release identity
continues to track `GMSetzerVersion.current` rather than pretending to remain 1.0.0.

**Naming decision, owner-confirmed 4 December 2026:** the rule collection is
called **GMSetzer Lint**. Every new native rule has one stable, descriptive ID
under `gmsetzer.lint.<name>`, for example `gmsetzer.lint.heading-increment`.
Names use lowercase ASCII words separated by hyphens; IDs are case-sensitive
and contain neither a release number nor a severity or translated wording.
Display names and explanations are separately localisable. A new numbered
`GMS001` identity scheme is not introduced.

Foreign identifiers are qualified references, for example `markdownlint/MD001`,
`remark-lint/heading-increment`, `mdsmith/MDS003` or `rumdl/MD001`. Store their
source revision, option profile and proven equivalence level in the descriptor.
Several references can describe one native rule; that does not create multiple
findings or establish identical behaviour automatically. Different defaults or
semantics need explicit profiles or distinct native rules. A reference becomes
an executable configuration alias only after its declared mapping is validated.
The original foreign identifier is retained for explanations and migration.

Native configuration uses canonical IDs or validated qualified aliases. Bare
foreign names/numbers are accepted only in the matching import/profile context,
where the upstream case and ordering rules apply. Never resolve a bare `MD001`
globally by whichever catalogue was registered first. Unknown or ambiguous
selectors are configuration issues. Changing a translated label does not rename
an ID; fundamentally changing a rule's meaning requires a new ID and a documented
migration. Existing 1.0 IDs remain supported with their existing semantics.

Add a parallel API. The following names and responsibilities are the planning
contract; final additive signatures are reviewed in L11-A before rule batches:

| Planned value/service | Responsibility |
| --- | --- |
| `LintRuleID`, `LintRuleDescriptor`, `LintRuleCatalog`, `LintForeignRuleReference` | Stable descriptive IDs, localisable names, categories/tags, validated qualified aliases, typed options/defaults, required context, explanation key, reference revision/profile/equivalence and fix capability. New IDs use `gmsetzer.lint.<name>`; legacy IDs remain intact. |
| `LintConfiguration`, `LintPreset`, `LintConfigurationCompiler` | Compile explicit layers into validated, immutable settings and a stable canonical identity. Configuration problems are separate from document findings. |
| `LintConfigurationSource`, `LintValue`, `LintConfigurationReader` | Caller-provided bytes and logical origin; JSON/JSONC and the explicitly supported YAML data subset. JSON values include null/bool/number/string/array/object; preserve order where compatibility requires it. No path discovery or code evaluation. |
| `LintContext`, `LintWorkspaceSnapshot` | Immutable caller-supplied logical document keys, exact source/parse snapshots, normalised relative paths and optional resource/foreign-region/build facts. No URL or application session types required. |
| `LintAnalyzer`, `LintReport`, `LintRunControl` | Single-document analysis, current-source findings, configuration identity, completeness/cancellation/resource status and deterministic ordering. Rules share indexed traversals. |
| `LintWorkspaceAnalyzer`, `WorkspaceLintReport` | Cross-document links/anchors, path and schema checks with related locations bound to each target snapshot. Unknown/unavailable inputs never become invented missing-file errors. |
| `LintFixDescriptor`, `LintFixPlanner` | Fix safety/applicability plus non-overlapping byte-edit plans, conflicts and complete snapshot preconditions; never editor or filesystem mutation. |
| `LintMessages` | Optional English/German lookup for every built-in finding and fix, with stable keys/typed arguments and plain fallback; language choice never reruns analysis. |

Use the existing validated `DocumentDiagnostic`, `DiagnosticReport`,
`SuggestedFix` and `SuggestedEdit` where they fit. Add companion types for
cross-document locations, classification and fix metadata rather than widening
existing enums. Pure rule analysis consumes an existing `Document`; it never
reparses or renders. A convenience facade in `GMSetzer` may orchestrate parsing
and later validation passes explicitly, retaining this dependency direction.

Each finding identifies its rule, severity, explanation, exact original byte
location, optional related locations and available fixes. Line/document findings
remain line/document findings; no fabricated character range. Scalar, malformed
UTF-8 subpart, surrogate and CRLF interiors are never rounded. Editor adapters
can derive UTF-16 from the same snapshot. Logical document keys are supplied by
the host and are not persistent file identity guarantees.

Sort reports by normalised logical path, byte location, rule ID and stable
finding discriminator; input dictionary/hash iteration cannot affect output.
Reports carry an explicit completeness status. Default limits: 10,000 findings
per document, 10,000 workspace documents and 256 MiB supplied workspace source;
callers can lower these. Exceeding a limit or cancellation is never a clean pass.
Rule callbacks remain trusted compiled code; limits cannot interrupt arbitrary
callbacks or establish a hard total-memory/time guarantee.

#### Rule families and implementation packets

| Packet | Scope / deliverable | Required completion evidence |
| --- | --- | --- |
| **L11-A — catalogue and additive foundation** | Freeze every reference row and option profile; implement registry, descriptors, typed settings, completeness and deterministic reporting. Preserve all legacy entry points. | Catalogue coverage has no unclassified rows; legacy golden results/API baseline pass; independently authored source-position and ordering tests. |
| **L11-B — configuration and suppressions** | Native configuration plus markdownlint import, presets, per-path overrides, scoped inline exceptions and explainable effective settings. | Precedence/alias/unknown-option tests; Unicode/code/comment cases; configuration errors never underline unrelated document text. |
| **L11-C — whitespace and headings** | All spacing/newline/heading rules in the fixed markdownlint/remark inventories, including suspected malformed headings, heading consistency and duplicate scopes. | All reference option/default cases, positive and negative fixtures; legal code/literal text excluded as specified; legacy semantics unchanged. |
| **L11-D — lists, quotes and inline style** | Bullet/ordered/task lists, nesting/indentation, blockquote continuity, emphasis/strong/strikethrough, hard breaks and horizontal rules. | Tight/loose/nested/empty cases, tabs/projections, task-checkbox cases, emphasis-versus-literal examples and safe edit tests. |
| **L11-E — code, HTML and extension boundaries** | Code fence style/language, fenced/indented code, shell-prompt checks, HTML policy and supported callout/math/extension consistency. Explicit foreign-region handling. | Nested fences, info strings, opaque content and supported extension combinations; no execution or diagnostics inside protected content by accident. |
| **L11-F — links, images, tables and footnotes** | All local link/reference/image rules, descriptive link/alt text, table shape/pipes/alignment, footnote definitions/references and optional normalisation edits. | Escapes/entities, reference-label normalisation, Unicode, duplicate/unused definitions, code/HTML exclusions and original-byte fixes; no guessed targets. |
| **L11-G — metadata and deterministic document checks** | Front-matter structure/style, portable schemas, required sections/mentions/patterns, file/section/paragraph limits, repetition, terminology, readability and token-budget data. | Named schema/metric scope, grammar rejection tests, fixed clock/tokenizer inputs, no linguistic/model claims, every mdsmith/obsidian row classified. |
| **L11-H — project context and generated-region validation** | Cross-file links/fragments, caller-selectable slugs, resource/directory conventions, file kinds, cross-file metadata agreement, duplicate content and TOC/include/catalog/build freshness checks. | Multi-document fixtures; cycles, relative paths/case/duplicates/unknown permissions, incoming/outgoing references and stale input; dependency edges are portable values. |
| **L11-I — advisory fixes and batch planning** | Safe/review-required fixes, conflict detection, multi-file edit proposals, explicit fix-all rounds and explainable skipped fixes. | Exact-source preconditions, overlapping/insertion conflicts, idempotence/cycle detection and parse/semantic checks for the declared safe subset. |
| **L11-J — hardening, portability and reference acceptance** | Complete differential corpus, parser/spec regressions, API/DocC, minimum Swift/macOS/Linux checks and measured all-rule costs. | Protected spec IDs unchanged; old consumers compile; exact reference revisions/results retained; no unsupported row counted as parity. |
| **L11-K — source release and consumer handoff** | Final 1.1.0 identity, release notes, source-only archives and independent exact-version consumer. | Owner merge/release approval, immutable release commit/tag, reproducible source archives and compatible native lint API. Consumer UI remains separate. |

Order is A → B → C → D → E → F → G → H → I → J → K. I's low-level
fix metadata is designed in A and exercised by every earlier rule packet; the
batch orchestrator is finalised in I. Rule families do not wait until J for tests.
Each packet uses a scoped branch/PR and owner merge; do not rewrite or reuse the
unmerged throughput branch. If that work merges separately, rebase/reconcile and
rerun affected parser equivalence checks before combining claims.

#### Work packages (PR-sized)

**Owner decisions, 4 December 2026:** the packets above are split into the
PR-sized work packages below; each uses its own branch from `main` and an owner
merge. The `.recommended` preset is delivered early as a vertical slice (WP10)
across C and F, so that the new API is proven on real rules before the large
families build on it. The remaining packet order is unchanged. Scope is
re-decided after WP01 reports the actual number of distinct native rules;
WP20 and WP22 are the first candidates to move to a later release, which
remains an explicit owner scope decision. These are planned packages, not
completed work.

| WP | Packet | Scope | Done when |
| --- | --- | --- | --- |
| **WP01 — machine-readable ledger** | A | Move the 427 frozen rows into a data file with a Python check; map every row to a planned `gmsetzer.lint.<name>` ID or a boundary class and merge overlaps. | No unclassified row; pinned revisions and counts verified; the number of distinct native rules is reported for the scope decision. |
| **WP02 — API proposal review** | A | Final additive signatures for the planned values/services, including low-level fix metadata. Documentation only. | Owner has reviewed and accepted the signatures. |
| **WP03 — catalogue types** | A | `LintRuleID`, `LintRuleDescriptor`, `LintRuleCatalog`, `LintForeignRuleReference`, `LintValue` and typed options; the three legacy rules described without new enum cases. | API check shows only additive changes; legacy golden results unchanged. |
| **WP04 — analyzer and report** | A | `LintAnalyzer`, `LintReport`, `LintRunControl`: shared single traversal, deterministic ordering, completeness, limits and cancellation. | Ordering/source-position tests; off mode produces no findings. |
| **WP05 — messages and fix metadata** | A | `LintMessages` English/German infrastructure and `LintFixDescriptor` (`safe` / `review-required`). | Every later rule can ship its messages and fixes with it. |
| **WP06 — analysis measurement baseline** | A/J | Committed harness for pure analysis cost with frozen inputs. | Harness committed; the measured run follows owner authorisation. |
| **WP07 — native configuration** | B | `LintConfiguration`, compiler, `.none`/`.recommended`/`.consistent`, canonical identity, JSON/JSONC reader for `.gmsetzerlint.json(c)`. | Precedence/unknown-option tests; configuration issues separate from findings. |
| **WP08 — inline directives** | B | Native directives in eligible HTML comments only; scoped suppressions. | Code/escaped/malformed directive cases. |
| **WP09 — markdownlint import** | B | YAML subset, MD aliases/names/tags and markdownlint directives in their profile. Scheduled after WP11, because an alias becomes executable only after its mapping is validated. | Alias validation against implemented rules; rejected YAML constructs reported. |
| **WP10 — `.recommended` slice** | C/F | MD001, MD009, MD024, MD042, MD045, MD051, MD052, MD053, MD056, MD059 equivalents plus `footnote-undefined` and `frontmatter-duplicate-key`. | Complete fixtures, messages and fixes for the preset; first analysis cost measured. |
| **WP11 — C1 whitespace and lines** | C | Tabs, blank lines, final newline, line-break style and remaining spacing rules. | Packet C evidence for these rows. |
| **WP12 — C2 length rules** | C | MD013, heading/line length with explicitly defined measurement units. | Unit/profile fixtures, including markdownlint counting. |
| **WP13 — C3 headings** | C | Style, top-level heading, spacing, MD018–MD023, punctuation, emphasis used as heading. | Packet C evidence; legacy heading semantics unchanged. |
| **WP14 — D1 lists** | D | Markers, indentation, ordered values, spacing, task checkboxes. | Packet D evidence for list rows. |
| **WP15 — D2 quotes and inline style** | D | Blockquotes, emphasis/strong/strikethrough markers, hard breaks, horizontal rules. | Packet D evidence for the remaining rows. |
| **WP16 — E code, HTML, extensions** | E | Code style/language, shell prompts, HTML policy, extension consistency; foreign syntax classified `unsupported-syntax`. | Packet E evidence. |
| **WP17 — F1 links, references, images** | F | Remaining link/reference/image and literal-URL rules, definition order/case. | Packet F evidence for these rows. |
| **WP18 — F2 tables and footnotes** | F | MD055, MD058, MD060, padding/alignment/hidden cells, footnote rules. | Packet F evidence for the remaining rows. |
| **WP19 — G1 front matter and schemas** | G | Front-matter structure/style and the declarative schema subset. | Packet G evidence for these rows. |
| **WP20 — G2 metrics and structure** | G | Required sections, proper names, limits, repetition, readability, token budget. | Packet G evidence; candidate for a later release. |
| **WP21 — H1 workspace analysis** | H | `LintWorkspaceAnalyzer`: cross-file links/fragments, slugs, file-name rules. | Packet H multi-document evidence. |
| **WP22 — H2 generated regions** | H | TOC/catalog/include and freshness checks from supplied data. | Packet H evidence; candidate for a later release. |
| **WP23 — fix planner** | I | `LintFixPlanner`: multi-file plans, conflicts, at most ten fix-all rounds. | Packet I evidence. |
| **WP24 — reference acceptance** | J | Differential runs against the pinned reference tools under `Tools/`. | Packet J evidence; long runs need owner authorisation. |
| **WP25 — hardening and performance** | J | Platforms, regressions and all-rule cost against the acceptance ceilings. | Packet J evidence. |
| **WP26 — 1.1.0 release** | K | Release identity, notes and archives. | Packet K evidence; tag and release only after separate owner confirmation. |

Order: WP01 → WP02 → WP03–WP06 → WP07–WP08 → WP10 → WP11 → WP09 →
WP12–WP22 → WP23 → WP24–WP25 → WP26. Every rule package adds its fixtures,
messages and ledger rows; it does not wait for J.

#### Configuration and rule semantics

- **Native presets:** `.none` is the API default. `.recommended` selects the
  native equivalents of MD001, MD009, MD024, MD042, MD045, MD051, MD052, MD053,
  MD056 and MD059, plus `gmsetzer.lint.footnote-undefined` and
  `gmsetzer.lint.frontmatter-duplicate-key` when those extensions are selected.
  `.consistent` adds the equivalents of MD003, MD004, MD029, MD046, MD047,
  MD048, MD049 and MD050, inferring supported markers from the first valid
  occurrence at the documented document/list scope and identifying that origin.
  `.markdownlint` selects exactly the 53 frozen upstream rules/default options,
  without silently adding project or extension checks. A records the concrete
  descriptors/alias mappings for these fixed memberships. Conflicting policies
  never all become enabled accidentally.
- **Resolution:** host-provided explicit overrides follow ordered project layers
  from outermost to nearest. Native project data uses `.gmsetzerlint.json` or
  `.gmsetzerlint.jsonc`; importing `.markdownlint.json/.jsonc/.yaml/.yml` is explicit
  input, not a filesystem scan. `extends` references are resolved by the host and
  supplied as a bounded acyclic graph; missing/cyclic origins are configuration issues.
- **Compatibility:** accept the frozen MD aliases/names, documented tags/options,
  severities and comment directives only in their declared profile. Preserve
  meaningful source order for default/tag/explicit assignments; canonical final
  identity is independent of process hashes. Unknown rules/options and unsupported
  executable configs/custom plugins are reported, never silently dropped.
- **Data formats:** JSON is complete for configuration data; JSONC supports line/
  block comments and trailing commas outside strings. YAML supports mappings,
  sequences, quoted/plain scalars and block scalars required by named fixtures;
  anchors, merges, aliases, tags and executable extensions are rejected explicitly
  until individually specified. Duplicate keys, non-finite/out-of-range numbers,
  nesting and byte limits have deterministic errors. This is a declared import
  subset, not a complete YAML/TOML/CUE implementation.
- **Inline policy:** support GMSetzer directives and the frozen markdownlint
  disable/enable/line/next-line/file/capture/restore/configure behaviours in that
  compatibility profile. Parse actual eligible HTML comments, not arbitrary matches
  in code or escaped literals. Scope names use canonical aliases and validated
  original coordinates; malformed/unknown directives are separate diagnostics.
- **Style measurement:** define each rule's units, hard-break exclusions, nested
  projections and source-versus-decoded text. markdownlint profile reproduces its
  pinned counting/normalisation; native Unicode modes are separately named.
  Display width in a consumer's font is not a library byte/character count.
- **Context:** required metadata/resource/project facts are advertised by each
  descriptor. Incomplete facts produce an explicit incomplete/unknown outcome,
  not false findings. External URL verification consumes host-supplied receipts;
  request scheduling, authentication, rate limiting and network effects remain host-owned.
- **Schemas:** native declarative schemas cover required/allowed keys, primitive
  field types, enum/range/count constraints, nested mappings/sequences, literal/glob
  patterns and field-agreement constraints. Unknown schema constructs are rejected.
  Typed front-matter/kind data and constraints are reusable without application names.
- **Metrics:** word/character/section counts name their Unicode/tokenisation policy.
  Readability states its formula and applicable language; token counts require a
  named supplied tokenizer or are explicitly estimates. No current locale, clock,
  model, network or filesystem is consulted. Time-dependent metadata uses a supplied
  clock value; generated/build freshness uses supplied expected content/receipts.
- **Generated regions:** built-in TOC/catalog expectations can be derived from
  supplied documents/paths; include/build expectations may be supplied. Validate
  declared boundaries and cycles. Never execute a recipe, include a real file or
  overwrite content. Renames/moves return dependency information and advisory
  multi-file edits, not filesystem operations.

#### Fix and editor handoff contract

Mark fixes as `safe` or `review-required` with a reason; absence of a fix is
normal. A safe fix must preserve the declared Markdown/extension semantics and
unaffected original bytes. Reflow, front-matter key reordering, case changes,
link rewrites and supplied-clock edits require explicit policy/consent. Never
silently sort lists, change hard breaks, discard comments or deduplicate metadata.

A plan checks complete input-snapshot identity in addition to edited substrings.
All target documents are checked before a host commits any multi-file change.
Collisions are surfaced rather than resolved by whichever rule ran last. Fix-all
is opt-in; use at most ten explicit rounds, reanalysis on each new snapshot and
repeated-state detection. Stop with remaining findings/conflicts/incomplete status;
do not call that a fully fixed document. Parsing for semantic validation belongs
to the facade/host, not a new parser dependency in `SetzerAnalysis`.

The consuming editor owns blue wavy underlines, severity presentation, hover/
context menus, problem lists, accessibility rotors, localization preferences,
latest-result scheduling and undo/IME-safe application. GMSetzer supplies every
required range, stable message key/arguments, explanation, related target and fix.
No color, SwiftUI/AppKit/UIKit type or application revision enters the library.
The library can be accepted by independent consumers before editor UI acceptance.

#### Acceptance gates and retained evidence

| Gate | Mandatory result before 1.1 release |
| --- | --- |
| L11-G01 coverage | Every frozen reference entry and option is classified and traceable to an own rule or an explicit boundary; every claimed equivalent has an executed comparison. No unclassified/untested in-scope row is accepted as complete. |
| L11-G02 correctness | Independently authored positive/negative/corner fixtures for every rule; LF/CRLF/CR, BOM, tabs, Unicode/combining/emoji/RTL/CJK, invalid bytes, empty input, projected containers and all supported extensions. No global regex substitute for Markdown context. |
| L11-G03 compatibility | Frozen 1.0 signatures, enum cases, defaults, old native findings/messages/fixes and all 652 CommonMark/672 GFM protected example IDs preserved. Do not edit the baseline to make regressions disappear. |
| L11-G04 deterministic/config | Stable effective configuration, output order and suppression scope; complete error reporting for unknown/unsupported/duplicate/cyclic data; off mode remains off. |
| L11-G05 edits | Source/semantic preservation for the safe subset; stale/overlap/CRLF/scalar/invalid-byte cases; independent multi-file snapshot validation; deterministic skipped edits and convergence limits. |
| L11-G06 bounds/performance | Measure pure analysis separately from parse/index, fixes and workspace loading. Reuse shared passes; no per-finding reparse or quadratic all-line rescans. Respect existing parser budgets, including off mode. |
| L11-G07 platforms | Current/minimum Swift 6.2, Debug/Release and existing macOS/Linux lanes; declared Apple target builds and independent clients. Minimum-OS runtime/UI evidence remains scoped separately. |
| L11-G08 docs/release | Every descriptor has options/defaults, examples, exclusions, fix-safety and English/German messages; warnings-as-errors DocC and API check pass. Release identity/notes/archives match the exact accepted source; owner separately authorises tag/release. |

Retain fixtures, catalogue/reference identities and machine-readable outcomes in
existing Tests/Tools and `Docs/Validation` locations, with hashes and exact
commands. Do not import another project's implementation, translated source,
AI-paraphrased algorithm or foreign test bodies. Their published specifications,
rule documentation and program behaviour are references; develop our own code
and fixtures. Test-only reference tools are pinned under Tools and never become
library runtime dependencies.

Prepare these campaigns per packet; commands below describe the intended checks,
not new executed evidence:

```sh
swift test --filter LintCatalogTests
swift test --filter LintConfigurationTests
swift test --filter LintRuleTests
swift test --filter WorkspaceLintTests
swift test --filter LintFixPlannerTests
swift test
swift test -c release
python3 -I -m unittest discover -s Scripts
python3 -I Scripts/build_documentation.py
python3 -I Scripts/check_public_api.py --graph-dir .build/documentation/symbolgraph
```

The named Lint test suites are planned and must be introduced by their packets;
a zero-match filter is not evidence. Obtain existing required authorisation for
long test/benchmark campaigns before execution. Use existing Linux hosts/CI;
creating VMs/containers is not part of this plan. No benchmark or test ran while
writing this plan.

For the recommended single-document preset, initial Release acceptance ceilings
on the existing declared Mac benchmark host are **5 / 50 / 250 ms additional
analysis** at nominal 100 KB / 1 MB / 5 MB, excluding parse and loading. Freeze
inputs/runtime identity and establish the first measured baseline in A/J; these
are proposed acceptance limits, not existing results or portable promises.
Measure full compatibility/all-rule workloads separately within the existing
all-services **10 / 200 / 1000 ms** goal. A conflict with an established parser/
service budget requires review; never silently enlarge a gate. Workspace
measurements use fixed 1,000/10,000-document fixtures, include dependency-graph
construction and report peak resident memory; repeated changes may reuse
host-supplied immutable indexes, with full-invalidation equivalence checks.


#### Frozen reference ledger (planning baseline)

Captured on 4 December 2026 from first-party documentation/package metadata.
These rows assign work and define comparison inputs; they do not report passes.
Reference IDs are not GMSetzer implementation code. Every option/default, native
ID, positive/negative fixture and reference result is filled into the executable
coverage ledger by L11-A/B and updated with its owning packet. Compatibility is
only claimed after those checks. All seven input lists are exhaustive at their
pinned revisions; overlaps do not inflate the native rule count.

| Reference | Frozen source | Entries | Authoritative catalogue |
| --- | --- | ---: | --- |
| markdownlint | `92992da11c2da77f8c4261378563098f3dc77f80` | 53 | [documentation](https://github.com/DavidAnson/markdownlint/blob/92992da11c2da77f8c4261378563098f3dc77f80/doc/Rules.md) |
| remark-lint (maintained packages) | `ce81d46b649884aae040562c670c588dd32d706d` | 80 | [documentation](https://github.com/remarkjs/remark-lint/blob/ce81d46b649884aae040562c670c588dd32d706d/readme.md) |
| mdsmith | `28af6a912eaa37361e3a6419363d43400498b9d7` | 74 | [documentation](https://github.com/jeduden/mdsmith/tree/28af6a912eaa37361e3a6419363d43400498b9d7/internal/rules) |
| rumdl | `7b3d918b5a746ed1ac12003bcc39a2eb09601de9` | 91 | [documentation](https://github.com/rvben/rumdl/blob/7b3d918b5a746ed1ac12003bcc39a2eb09601de9/rules.json) |
| obsidian-linter (documented rules) | `4a73414626c3c8bd66329d4f507b724e9a436855` | 68 | [documentation](https://github.com/platers/obsidian-linter/tree/4a73414626c3c8bd66329d4f507b724e9a436855/docs/docs/settings) |
| mado (documented matrix entries) | `fa8fca7837f235efe5ed1472b237c8f56d72c2b0` | 38 | [documentation](https://github.com/akiomik/mado/blob/fa8fca7837f235efe5ed1472b237c8f56d72c2b0/README.md) |
| gomarklint | `250fbe1aace625f5c53f27eff3aabd1b2d0e04a0` | 23 | [documentation](https://github.com/shinagawa-web/gomarklint/blob/250fbe1aace625f5c53f27eff3aabd1b2d0e04a0/docs/content/docs/rules.md) |

The [discovery comparison](https://mdsmith.dev/background/markdown-linters/)
also names formatters, prose frameworks and application products. Prettier,
Panache, textlint's arbitrary npm plugins, Hugo, mdbase and Obsidian application
behaviour are not blanket compatibility targets. Their overlapping Markdown
checks fit the families above; complete execution engines/new grammars need
separate scope. Vale is explicitly excluded by the owner.

`native` means independently implemented analysis of supported syntax/data;
`host-input` means the same API can check supplied facts but performs no effects.
The foreign-syntax and execution boundaries remain visible and are never counted
as complete native parity. Legacy MD002/MD006 requests from mado need separately
named compatibility rules/fixtures; do not silently alias them to newer defaults.

<details>
<summary>markdownlint: 53 frozen entries and packet ownership</summary>

| Reference entry | Packet | Required scope / acceptance contract |
| --- | --- | --- |
| `MD001` | L11-C | pinned options/defaults and reference output |
| `MD003` | L11-C | pinned options/defaults and reference output |
| `MD004` | L11-D | pinned options/defaults and reference output |
| `MD005` | L11-D | pinned options/defaults and reference output |
| `MD007` | L11-D | pinned options/defaults and reference output |
| `MD009` | L11-C | pinned options/defaults and reference output |
| `MD010` | L11-C | pinned options/defaults and reference output |
| `MD011` | L11-F | pinned options/defaults and reference output |
| `MD012` | L11-C | pinned options/defaults and reference output |
| `MD013` | L11-C | pinned options/defaults and reference output |
| `MD014` | L11-E | pinned options/defaults and reference output |
| `MD018` | L11-C | pinned options/defaults and reference output |
| `MD019` | L11-C | pinned options/defaults and reference output |
| `MD020` | L11-C | pinned options/defaults and reference output |
| `MD021` | L11-C | pinned options/defaults and reference output |
| `MD022` | L11-C | pinned options/defaults and reference output |
| `MD023` | L11-C | pinned options/defaults and reference output |
| `MD024` | L11-C | pinned options/defaults and reference output |
| `MD025` | L11-C | pinned options/defaults and reference output |
| `MD026` | L11-C | pinned options/defaults and reference output |
| `MD027` | L11-D | pinned options/defaults and reference output |
| `MD028` | L11-D | pinned options/defaults and reference output |
| `MD029` | L11-D | pinned options/defaults and reference output |
| `MD030` | L11-D | pinned options/defaults and reference output |
| `MD031` | L11-E | pinned options/defaults and reference output |
| `MD032` | L11-D | pinned options/defaults and reference output |
| `MD033` | L11-E | pinned options/defaults and reference output |
| `MD034` | L11-F | pinned options/defaults and reference output |
| `MD035` | L11-D | pinned options/defaults and reference output |
| `MD036` | L11-C | pinned options/defaults and reference output |
| `MD037` | L11-D | pinned options/defaults and reference output |
| `MD038` | L11-E | pinned options/defaults and reference output |
| `MD039` | L11-F | pinned options/defaults and reference output |
| `MD040` | L11-E | pinned options/defaults and reference output |
| `MD041` | L11-C | pinned options/defaults and reference output |
| `MD042` | L11-F | pinned options/defaults and reference output |
| `MD043` | L11-G | pinned options/defaults and reference output |
| `MD044` | L11-G | pinned options/defaults and reference output |
| `MD045` | L11-F | pinned options/defaults and reference output |
| `MD046` | L11-E | pinned options/defaults and reference output |
| `MD047` | L11-C | pinned options/defaults and reference output |
| `MD048` | L11-E | pinned options/defaults and reference output |
| `MD049` | L11-D | pinned options/defaults and reference output |
| `MD050` | L11-D | pinned options/defaults and reference output |
| `MD051` | L11-F | pinned options/defaults and reference output |
| `MD052` | L11-F | pinned options/defaults and reference output |
| `MD053` | L11-F | pinned options/defaults and reference output |
| `MD054` | L11-F | pinned options/defaults and reference output |
| `MD055` | L11-F | pinned options/defaults and reference output |
| `MD056` | L11-F | pinned options/defaults and reference output |
| `MD058` | L11-F | pinned options/defaults and reference output |
| `MD059` | L11-F | pinned options/defaults and reference output |
| `MD060` | L11-F | pinned options/defaults and reference output |

</details>

<details>
<summary>remark-lint (maintained packages): 80 frozen entries and packet ownership</summary>

| Reference entry | Packet | Required scope / acceptance contract |
| --- | --- | --- |
| `remark-lint-blockquote-indentation` | L11-D | native supported-grammar contract |
| `remark-lint-checkbox-character-style` | L11-C | native supported-grammar contract |
| `remark-lint-checkbox-content-indent` | L11-C | native supported-grammar contract |
| `remark-lint-code-block-style` | L11-E | native supported-grammar contract |
| `remark-lint-correct-media-syntax` | L11-F | native document facts; H for external targets |
| `remark-lint-definition-case` | L11-F | native document facts; H for external targets |
| `remark-lint-definition-sort` | L11-F | native document facts; H for external targets |
| `remark-lint-definition-spacing` | L11-F | native document facts; H for external targets |
| `remark-lint-directive-attribute-sort` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-directive-collapsed-attribute` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-directive-quote-style` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-directive-shortcut-attribute` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-directive-unique-attribute-name` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-emphasis-marker` | L11-D | native supported-grammar contract |
| `remark-lint-fenced-code-flag` | L11-E | native supported-grammar contract |
| `remark-lint-fenced-code-marker` | L11-E | native supported-grammar contract |
| `remark-lint-file-extension` | L11-H | host-input: project/expected-content snapshots |
| `remark-lint-final-definition` | L11-F | native document facts; H for external targets |
| `remark-lint-final-newline` | L11-C | native supported-grammar contract |
| `remark-lint-first-heading-level` | L11-C | native supported-grammar contract |
| `remark-lint-hard-break-spaces` | L11-D | native supported-grammar contract |
| `remark-lint-heading-increment` | L11-C | native supported-grammar contract |
| `remark-lint-heading-style` | L11-C | native supported-grammar contract |
| `remark-lint-linebreak-style` | L11-C | native supported-grammar contract |
| `remark-lint-link-title-style` | L11-F | native document facts; H for external targets |
| `remark-lint-list-item-bullet-indent` | L11-D | native supported-grammar contract |
| `remark-lint-list-item-content-indent` | L11-D | native supported-grammar contract |
| `remark-lint-list-item-indent` | L11-D | native supported-grammar contract |
| `remark-lint-list-item-spacing` | L11-D | native supported-grammar contract |
| `remark-lint-maximum-heading-length` | L11-C | native supported-grammar contract |
| `remark-lint-maximum-line-length` | L11-C | native supported-grammar contract |
| `remark-lint-mdx-jsx-attribute-sort` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-mdx-jsx-no-void-children` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-mdx-jsx-quote-style` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-mdx-jsx-self-close` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-mdx-jsx-shorthand-attribute` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-mdx-jsx-unique-attribute-name` | L11-E | unsupported-syntax; validated foreign facts only |
| `remark-lint-media-style` | L11-F | native document facts; H for external targets |
| `remark-lint-no-blockquote-without-marker` | L11-D | native supported-grammar contract |
| `remark-lint-no-consecutive-blank-lines` | L11-C | native supported-grammar contract |
| `remark-lint-no-duplicate-defined-urls` | L11-F | native document facts; H for external targets |
| `remark-lint-no-duplicate-definitions` | L11-F | native document facts; H for external targets |
| `remark-lint-no-duplicate-headings` | L11-C | native supported-grammar contract |
| `remark-lint-no-duplicate-headings-in-section` | L11-G | native data/metric contract; declared subset |
| `remark-lint-no-emphasis-as-heading` | L11-D | native supported-grammar contract |
| `remark-lint-no-empty-url` | L11-F | native document facts; H for external targets |
| `remark-lint-no-file-name-articles` | L11-H | host-input: project/expected-content snapshots |
| `remark-lint-no-file-name-consecutive-dashes` | L11-H | host-input: project/expected-content snapshots |
| `remark-lint-no-file-name-irregular-characters` | L11-H | host-input: project/expected-content snapshots |
| `remark-lint-no-file-name-mixed-case` | L11-H | host-input: project/expected-content snapshots |
| `remark-lint-no-file-name-outer-dashes` | L11-H | host-input: project/expected-content snapshots |
| `remark-lint-no-heading-content-indent` | L11-C | native supported-grammar contract |
| `remark-lint-no-heading-indent` | L11-C | native supported-grammar contract |
| `remark-lint-no-heading-like-paragraph` | L11-G | native data/metric contract; declared subset |
| `remark-lint-no-heading-punctuation` | L11-C | native supported-grammar contract |
| `remark-lint-no-hidden-table-cell` | L11-F | native document facts; H for external targets |
| `remark-lint-no-html` | L11-E | native supported-grammar contract |
| `remark-lint-no-literal-urls` | L11-F | native document facts; H for external targets |
| `remark-lint-no-missing-blank-lines` | L11-C | native supported-grammar contract |
| `remark-lint-no-multiple-toplevel-headings` | L11-C | native supported-grammar contract |
| `remark-lint-no-paragraph-content-indent` | L11-G | native data/metric contract; declared subset |
| `remark-lint-no-reference-like-url` | L11-F | native document facts; H for external targets |
| `remark-lint-no-shell-dollars` | L11-E | native supported-grammar contract |
| `remark-lint-no-shortcut-reference-image` | L11-F | native document facts; H for external targets |
| `remark-lint-no-shortcut-reference-link` | L11-F | native document facts; H for external targets |
| `remark-lint-no-table-indentation` | L11-F | native document facts; H for external targets |
| `remark-lint-no-tabs` | L11-C | native supported-grammar contract |
| `remark-lint-no-undefined-references` | L11-F | native document facts; H for external targets |
| `remark-lint-no-unneeded-full-reference-image` | L11-F | native document facts; H for external targets |
| `remark-lint-no-unneeded-full-reference-link` | L11-F | native document facts; H for external targets |
| `remark-lint-no-unused-definitions` | L11-F | native document facts; H for external targets |
| `remark-lint-ordered-list-marker-style` | L11-D | native supported-grammar contract |
| `remark-lint-ordered-list-marker-value` | L11-D | native supported-grammar contract |
| `remark-lint-rule-style` | L11-D | native supported-grammar contract |
| `remark-lint-strikethrough-marker` | L11-D | native supported-grammar contract |
| `remark-lint-strong-marker` | L11-D | native supported-grammar contract |
| `remark-lint-table-cell-padding` | L11-F | native document facts; H for external targets |
| `remark-lint-table-pipe-alignment` | L11-F | native document facts; H for external targets |
| `remark-lint-table-pipes` | L11-F | native document facts; H for external targets |
| `remark-lint-unordered-list-marker-style` | L11-D | native supported-grammar contract |

</details>

<details>
<summary>mdsmith: 74 frozen entries and packet ownership</summary>

| Reference entry | Packet | Required scope / acceptance contract |
| --- | --- | --- |
| `MDS001-line-length` | L11-C | native supported-grammar contract |
| `MDS002-heading-style` | L11-C | native supported-grammar contract |
| `MDS003-heading-increment` | L11-C | native supported-grammar contract |
| `MDS004-first-line-heading` | L11-C | native supported-grammar contract |
| `MDS005-no-duplicate-headings` | L11-C | native supported-grammar contract |
| `MDS006-no-trailing-spaces` | L11-C | native supported-grammar contract |
| `MDS007-no-hard-tabs` | L11-C | native supported-grammar contract |
| `MDS008-no-multiple-blanks` | L11-C | native supported-grammar contract |
| `MDS009-single-trailing-newline` | L11-C | native supported-grammar contract |
| `MDS010-fenced-code-style` | L11-E | native supported-grammar contract |
| `MDS011-fenced-code-language` | L11-E | native supported-grammar contract |
| `MDS012-no-bare-urls` | L11-F | native document facts; H for external targets |
| `MDS013-blank-line-around-headings` | L11-C | native supported-grammar contract |
| `MDS014-blank-line-around-lists` | L11-D | native supported-grammar contract |
| `MDS015-blank-line-around-fenced-code` | L11-E | native supported-grammar contract |
| `MDS016-list-indent` | L11-D | native supported-grammar contract |
| `MDS017-no-trailing-punctuation-in-heading` | L11-C | native supported-grammar contract |
| `MDS018-no-emphasis-as-heading` | L11-D | native supported-grammar contract |
| `MDS019-catalog` | L11-H | host-input: project/expected-content snapshots |
| `MDS020-required-structure` | L11-G | native data/metric contract; declared subset |
| `MDS021-include` | L11-H | host-input: project/expected-content snapshots |
| `MDS022-max-file-length` | L11-G | native data/metric contract; declared subset |
| `MDS023-paragraph-readability` | L11-G | native data/metric contract; declared subset |
| `MDS024-paragraph-structure` | L11-G | native data/metric contract; declared subset |
| `MDS025-table-format` | L11-F | native document facts; H for external targets |
| `MDS026-table-readability` | L11-G | native data/metric contract; declared subset |
| `MDS027-cross-file-reference-integrity` | L11-H | host-input: project/expected-content snapshots |
| `MDS028-token-budget` | L11-G | native data/metric contract; declared subset |
| `MDS029-conciseness-scoring` | L11-G | native data/metric contract; declared subset |
| `MDS030-empty-section-body` | L11-G | native data/metric contract; declared subset |
| `MDS031-unclosed-code-block` | L11-E | native supported-grammar contract |
| `MDS032-no-empty-alt-text` | L11-F | native document facts; H for external targets |
| `MDS033-directory-structure` | L11-H | host-input: project/expected-content snapshots |
| `MDS034-markdown-flavor` | L11-C | native supported-grammar contract |
| `MDS035-toc-directive` | L11-H | host-input: project/expected-content snapshots |
| `MDS036-max-section-length` | L11-G | native data/metric contract; declared subset |
| `MDS037-duplicated-content` | L11-H | host-input: project/expected-content snapshots |
| `MDS038-toc` | L11-H | host-input: project/expected-content snapshots |
| `MDS039-build` | L11-H | host-input: project/expected-content snapshots |
| `MDS040-recipe-safety` | L11-H | host-input: project/expected-content snapshots |
| `MDS041-no-inline-html` | L11-E | native supported-grammar contract |
| `MDS042-emphasis-style` | L11-D | native supported-grammar contract |
| `MDS043-no-reference-style` | L11-F | native document facts; H for external targets |
| `MDS044-horizontal-rule-style` | L11-D | native supported-grammar contract |
| `MDS045-list-marker-style` | L11-D | native supported-grammar contract |
| `MDS046-ordered-list-numbering` | L11-D | native supported-grammar contract |
| `MDS047-ambiguous-emphasis` | L11-D | native supported-grammar contract |
| `MDS048-git-hook-sync` | L11-H | host-product; validate supplied hook status only |
| `MDS049-no-space-in-link-text` | L11-F | native document facts; H for external targets |
| `MDS050-proper-names` | L11-G | native data/metric contract; declared subset |
| `MDS051-single-h1` | L11-C | native supported-grammar contract |
| `MDS052-no-space-in-code-spans` | L11-E | native supported-grammar contract |
| `MDS053-no-unused-link-definitions` | L11-F | native document facts; H for external targets |
| `MDS054-no-undefined-reference-labels` | L11-F | native document facts; H for external targets |
| `MDS055-forbidden-paragraph-starts` | L11-G | native data/metric contract; declared subset |
| `MDS056-forbidden-text` | L11-G | native data/metric contract; declared subset |
| `MDS057-required-text-patterns` | L11-G | native data/metric contract; declared subset |
| `MDS058-required-mentions` | L11-G | native data/metric contract; declared subset |
| `MDS059-blockquote-whitespace` | L11-D | native supported-grammar contract |
| `MDS060-occurrence` | L11-G | native data/metric contract; declared subset |
| `MDS061-list-marker-space` | L11-D | native supported-grammar contract |
| `MDS062-link-validity` | L11-F | native document facts; H for external targets |
| `MDS063-descriptive-link-text` | L11-F | native document facts; H for external targets |
| `MDS064-atx-heading-whitespace` | L11-C | native supported-grammar contract |
| `MDS065-code-block-style` | L11-E | native supported-grammar contract |
| `MDS066-commands-show-output` | L11-C | native supported-grammar contract |
| `MDS067-callout-type` | L11-E | native supported-grammar contract |
| `MDS068-link-style` | L11-F | native document facts; H for external targets |
| `MDS069-unique-frontmatter` | L11-G | native data/metric contract; declared subset |
| `MDS070-same-file-anchor` | L11-F | native document facts; H for external targets |
| `MDS071-required-frontmatter` | L11-G | native data/metric contract; declared subset |
| `MDS072-external-link-check` | L11-H | host-input: HTTP receipts, no network |
| `MDS073-slide-structure` | L11-C | native supported-grammar contract |
| `MDS075-over-repetition` | L11-G | native data/metric contract; declared subset |

</details>

<details>
<summary>rumdl: 91 frozen entries and packet ownership</summary>

| Reference entry | Packet | Required scope / acceptance contract |
| --- | --- | --- |
| `MD001 heading-increment` | L11-C | native supported-grammar contract |
| `MD003 heading-style` | L11-C | native supported-grammar contract |
| `MD004 ul-style` | L11-D | native supported-grammar contract |
| `MD005 list-indent` | L11-D | native supported-grammar contract |
| `MD007 ul-indent` | L11-D | native supported-grammar contract |
| `MD009 no-trailing-spaces` | L11-C | native supported-grammar contract |
| `MD010 no-hard-tabs` | L11-C | native supported-grammar contract |
| `MD011 no-reversed-links` | L11-F | native document facts; H for external targets |
| `MD012 no-multiple-blanks` | L11-C | native supported-grammar contract |
| `MD013 line-length` | L11-C | native supported-grammar contract |
| `MD014 commands-show-output` | L11-E | native supported-grammar contract |
| `MD018 no-missing-space-atx` | L11-C | native supported-grammar contract |
| `MD019 no-multiple-space-atx` | L11-C | native supported-grammar contract |
| `MD020 no-missing-space-closed-atx` | L11-C | native supported-grammar contract |
| `MD021 no-multiple-space-closed-atx` | L11-C | native supported-grammar contract |
| `MD022 blanks-around-headings` | L11-C | native supported-grammar contract |
| `MD023 heading-start-left` | L11-C | native supported-grammar contract |
| `MD024 no-duplicate-heading` | L11-C | native supported-grammar contract |
| `MD025 single-title` | L11-C | native supported-grammar contract |
| `MD026 no-trailing-punctuation` | L11-C | native supported-grammar contract |
| `MD027 no-multiple-space-blockquote` | L11-D | native supported-grammar contract |
| `MD028 no-blanks-blockquote` | L11-D | native supported-grammar contract |
| `MD029 ol-prefix` | L11-D | native supported-grammar contract |
| `MD030 list-marker-space` | L11-D | native supported-grammar contract |
| `MD031 blanks-around-fences` | L11-E | native supported-grammar contract |
| `MD032 blanks-around-lists` | L11-D | native supported-grammar contract |
| `MD033 no-inline-html` | L11-E | native supported-grammar contract |
| `MD034 no-bare-urls` | L11-F | native document facts; H for external targets |
| `MD035 hr-style` | L11-D | native supported-grammar contract |
| `MD036 no-emphasis-as-heading` | L11-C | native supported-grammar contract |
| `MD037 no-space-in-emphasis` | L11-D | native supported-grammar contract |
| `MD038 no-space-in-code` | L11-E | native supported-grammar contract |
| `MD039 no-space-in-links` | L11-F | native document facts; H for external targets |
| `MD040 fenced-code-language` | L11-E | native supported-grammar contract |
| `MD041 first-line-heading` | L11-C | native supported-grammar contract |
| `MD042 no-empty-links` | L11-F | native document facts; H for external targets |
| `MD043 required-headings` | L11-G | native data/metric contract; declared subset |
| `MD044 proper-names` | L11-G | native data/metric contract; declared subset |
| `MD045 no-alt-text` | L11-F | native document facts; H for external targets |
| `MD046 code-block-style` | L11-E | native supported-grammar contract |
| `MD047 single-trailing-newline` | L11-C | native supported-grammar contract |
| `MD048 code-fence-style` | L11-E | native supported-grammar contract |
| `MD049 emphasis-style` | L11-D | native supported-grammar contract |
| `MD050 strong-style` | L11-D | native supported-grammar contract |
| `MD051 link-fragments` | L11-F | native document facts; H for external targets |
| `MD052 reference-links-images` | L11-F | native document facts; H for external targets |
| `MD053 link-image-reference-definitions` | L11-F | native document facts; H for external targets |
| `MD054 link-image-style` | L11-F | native document facts; H for external targets |
| `MD055 table-pipe-style` | L11-F | native document facts; H for external targets |
| `MD056 table-column-count` | L11-F | native document facts; H for external targets |
| `MD057 existing-relative-links` | L11-F | native document facts; H for external targets |
| `MD058 blanks-around-tables` | L11-F | native document facts; H for external targets |
| `MD059 descriptive-link-text` | L11-F | native document facts; H for external targets |
| `MD060 table-format` | L11-F | native document facts; H for external targets |
| `MD061 forbidden-terms` | L11-G | native data/metric contract; declared subset |
| `MD062 link-destination-whitespace` | L11-F | native document facts; H for external targets |
| `MD063 heading-capitalization` | L11-C | native supported-grammar contract |
| `MD064 no-multiple-consecutive-spaces` | L11-C | native supported-grammar contract |
| `MD065 blanks-around-horizontal-rules` | L11-D | native supported-grammar contract |
| `MD066 footnote-validation` | L11-F | native document facts; H for external targets |
| `MD067 footnote-definition-order` | L11-F | native document facts; H for external targets |
| `MD068 empty-footnote-definition` | L11-F | native document facts; H for external targets |
| `MD069 no-duplicate-list-markers` | L11-D | native supported-grammar contract |
| `MD070 nested-code-fence` | L11-E | native supported-grammar contract |
| `MD071 blank-line-after-frontmatter` | L11-G | native data/metric contract; declared subset |
| `MD072 frontmatter-key-sort` | L11-G | native data/metric contract; declared subset |
| `MD073 toc-validation` | L11-C | native supported-grammar contract |
| `MD074 mkdocs-nav` | L11-C | native supported-grammar contract |
| `MD075 orphaned-table-rows` | L11-F | native document facts; H for external targets |
| `MD076 list-item-spacing` | L11-D | native supported-grammar contract |
| `MD077 list-continuation-indent` | L11-D | native supported-grammar contract |
| `MD078 missing-chunk-labels` | L11-C | native supported-grammar contract |
| `MD079 chunk-label-spaces` | L11-C | native supported-grammar contract |
| `MD080 heading-anchor-collision` | L11-F | native document facts; H for external targets |
| `MD081 no-excessive-emphasis` | L11-D | native supported-grammar contract |
| `MD082 no-empty-sections` | L11-G | native data/metric contract; declared subset |
| `MD083 mojibake` | L11-C | native supported-grammar contract |
| `MD084 invisible-characters` | L11-C | native supported-grammar contract |
| `MD085 paragraph-continuation-indent` | L11-G | native data/metric contract; declared subset |
| `MD086 no-unclosed-comments` | L11-C | native supported-grammar contract |
| `MD087 unused-disable-comment` | L11-C | native supported-grammar contract |
| `MD088 quotes-dashes` | L11-D | native supported-grammar contract |
| `MD089 cjk-spacing` | L11-C | native supported-grammar contract |
| `MD090 no-hr-before-heading` | L11-C | native supported-grammar contract |
| `MD091 no-markdown-in-html` | L11-E | native supported-grammar contract |
| `MD092 merge-conflict` | L11-C | native supported-grammar contract |
| `MD093 no-formatting-in-headings` | L11-C | native supported-grammar contract |
| `MD094 invalid-encoding` | L11-C | native supported-grammar contract |
| `MD095 link-confusables` | L11-F | native document facts; H for external targets |
| `MD096 table-sort` | L11-F | native document facts; H for external targets |
| `MD097 no-formatting-in-table-headers` | L11-F | native document facts; H for external targets |

</details>

<details>
<summary>obsidian-linter (documented rules): 68 frozen entries and packet ownership</summary>

| Reference entry | Packet | Required scope / acceptance contract |
| --- | --- | --- |
| `content: Auto-correct common misspellings` | L11-G | host-input: clock or literal lexicon |
| `content: Blockquote style` | L11-D | native supported-grammar contract |
| `content: Convert bullet list markers` | L11-D | native supported-grammar contract |
| `content: Default language for code fences` | L11-E | native supported-grammar contract |
| `content: Emphasis style` | L11-D | native supported-grammar contract |
| `content: No bare URLs` | L11-F | native document facts; H for external targets |
| `content: Ordered list style` | L11-D | native supported-grammar contract |
| `content: Proper ellipsis` | L11-C | native supported-grammar contract |
| `content: Quote style` | L11-D | native supported-grammar contract |
| `content: Remove consecutive list markers` | L11-D | native supported-grammar contract |
| `content: Remove empty list markers` | L11-D | native supported-grammar contract |
| `content: Remove hyphenated line breaks` | L11-C | native supported-grammar contract |
| `content: Remove multiple spaces` | L11-C | native supported-grammar contract |
| `content: Strong style` | L11-D | native supported-grammar contract |
| `content: Line break between lines with content` | L11-C | native supported-grammar contract |
| `content: Unordered list style` | L11-D | native supported-grammar contract |
| `footnote: Footnote after punctuation` | L11-F | native document facts; H for external targets |
| `footnote: Move footnotes to the bottom` | L11-F | native document facts; H for external targets |
| `footnote: Re-index footnotes` | L11-F | native document facts; H for external targets |
| `heading: Capitalize headings` | L11-C | native supported-grammar contract |
| `heading: File name heading` | L11-C | native supported-grammar contract |
| `heading: Header increment` | L11-C | native supported-grammar contract |
| `heading: Headings start line` | L11-C | native supported-grammar contract |
| `heading: Remove trailing punctuation in heading` | L11-C | native supported-grammar contract |
| `paste: Limitations` | L11-I | host-input: fragment and surrounding context |
| `paste: Add blockquote indentation on paste` | L11-D | native supported-grammar contract |
| `paste: Prevent double checklist marker on Paste` | L11-D | native supported-grammar contract |
| `paste: Prevent double list item marker on paste` | L11-D | native supported-grammar contract |
| `paste: Proper ellipsis on paste` | L11-I | host-input: fragment and surrounding context |
| `paste: Remove hyphens on paste` | L11-I | host-input: fragment and surrounding context |
| `paste: Remove leading or trailing whitespace on paste` | L11-I | host-input: fragment and surrounding context |
| `paste: Remove leftover footnotes from quote on paste` | L11-F | native document facts; H for external targets |
| `paste: Remove multiple blank lines on paste` | L11-I | host-input: fragment and surrounding context |
| `spacing: Align Table Columns` | L11-F | native document facts; H for external targets |
| `spacing: Compact YAML` | L11-G | native data/metric contract; declared subset |
| `spacing: Consecutive blank lines` | L11-C | native supported-grammar contract |
| `spacing: Convert spaces to tabs` | L11-C | native supported-grammar contract |
| `spacing: Empty line around blockquotes` | L11-D | native supported-grammar contract |
| `spacing: Empty line around code fences` | L11-E | native supported-grammar contract |
| `spacing: Empty line around horizontal rules` | L11-D | native supported-grammar contract |
| `spacing: Empty line around math blocks` | L11-E | native supported-grammar contract |
| `spacing: Empty line around tables` | L11-F | native document facts; H for external targets |
| `spacing: Heading blank lines` | L11-C | native supported-grammar contract |
| `spacing: Line break at document end` | L11-C | native supported-grammar contract |
| `spacing: Move math block indicators to their own line` | L11-E | native supported-grammar contract |
| `spacing: Paragraph blank lines` | L11-G | native data/metric contract; declared subset |
| `spacing: Remove empty lines between list markers` | L11-D | native supported-grammar contract |
| `spacing: Remove link spacing` | L11-F | native document facts; H for external targets |
| `spacing: Remove space around characters` | L11-C | native supported-grammar contract |
| `spacing: Remove space before or after characters` | L11-C | native supported-grammar contract |
| `spacing: Space after list markers` | L11-D | native supported-grammar contract |
| `spacing: Space between Chinese Japanese or Korean and English or numbers` | L11-C | native supported-grammar contract |
| `spacing: Trailing spaces` | L11-C | native supported-grammar contract |
| `yaml: Add blank line after YAML` | L11-G | native data/metric contract; declared subset |
| `yaml: Dedupe YAML array values` | L11-G | native data/metric contract; declared subset |
| `yaml: Escape YAML special characters` | L11-G | native data/metric contract; declared subset |
| `yaml: Force YAML escape` | L11-G | native data/metric contract; declared subset |
| `yaml: Format tags in YAML` | L11-G | native data/metric contract; declared subset |
| `yaml: Format YAML array` | L11-G | native data/metric contract; declared subset |
| `yaml: Insert YAML attributes` | L11-G | native data/metric contract; declared subset |
| `yaml: Move inline fields to YAML` | L11-G | native data/metric contract; declared subset |
| `yaml: Move tags to YAML` | L11-G | native data/metric contract; declared subset |
| `yaml: Remove YAML keys` | L11-G | native data/metric contract; declared subset |
| `yaml: Sort YAML array values` | L11-G | native data/metric contract; declared subset |
| `yaml: YAML key sort` | L11-G | native data/metric contract; declared subset |
| `yaml: YAML timestamp` | L11-G | host-input: clock or literal lexicon |
| `yaml: YAML title` | L11-G | native data/metric contract; declared subset |
| `yaml: YAML title alias` | L11-G | native data/metric contract; declared subset |

</details>

<details>
<summary>mado (documented matrix entries): 38 frozen entries and packet ownership</summary>

| Reference entry | Packet | Required scope / acceptance contract |
| --- | --- | --- |
| `MD001` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD002` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD003` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD004` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD005` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD006` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD007` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD009` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD010` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD012` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD013` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD014` | L11-E | independent reference comparison; legacy semantics if deprecated |
| `MD018` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD019` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD020` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD021` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD022` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD023` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD024` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD025` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD026` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD027` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD028` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD029` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD030` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD031` | L11-E | independent reference comparison; legacy semantics if deprecated |
| `MD032` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD033` | L11-E | independent reference comparison; legacy semantics if deprecated |
| `MD034` | L11-F | independent reference comparison; legacy semantics if deprecated |
| `MD035` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD036` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD037` | L11-D | independent reference comparison; legacy semantics if deprecated |
| `MD038` | L11-E | independent reference comparison; legacy semantics if deprecated |
| `MD039` | L11-F | independent reference comparison; legacy semantics if deprecated |
| `MD040` | L11-E | independent reference comparison; legacy semantics if deprecated |
| `MD041` | L11-C | independent reference comparison; legacy semantics if deprecated |
| `MD046` | L11-E | independent reference comparison; legacy semantics if deprecated |
| `MD047` | L11-C | independent reference comparison; legacy semantics if deprecated |

</details>

<details>
<summary>gomarklint: 23 frozen entries and packet ownership</summary>

| Reference entry | Packet | Required scope / acceptance contract |
| --- | --- | --- |
| `external-link` | L11-H | host-input: verification receipts |
| `link-fragments` | L11-F | native document facts; H for external targets |
| `final-blank-line` | L11-C | native supported-grammar contract |
| `unclosed-code-block` | L11-E | native supported-grammar contract |
| `empty-alt-text` | L11-F | native document facts; H for external targets |
| `heading-level` | L11-C | native supported-grammar contract |
| `fenced-code-language` | L11-E | native supported-grammar contract |
| `duplicate-heading` | L11-C | native supported-grammar contract |
| `no-multiple-blank-lines` | L11-C | native supported-grammar contract |
| `no-setext-headings` | L11-C | native supported-grammar contract |
| `single-h1` | L11-C | native supported-grammar contract |
| `blanks-around-headings` | L11-C | native supported-grammar contract |
| `no-bare-urls` | L11-F | native document facts; H for external targets |
| `no-empty-links` | L11-F | native document facts; H for external targets |
| `no-emphasis-as-heading` | L11-D | native supported-grammar contract |
| `blanks-around-lists` | L11-D | native supported-grammar contract |
| `blanks-around-fences` | L11-E | native supported-grammar contract |
| `no-hard-tabs` | L11-C | native supported-grammar contract |
| `no-trailing-punctuation` | L11-C | native supported-grammar contract |
| `consistent-code-fence` | L11-E | native supported-grammar contract |
| `consistent-emphasis-style` | L11-D | native supported-grammar contract |
| `consistent-list-marker` | L11-D | native supported-grammar contract |
| `max-line-length` | L11-C | native supported-grammar contract |

</details>

### 1.2 — additional writing syntax

**Goal:** add a focused set of opt-in authoring constructs. The former 1.1 wikilink, explicit heading-ID/class and caller-controlled link-resolution proposal moves here after the native-lint milestone. Preserve its escaping, nesting, unresolved-target, duplicate-ID, safe-HTML and full/grouped rendering contracts; grammar remains independently opt-in.

Candidate order: definition lists; highlighted text (`==text==`);
superscript/subscript; spoiler or inserted-text spans. Emoji shortcodes and
smart punctuation are separate options, since they transform literal text
rather than merely introducing containers.

**Done when:** each syntax has a written delimiter/precedence/escaping contract,
independent switches, original-byte provenance and a safe HTML recipe. Syntax
inside code, links, math and custom rules remains protected. Typography defines
language policy and does not silently alter strict CommonMark/GFM literals.
Select a bounded subset for each actual release rather than coupling all candidates.

### 1.3 — tree processing and Markdown output

**Goal:** make structured document inspection and transformation convenient,
and allow callers to generate normalised Markdown from a validated tree.

- Public traversal/visitor conveniences with clear subtree skipping and
  source-order semantics, where the 1.0 API review identifies a need.
- Explicit transformation helpers that preserve tree validity and make source/
  token ownership after edits unambiguous.
- A Markdown writer with configurable markers, fences and wrapping, plus an
  explicit policy for custom nodes and selected extensions.

**Done when:** parse/write/parse tests preserve the declared semantic subset;
unsupported custom content has a defined fallback; edits cannot silently reuse
stale positions. A normalising writer is not advertised as lossless preservation
of original spelling, whitespace or comments.

### 1.4 and later — reusable document extensions

**Goal:** add further document structures only for demonstrated use cases.

Candidates include attributed/fenced containers, block directives with named
arguments, additional annotation/query conveniences and coherent optional
profiles assembled from individually tested extensions. Wikilink embeds need
a separate syntax/content-resolution design; they do not follow automatically
from link support.

**Done when:** nested/projected source ownership, interaction with existing
extensions, caller-controlled resource handling and rendering fallbacks are
specified and tested. Profile names do not imply compatibility with every
external dialect feature.

### Feature expansion priorities after the 1.0 release

A first static API/feature review identifies these additive candidates. This is
planning, not delivered functionality or a benchmark result. Proposed names are
not a public contract. All implementation and tests must be independently authored.

| Priority | Candidate | Boundary |
| --- | --- | --- |
| First | Typed traversal, document summary and link/image queries | Extend existing snapshot queries; support subtree skipping and early stop |
| First | Validated transformation helpers and Markdown writer | Define source/token invalidation and normalized round trips before implementation |
| First | Heading links/slugs and safe Markdown attributes | Separate content links from existing source anchors; sanitize attribute selection |
| First | Deterministic size/work budgets and parse checkpoints | Add compatible opt-in APIs; arbitrary callbacks remain a trust boundary |
| Next | Definition lists and additional opt-in math delimiters | Preserve CommonMark/GFM defaults and exact provenance |
| Next | Full-document plaintext, shared output contracts, terminal output and CLI | Reuse one tree; keep filesystem/terminal interaction in separate tools |
| Next | Versioned structured export, source maps and additional native analysis | Do not promise stable internal layout or persistent node identities |
| Separate products | Attributed text, math, highlighting and diagram adapters | Keep Foundation/UI/engines/resource loading outside the portable core |
| Investigation | Incremental parsing, input streaming and event output | Require invalidation/finalisation and ownership designs first |

Capability count does not substitute for tested semantics. Existing hooks,
outline, plain-text node queries, front matter and math are partial building
blocks for these proposals, not absent functionality. Public 1.x enum cases
cannot be expanded silently; use custom nodes and additive declarations.

### Separate architectural investigations

| Investigation | Required decision before implementation |
| --- | --- |
| Event-oriented parsing/output without a retained full AST | Define which source, validation, editor and reference services remain available; measure whether the alternative reduces actual workload cost |
| Incremental reparsing after edits | Define revision ownership, invalidation of references/list context/footnotes and exact result equivalence against a full parse |
| Input streaming | Specify late definitions, ownership, finalisation and explicit restrictions/fallbacks; progressive HTML alone does not provide this |
| Additional renderers | Choose a concrete need for structured tree export, LaTeX or another format and a policy for every extension/custom node |
| Further throughput, memory and fuzzing work | Use current profiles and representative workloads to choose the next change; preserve controls and separate gross allocation traffic from retained/peak memory |

No architecture rewrite or new major version is scheduled by this table.
Additive APIs can fit 1.x; a change that breaks the accepted contract requires
a separate major-version proposal. Built-in TeX/code-highlighting engines,
diagram execution, document styling and application-level linking are outside
the current runtime dependency boundary.

## Licences and origins

The package is MIT. Other libraries are study material for algorithms, design,
features and pitfalls. Never copy, adapt, translate or port their implementation
code, even under a permissive licence. Implement independently from specifications
and our own requirements; line-by-line rewriting and AI paraphrasing are not
independent implementation. Preserve existing origins and [NOTICE](../NOTICE).
Generated Unicode/HTML data keep their pinned source/version/licence metadata.
Specification texts remain separate CC-BY-SA 4.0 test data, outside the library.
The new policy does not rewrite historical provenance or remove existing notices.

## Historical records

The current documentation is deliberately limited to [the package guide](README.md)
and this document. Superseded plans, individual feature narratives, reviews,
acceptances and status logs are removed from the current tree. Their original
texts remain in Git history; links to necessary historical context pin the
pre-cleanup commit rather than keeping duplicate documents in an archive.
Dates, counts and pending-status statements in those snapshots refer to their
recorded checkpoint, not today's release state.

`API/` contains machine-readable compatibility inventories; `BenchmarkData/`
and `Validation/` retain raw measurements, logs, hashes and executed receipts.
`Releases/` holds version-specific release notes read by automation. Those
separate artifacts are evidence and inputs, rather than additional current
handbooks; their machine-consumed paths and bytes are preserved.
