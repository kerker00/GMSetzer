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
GMSetzer 1.1 adds configurable native Markdown linting.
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

## GMSetzer Lint — 1.1

The 1.1 catalogue implements **all 168 planned native rule IDs**, plus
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

With the 1.1 API:

```swift
import GMSetzer

let document = MarkdownParser().parse("## Start\n\n#### Details\n")
let configuration = LintConfigurationCompiler.compile([
    LintConfigurationLayer(origin: "host", preset: .recommended)
]).configuration
let report = try LintAnalyzer.analyze(document, configuration: configuration)
```

This source implements the 1.1 API. See [published releases](https://github.com/kerker00/GMSetzer/releases)
for available versions. The [1.1 release notes](Docs/Releases/1.1.0.md) describe
its features and known limitations. The owner chose to finish the optimization campaign and
release the existing synchronous implementation. Internal async/four-worker
experiments are excluded from the supported API and default execution path.

Performance targets are not all met. Large native prose can reach finding/work
limits and return partial results; always check completeness and skipped-rule
reasons. Historical failed/unqualified benchmarks remain recorded. Prototype
measurements do not describe the shipped synchronous path, and no fixed
latency or full performance-acceptance pass is promised. See the
[release decision and remaining checks](Docs/Plans/release-1.1-readiness.md).

Correctness, source compatibility, platform checks, documentation and final
release verification remain required. Earlier CI/platform receipts retain their
recorded source scope and do not qualify the final 1.1 source automatically.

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

The [1.1 timing summary](Docs/Performance/1.1.0.md) separates normal parser
measurements from internal lint experiments and records sources, conditions,
raw-archive identities and remaining limits. The latest normal Release parser
snapshot is **21 December / Linux x86_64 / i5-6600K / Swift 6.4.3**, source
`0aa3109`, on `mixed-v1`: source positions on, optional syntax tokens off:

| Input | CommonMark | GFM |
| --- | ---: | ---: |
| 100 KB (100,284 bytes) | 2.72 ms | 3.63 ms |
| 1 MB (1,000,100 bytes) | 30.13 ms | 43.22 ms |

These are medians across three independent processes per case, including
parser/tree construction, validation and teardown. They predate the final tag;
HTML/indexes/linting are outside this table. **There is no fresh final-source
latency measurement of 1.1's public synchronous lint service.** The private
four-worker results (about 203/295 ms for 1-MB native analysis/composition)
are experimental and do not describe the shipped path. Performance targets
remain unmet/unqualified as documented in the summary.

### Historical M7 comparison on Apple M2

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

## Planned: tools for AI agents — 1.2

After linting, 1.2 is planned to make GMSetzer usable from agents and scripts
without writing Swift: reading single sections by heading, structure-aware
chunking under a token limit, versioned JSON output, and lint presets for
model-written Markdown and agent instruction files. A separate command-line
project builds on these services. The library itself stays dependency-free. Nothing of this is
released yet; see the [1.2 plan](Docs/Development.md#12--tools-for-ai-agents-and-automation).

## Installation

Use Swift Package Manager once the `1.1.0` tag is available:

```swift
.package(url: "https://github.com/kerker00/GMSetzer.git", from: "1.1.0")
```

Add `.product(name: "GMSetzer", package: "GMSetzer")` to your target, or choose
one of the five lower-level products. GitHub provides automatic source ZIP and
tar.gz downloads; no registry or binary assets are required.
See the [1.1 release notes](Docs/Releases/1.1.0.md),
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
