# GMSetzer

[![Release](https://img.shields.io/github/v/release/kerker00/GMSetzer)](https://github.com/kerker00/GMSetzer/releases/latest)
[![CI](https://github.com/kerker00/GMSetzer/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/kerker00/GMSetzer/actions/workflows/ci.yml)
[![Swift](https://img.shields.io/badge/Swift-6.2%2B-F05138?logo=swift&logoColor=white)](Package.swift)
[![SwiftPM](https://img.shields.io/badge/SwiftPM-compatible-brightgreen)](Package.swift)
[![License](https://img.shields.io/github/license/kerker00/GMSetzer)](LICENSE)
[![CommonMark](https://img.shields.io/badge/CommonMark-652%2F652-brightgreen)](Tests/SetzerSpecTests/Resources/README.md)
[![GFM](https://img.shields.io/badge/GFM-672%2F672-brightgreen)](Tests/SetzerSpecTests/Resources/README.md)

A pure Swift Markdown parser with CommonMark, GitHub Flavored Markdown,
optional extensions, exact source positions and safe-default HTML output.
The library has no runtime dependencies and supports Linux.

Developed by **Markus Müller** with assistance from **Claude (Anthropic)**
and **Codex (OpenAI)**.

[Releases](https://github.com/kerker00/GMSetzer/releases) ·
[Documentation](Docs/README.md) · [Development status](Docs/Development.md#current-state)

Requires **Swift 6.2+**. Declared Apple deployment minimums: macOS 15,
iOS 18 and visionOS 2. Linux builds are verified on x86_64 and aarch64
([record](Docs/Validation/Release/1.0.0.md#native-platform-builds-after-publication-23-november-2026)). The [1.x source-compatibility policy](Docs/README.md#source-compatibility) applies.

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
[measurement conditions and native x64 results](Docs/Validation/M7/inline-input-2026-11-22.md#completion),
[same-run raw timings](Docs/BenchmarkData/m7-inline-input-2026-11-22/mac-parser-b/receipt.json) and
[all benchmark reports](Docs/Development.md#performance-measurements). A
[23 November control check](https://github.com/kerker00/GMSetzer/blob/418882ff66357ce17e968d389b62d77296d665db/Docs/Benchmarks.md#readme-control-check-23-november-2026)
records 2.14 / 22.33 ms for GMSetzer on the same runtime sources.

## Planned next release

Version 1.1 is planned as **GMSetzer Lint**, comprehensive native Markdown linting: configurable
document rules, portable project/metadata checks and source-preserving advisory
fixes. Vale is excluded. See the [implementation plan and release gates](Docs/Development.md#11--comprehensive-native-markdown-linting).
The development catalogue now implements all 168 planned native rule IDs, plus
three legacy rules. Fix planning, reference acceptance and release validation
remain in progress.

The in-development foundation includes native configuration, scoped inline
directives and twelve `.recommended` checks for headings, whitespace, links,
images, references, tables, footnotes and front-matter keys, plus six core
whitespace and line rules (tabs, blank lines, final newline, line endings,
indentation, repeated spaces), nine opt-in text-hygiene checks (typography,
invalid UTF-8, invisible characters, mojibake, conflict markers, unclosed
comments), line and heading length limits counted in visible characters, and
six heading spacing checks (ATX separators, blank lines and indentation), and
five heading style and structure checks (consistent style, a single title,
trailing punctuation, emphasis used as a heading, a first-line heading), plus
fifteen list checks (markers, numbering, indentation, spacing and task boxes),
and fifteen quote/inline checks (blockquotes, emphasis, strikethrough, thematic
breaks, hard breaks and conservative typography), plus fifteen code/HTML and
extension checks (fences, languages, shell prompts, HTML policy, callouts,
math and target-flavour compatibility), plus seventeen link, reference and
image checks (bare and reversed URLs, link forms and titles, destinations,
definition order, case and duplicates, heading anchors), plus thirteen table
and footnote checks (blank lines, pipe and column style, hidden cells, orphaned
rows, header formatting, indentation, sorting, unused, empty, ordered and
numbered footnotes, footnotes before punctuation), plus thirteen front-matter
and schema checks (spacing, key/array styles, required fields, tags, supplied
titles/timestamps and compiled native document schemas). Typed metadata and
the bounded schema validator are also available independently. Seventeen further
rules cover required document structure, terminology, paragraph and table limits,
named readability estimates and explicit token budgets. All eight
`.consistent` style additions are implemented. Foreign grammars are explicitly
reported as unsupported.
Thirty-seven markdownlint rule numbers are accepted aliases after an executed
comparison with the pinned reference; fourteen other mappings remain blocked
with documented differences. Markdownlint
configuration files (JSON, JSONC, YAML) and comments can be imported. Host
applications get what a settings screen needs: typed option controls, rule
availability, a fix offer switch, exact reset and difference helpers and a
writer for `.gmsetzerlint.json`. See the
[recommended](Docs/README.md#recommended-native-rules),
[whitespace](Docs/README.md#core-whitespace-rules),
[text hygiene](Docs/README.md#text-hygiene-rules),
[length](Docs/README.md#length-rules),
[heading spacing](Docs/README.md#heading-spacing-rules),
[heading style](Docs/README.md#heading-style-and-structure-rules),
[list](Docs/README.md#list-rules),
[quote/inline style](Docs/README.md#quote-and-inline-style-rules),
[code/HTML/extensions](Docs/README.md#code-html-and-extension-rules),
[links/references/images](Docs/README.md#link-reference-and-image-rules),
[tables/footnotes](Docs/README.md#table-and-footnote-rules),
[metadata/schemas](Docs/README.md#front-matter-and-schema-rules),
[structure/metrics](Docs/README.md#document-structure-and-metric-rules),
[workspace/filenames](Docs/README.md#workspace-and-filename-rules),
[remaining headings/generated content](Docs/README.md#remaining-heading-and-generated-content-rules),
[alias](Docs/README.md#markdownlint-aliases),
[import](Docs/README.md#markdownlint-import) and
[settings](Docs/README.md#host-settings-support) contracts.
This is unreleased; 1.0.0 still supplies three optional native rules.

## What it provides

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
[executed release checks](Docs/Validation/Release/1.0.0.md),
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
