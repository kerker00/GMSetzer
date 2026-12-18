# GMSetzer

[![Release](https://img.shields.io/github/v/release/kerker00/GMSetzer)](https://github.com/kerker00/GMSetzer/releases/latest)
[![CI](https://github.com/kerker00/GMSetzer/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/kerker00/GMSetzer/actions/workflows/ci.yml)
[![Swift](https://img.shields.io/badge/Swift-6.2%2B-F05138?logo=swift&logoColor=white)](Package.swift)
[![SwiftPM](https://img.shields.io/badge/SwiftPM-compatible-brightgreen)](Package.swift)
[![License](https://img.shields.io/github/license/kerker00/GMSetzer)](LICENSE)
[![CommonMark](https://img.shields.io/badge/CommonMark-652%2F652-brightgreen)](Tests/SetzerSpecTests/Resources/README.md)
[![GFM](https://img.shields.io/badge/GFM-672%2F672-brightgreen)](Tests/SetzerSpecTests/Resources/README.md)

A pure Swift Markdown toolkit with CommonMark and GitHub Flavored Markdown
parsing, HTML rendering, optional extensions and exact source positions.
Configurable native Markdown linting is in development for 1.1.
The library has no runtime dependencies and supports Linux.

Developed by **Markus Müller** with assistance from **Claude (Anthropic)**
and **Codex (OpenAI)**.

[Releases](https://github.com/kerker00/GMSetzer/releases) ·
[Documentation](Docs/README.md) · [Development status](Docs/Development.md#current-state)

Requires **Swift 6.2+**. Declared Apple deployment minimums: macOS 15,
iOS 18 and visionOS 2. Linux builds are verified on x86_64 and aarch64
([record](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/1.0.0.md#native-platform-builds-after-publication-23-november-2026)). The [1.x source-compatibility policy](Docs/README.md#source-compatibility) applies.

## Usage

```swift
import GMSetzer

let source = "# Hello\n\n- [x] Built with Swift"
let document = MarkdownParser(profile: .gfm).parse(source)
let html = HTMLRenderer().render(document)
```

Raw HTML is escaped by default, HTML comments are omitted, and dangerous URL
schemes are neutralised. Allowing raw HTML is explicit; it does not sanitise
HTML supplied by your own renderer hooks.

## GMSetzer Lint — 1.1 in development

The development catalogue implements **all 168 planned native rule IDs**, plus
three legacy rules. Rules are opt-in and analyze existing parses or explicitly
supplied workspace snapshots. The library never discovers files, makes network
requests or executes build commands.

- **Configuration and settings:** JSON/JSONC layers, presets, per-path overrides,
  scoped inline suppressions and markdownlint configuration import, including a
  supported YAML subset. Host applications get typed option controls, defaults,
  availability, reset/difference helpers and a configuration writer.
- **Document checks:** whitespace, text hygiene, headings, lists, quotes, inline
  style, code, HTML, links, images, tables and footnotes; typed front matter and
  portable schemas; document structure, terminology, explicit text metrics and
  token budgets. Unsupported foreign grammars are reported explicitly.
- **Workspace checks:** filename and directory conventions, local links and
  fragments, caller-selected slugs, duplicate paragraphs, unique metadata,
  supplied navigation targets and HTTP status receipts. Unknown, excluded or
  inaccessible targets remain incomplete instead of becoming missing-file errors.
- **Generated content:** validate tables of contents, document catalogs, exact
  included source slices and supplied build output. Build receipts use complete
  input snapshot identities to detect stale declared inputs.
- **Findings and advisory fixes:** exact source locations, English/German
  messages and fix-safety metadata. Suggested edits retain original-byte
  preconditions; review and consent requirements remain explicit. Multi-file plans
  detect conflicts and stale snapshots; opt-in fix-all rechecks each candidate
  with at most ten accepted rounds. Conflicts stop a round by default; explicit
  conflict deferral re-plans only whole nonconflicting fixes.

All 53 frozen markdownlint rules have a separate compatibility profile,
including their published options. Canonical GMSetzer IDs keep native defaults
and source semantics. Executed comparison evidence records reference errors
separately; fixes remain native advisory proposals. The six other reference
catalogues provide feature coverage and explicit native-profile boundaries,
without claiming complete foreign configuration or behavior parity.

With a development revision containing the 1.1 API:

```swift
import GMSetzer

let document = MarkdownParser().parse("## Start\n\n#### Details\n")
let configuration = LintConfigurationCompiler.compile([
    LintConfigurationLayer(origin: "host", preset: .recommended)
]).configuration
let report = try LintAnalyzer.analyze(document, configuration: configuration)
```

The 1.1 implementation at `3d5698d` passes **635 tests in both Debug
and Release** on macOS ARM / Swift 6.2.3 and Linux / Swift 6.2.0, including all 652
protected CommonMark and 672 GFM examples. The
[full minimum-toolchain CI](https://github.com/kerker00/GMSetzer/actions/runs/49634918033)
passes all five jobs: library/specification tests on both platforms, six DocC
archives and the frozen 1.0 API check (1,545 declarations), plus development tools.
The separate package in `Tools/Package.swift` passes 29 tests in Debug and Release
on Intel macOS and Linux, and `Tools/SetzerTools` passes 116 tests in both
configurations. Existing benchmark listings and the guarded contract for all
35 release cases pass without sampling.

The first approved campaign completed all 105 repetitions and exposed latency
failures and rounded disabled-control timings. The first targeted corrections
merged in [PR #81](https://github.com/kerker00/GMSetzer/pull/81) as `450b734`.
Compatibility/native latency and affected-case performance acceptance remain open
([results](Docs/Development.md#remaining-path-to-110)).
Shared prose projection and direct text construction subsequently merged in
[PR #82](https://github.com/kerker00/GMSetzer/pull/82) as `7e390d0`, with 637 tests
passing locally on macOS and Linux in Debug/Release. Its
[minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/49649997859)
passes all five jobs at reviewed source `4f29906`; measured release acceptance
remains open. ASCII spacing and default link-confusable scans subsequently merged
in [PR #83](https://github.com/kerker00/GMSetzer/pull/83) as `0306235`;
[full CI](https://github.com/kerker00/GMSetzer/actions/runs/50234766207) passes
all five jobs at reviewed source `c605c0e`, including 641 library/spec tests in
Debug and Release on macOS and Linux. Focused native-prose diagnostics improve
latency by about 18%, while the approved time limits remain unmet.
Shared visible spans and streamlined reference scanning merged in
[PR #84](https://github.com/kerker00/GMSetzer/pull/84) as `1c6299b`, with 642
library/spec tests passing locally in Debug and Release. Its
[minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50245974707)
passes all five jobs at reviewed source `0d9f220`, including library checks on
macOS and Linux, development tools on both platforms and DocC/API. Performance
acceptance remains open. Streaming text metrics subsequently merged in
[PR #85](https://github.com/kerker00/GMSetzer/pull/85) as `13b1f96`, with 645 tests
passing locally in Debug and Release and focused AddressSanitizer checks passing.
Its [minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50250168535)
passes all five jobs at reviewed source `8a828a1`, including macOS/Linux library
tests, development tools on both platforms and DocC/API. Performance acceptance
remains open. Shared immutable lint views and configuration identity subsequently
merged in [PR #86](https://github.com/kerker00/GMSetzer/pull/86) as `6ac9e97`, with
646 tests passing locally in Debug and Release. Its
[minimum-Swift CI](https://github.com/kerker00/GMSetzer/actions/runs/50253248577)
has passed Linux library tests, development tools on both platforms and DocC/API.
Its macOS ARM job was cancelled before executing steps; the targeted retry is
queued. Performance acceptance remains open. The separate
[WP24 evidence](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/reference-acceptance/validation.json) retains
all seven reference runs at their recorded source and the 53-rule compatibility profile.

Seven Apple-target Release builds also pass locally with Xcode 27.2 / Swift
6.4.2 at the declared macOS 15, iOS 18 and visionOS 2 deployment floors.
[Apple build evidence](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25b-execution.json) covers
all six modules on device/simulator and supported architecture variants; this
step merged through PR #71 as `5d142ff` and does not establish minimum-OS
runtime behavior.

An [independent HTTPS SwiftPM client](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/platforms/wp25c-execution.json)
also passes seven public API smoke groups in Debug and Release at exact public
revision `5d142ff`, importing all six products. This WP25c evidence
merged through PR #72 as `bec65bd`.

Before 1.1 is ready, measured performance acceptance (WP25d) and release
preparation (WP26) remain.
[Performance input preparation](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d1-preparation.json)
now verifies complete recommended/GFM analysis through 5 MB on a separately
named fixture. The [twelve-case measurement driver](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d2-preparation.json)
is also built and its input validation passes; it merged through PR #74 as
`8b2683c`.
The [native-default profile preflight](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3a-preparation.json)
also classifies all 168 small-input setup cases and combined inputs: 100 KB and
1 MB complete, 5 MB explicitly partial; this preparation merged through PR #75
as `6bfc4ca`.
A separate [code-heavy native candidate](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/performance/wp25d3b-preparation.json)
now completes analysis through 5 MB with all 168 native defaults and has its
own validated three-case measurement driver. PR #76 merged as `1e40457`;
reviewed adoption of this narrow scope remains pending;
the text-heavy limits remain.
[PR #77](https://github.com/kerker00/GMSetzer/pull/77) merged as `2c47a19`, adding
[footnote paragraph support](Docs/Development.md#footnote-paragraph-projection-correction),
independent structural section facts, bounded heading-text preparation and
workspace/fix preflights. The retained footnote input now completes; dedicated
list/quote footnote boundaries remain separate. The same PR moves full execution
archives out of the current repository tree while preserving active contracts
and independent test fixtures.
[PR #79](https://github.com/kerker00/GMSetzer/pull/79), merged as `3dd3149`, adds
an explicit `.largeDocument` validation profile to the unreleased schema API:
100,000 instance nodes, 1 MiB decoded data and 1,000,000 checks.
It completes schema-only validation of the retained 5 MB prose input; the
standard profile and that input's all-rule overload result are preserved.
See the [schema profile contract](Docs/README.md#native-schema-subset).
Timing measurements and the acceptance verdict remain pending. **The published release
remains 1.0.0**, with three optional native
analysis rules. See the [implementation status and release gates](Docs/Development.md#current-state).

The [package guide](Docs/README.md#analysis-and-suggested-fixes) documents
all rule families, options, exclusions and fix policies, including
[metadata/schemas](Docs/README.md#front-matter-and-schema-rules),
[structure/metrics](Docs/README.md#document-structure-and-metric-rules),
[workspace/filenames](Docs/README.md#workspace-and-filename-rules),
[headings/generated content](Docs/README.md#remaining-heading-and-generated-content-rules),
[batch planning/fix-all](Docs/README.md#batch-fix-planning-and-fix-all),
[markdownlint aliases](Docs/README.md#markdownlint-aliases) and
[host settings](Docs/README.md#host-settings-support).

## Performance

The **M7 measurement snapshot** (runtime `f2e0a0e`), measured on
22 November 2026 on Apple M2 / macOS 27.0.1 / Swift 6.4.2 in Release mode,
parses the same `mixed-v1` documents as follows.
These are median parse times, including parser/tree construction and teardown;
HTML rendering is outside the measurement; GMSetzer syntax-token collection is off.

| Input | GMSetzer CommonMark | cmark-gfm C core | swift-markdown |
| --- | ---: | ---: | ---: |
| 100 KB | 2.13 ms | 1.68 ms | 24.41 ms |
| 1 MB | 23.13 ms | 18.76 ms | 249.82 ms |

GMSetzer and C enable source positions. `swift-markdown` uses different default
options and includes its Swift tree; it is a contextual comparison. The rows
predate 1.0 release preparation and are not release-specific timings or a general speed guarantee.
Actual inputs are 100,284 and 1,000,100 UTF-8 bytes. See
[measurement conditions and native x64 results](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/M7/inline-input-2026-11-22.md#completion),
[same-run raw timings](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/BenchmarkData/m7-inline-input-2026-11-22/mac-parser-b/receipt.json) and
[all benchmark reports](Docs/Development.md#performance-measurements). A
[23 November control check](https://github.com/kerker00/GMSetzer/blob/418882ff66357ce17e968d389b62d77296d665db/Docs/Benchmarks.md#readme-control-check-23-november-2026)
records 2.14 / 22.33 ms for GMSetzer on the same runtime sources.

## Released 1.0 capabilities

- CommonMark and GFM tables, task lists, strikethrough, extended autolinks and
  rendering policies, tested against all 652 CommonMark / 672 pinned GFM examples.
- Selectable front matter, footnotes, alerts, callouts and opaque TeX syntax.
  Math rendering is caller-owned; no TeX engine is included. See the
  [extension and rendering examples](Docs/README.md#optional-syntax).
- Original UTF-8 bytes, immutable `Sendable` trees, optional syntax tokens,
  byte/UTF-16 position conversion, parent/caret queries and heading outlines.
- Three optional native analysis rules, portable findings and suggested edits,
  with English/German message lookup. See [editor services](Docs/README.md#position-and-tree-queries).
- Custom block/inline rules, transforms and HTML hooks through the
  [extension API](Docs/README.md#custom-extensions).

`parse(bytes:)` preserves malformed UTF-8 in the original source and replacement-
decodes literals. A leading UTF-8 BOM remains in the source and byte offsets.
The library is independent of application sessions, UI frameworks and consumer
checkouts. `import GMSetzer` exposes all five modules; each is also available
separately. See the [syntax/source contract](Docs/README.md#tree-and-source-coordinates).

## Progressive HTML

Prepare structural HTML groups once and render requested groups with complete
Markdown context, including references and footnotes. Full parsing precedes
output; this is not input streaming. Giant blocks remain indivisible, raw HTML
and document-order hooks can require a whole-document fallback, and no general
peak-memory reduction is established. See the [API and limits](Docs/README.md#progressive-html).

## Installation

The first stable source release is **[GMSetzer 1.0.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.0.0)**.
Use Swift Package Manager:

```swift
.package(url: "https://github.com/kerker00/GMSetzer.git", from: "1.0.0")
```

Add `.product(name: "GMSetzer", package: "GMSetzer")` to your target, or choose
one of the five lower-level products. GitHub provides automatic source ZIP and
tar.gz downloads; no registry or binary assets are required.
See the [release notes](Docs/Releases/1.0.0.md),
[executed release checks](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/1.0.0.md),
[API contract](Docs/README.md#source-compatibility) and
[development roadmap](Docs/Development.md#roadmap).

## Development

Run `swift test` for library/specification tests and
`swift test --package-path Tools/SetzerTools` for the repository tools, which
are written in Swift as well.
Reference comparisons and benchmarks live in the separate `Tools/` package;
their dependencies do not reach library users. Follow
[CONTRIBUTING](CONTRIBUTING.md) and the [measurement instructions](Docs/Development.md#performance-measurements)
before full benchmark or long-test runs.

Build the six DocC archives with
`swift run --package-path Tools/SetzerTools setzer-tools build-docs`.
Check public source compatibility with
`swift run --package-path Tools/SetzerTools setzer-tools check-api --graph-dir .build/documentation/symbolgraph`.

## Licence

[MIT](LICENSE). Third-party notices and test-fixture licences are in [NOTICE](NOTICE).
The specification examples are CC-BY-SA 4.0 test data, not part of the library.

Execution logs, benchmark samples and generated run inventories are kept outside
Git. Active input contracts and deliberate test fixtures remain versioned; the
[archive index](Docs/Validation/archive-index.json) identifies the historical
snapshot and the verified backup.
