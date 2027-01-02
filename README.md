<div align="center">

# GMSetzer

**Parse, render, write and lint Markdown — in pure Swift.**

[![Release](https://img.shields.io/github/v/release/kerker00/GMSetzer)](https://github.com/kerker00/GMSetzer/releases/latest)
[![CI](https://github.com/kerker00/GMSetzer/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/kerker00/GMSetzer/actions/workflows/ci.yml)
[![Swift](https://img.shields.io/badge/Swift-6.2%2B-F05138?logo=swift&logoColor=white)](Package.swift)
[![SwiftPM](https://img.shields.io/badge/SwiftPM-compatible-brightgreen)](Package.swift)
[![License](https://img.shields.io/github/license/kerker00/GMSetzer)](LICENSE)
[![CommonMark](https://img.shields.io/badge/CommonMark-652%2F652-brightgreen)](Tests/SetzerSpecTests/Resources/README.md)
[![GFM](https://img.shields.io/badge/GFM-672%2F672-brightgreen)](Tests/SetzerSpecTests/Resources/README.md)

[Quickstart](#quickstart) · [Features](#features) · [Linting](#linting) ·
[Performance](#performance) · [Documentation](#documentation)

</div>

CommonMark and GitHub Flavored Markdown, safe-default HTML, exact source
positions and configurable native linting. Eight published library products, no external
runtime package dependencies, with support for Apple platforms and Linux.

**GMSetzer 1.6.0 is published.** See the
[stable release](https://github.com/kerker00/GMSetzer/releases/tag/v1.6.0),
[1.6 notes](Docs/Releases/1.6.0.md) and
[verified release record](Docs/Validation/Release/1.6.0.md).

**New in 1.6:** checked selected local/workspace lint fixes, native reference and
located-anchor facts, checked reference/file-link rename and complete/still-open
destination completion. The native editing APIs perform no file or network I/O;
consumers own their buffers, transactions and permission model.
Checked rename also preserves explicitly selected footnotes in mixed documents.

The portable-filename policy adds an opt-in `portable` setting to
`file-name-characters`. It checks every logical path component while retaining
the existing default behavior; see [contract](Docs/Plans/portable-file-names.md).
The disabled policy also preserves its previous effective configuration identity.

Native footnote APIs expose bounded, source-backed occurrences and
first-definition binding through `Footnotes.occurrences(in:control:)`. This
read-only API reuses the opt-in grammar; see [contract](Docs/Plans/footnote-navigation-facts.md).

Developed by **Markus Müller** with assistance from **Claude (Anthropic)**
and **Codex (OpenAI)**.

**Retained from 1.5:** bounded source-free copy/heading/destination plans, ordered
combination with footnote reconciliation and explicit metadata policies, and
standalone native-extension HTML. See the [transformation contracts](Docs/DocumentTransformations.md).

**Retained from 1.4:** owned subtree/section Markdown output, required footnote
dependencies and opt-in writing of existing front matter, footnotes, math, alerts
and callouts. See the [1.4 plan](Docs/Plans/release-1.4-writer-completeness.md)
and [conversion contracts](Docs/MarkdownConversion.md).

The `SetzerMarkdown` product introduced in 1.3 supplies the CommonMark/GFM writer,
generated trees, HTML documents/fragments, structured conversion reports and
caller-controlled links/images. CLI I/O and OCR remain separate adapters.

### 1.7 development: editing, lists, tables and TOC

The owner selected all four families for one 1.7 release. Merged
[PR #123](https://github.com/kerker00/GMSetzer/pull/123) adds snapshot-bound
heading/task plans; merged [PR #124](https://github.com/kerker00/GMSetzer/pull/124)
adds validated emphasis, strong, strikethrough and code-span actions. R3 adds
[list continuation, indentation and renumbering](Docs/ListEditing.md) in
merged [PR #125](https://github.com/kerker00/GMSetzer/pull/125). Keyboard review
corrections are merged in [PR #126](https://github.com/kerker00/GMSetzer/pull/126),
with complete Debug/Release suites passing on Mac and Linux x86_64/ARM64.
R4 [native table grids, navigation and editing](Docs/TableEditing.md) are qualified
in [PR #127](https://github.com/kerker00/GMSetzer/pull/127), pending owner review/merge. TOC and integrated qualification remain open.
See the [release plan](Docs/Plans/release-1.7-source-editing.md) and
[source-edit contract](Docs/SourceEditing.md). Published 1.6.0 remains the stable
release; this development work is not a complete or published 1.7.


## Quickstart

### Installation

Use Swift Package Manager with the published `1.6.0` release:

```swift
.package(url: "https://github.com/kerker00/GMSetzer.git", from: "1.6.0")
```

Add `.product(name: "GMSetzer", package: "GMSetzer")` to your target.
Individual products are available for syntax, parsing, extensions, HTML, analysis
and Markdown conversion. The `SetzerExtensionsHTML` product adds
standalone native footnote/admonition HTML. The original GMSetzer wrappers
remain available and source-compatible.

### Usage

```swift
import GMSetzer

let document = MarkdownParser(profile: .gfm).parse("# Hello\n\n- [x] Built with Swift")
let html = HTMLRenderer().render(document)
```

| Requirement | Supported scope |
| --- | --- |
| Swift | 6.2 or later |
| Apple deployment floors | macOS 15 · iOS 18 · visionOS 2 |
| Linux | Current 1.6 qualification on x86_64; [1.0 also verified aarch64](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/1.0.0.md#native-platform-builds-after-publication-23-november-2026) |

Declared deployment floors and SDK builds are separate from minimum-OS/device
runtime proof. See the [release checks](Docs/Validation/Release/1.6.0.md) and
[1.x source-compatibility policy](Docs/README.md#source-compatibility).

## Features

| Area | What you get | Details |
| --- | --- | --- |
| Parsing | CommonMark and GFM; all protected 652 CommonMark / 672 GFM examples | [GFM](Docs/README.md#gfm) |
| Optional syntax | Selected front matter, footnotes, alerts, callouts and opaque TeX | [Extensions](Docs/README.md#optional-syntax) |
| HTML | Safe defaults, renderer hooks and progressive structural output | [HTML](Docs/README.md#safe-html-and-hooks) |
| Markdown conversion | Public writer, generated trees, HTML fragments/documents, typed loss reports and safe destination mapping | [Contracts](Docs/MarkdownConversion.md) |
| Source services | Original UTF-8 bytes, optional tokens, UTF-16 conversion, tree/caret queries and outlines | [Coordinates](Docs/README.md#tree-and-source-coordinates) |
| Linting | 168 native rule IDs plus three legacy rules; separate 53-rule markdownlint profile | [Analysis](Docs/README.md#analysis-and-suggested-fixes) |
| Workspaces and edits | Supplied snapshots, link/metadata checks, generated-content validation and advisory multi-file fixes | [Workspaces](Docs/README.md#workspace-and-filename-rules) · [Fixes](Docs/README.md#batch-fix-planning-and-fix-all) |

## Linting

Rules are opt-in. Analyze an existing parse with a preset:

```swift
let configuration = LintConfigurationCompiler.compile([
    LintConfigurationLayer(origin: "host", preset: .recommended)
]).configuration
let report = try LintAnalyzer.analyze(document, configuration: configuration)
```

- **Configuration:** JSON/JSONC layers, path overrides, inline suppressions,
  markdownlint import and typed host settings.
- **Document checks:** whitespace, headings, lists, links, tables, footnotes,
  metadata/schemas, terminology, text metrics and token budgets.
- **Workspace checks:** caller-supplied links/fragments, naming, metadata,
  navigation, HTTP receipts and generated content.
- **Advisory fixes:** exact byte preconditions, explicit safety/review/consent,
  stale/conflict checks and bounded opt-in fix-all.

Canonical GMSetzer IDs retain native defaults. The separate markdownlint profile
covers all 53 frozen rules and published options; other reference catalogues
have explicit native boundaries. No universal foreign-linter parity is claimed.
See [rules and options](Docs/README.md#analysis-and-suggested-fixes),
[markdownlint aliases](Docs/README.md#markdownlint-aliases) and
[host settings](Docs/README.md#host-settings-support).

## Performance

### Current GMSetzer 1.1 comparison

Measured **22 December 2026 on Linux x86_64 / Intel i5-6600K / 32 GB**,
using the **GMSetzer 1.1.0 source** at `26bcc6e`, before release tagging.
Median parse times for identical `mixed-v1` inputs; lower is faster.

| Parser | Language | 100 KB | 1 MB | 5 MB |
| --- | --- | ---: | ---: | ---: |
| MD4C 0.6.0 ‡ | C | 0.47 ms | 4.65 ms | 23.19 ms |
| pulldown-cmark 0.13.6 ‡ | Rust | 0.65 ms | 6.87 ms | 37.08 ms |
| cmark-gfm (swift-cmark 0.9.0) | C | 1.66 ms | 19.94 ms | 113.35 ms |
| **GMSetzer 1.1.0** | Swift | 2.65 ms | 29.53 ms | 152.14 ms |
| markdown-it 15.2.0 | JavaScript | 8.96 ms | 91.27 ms | 546.67 ms |
| marked 18.4.2 | JavaScript | 10.68 ms | 115.14 ms | 563.30 ms |
| swift-markdown 0.9.0 † | Swift + C | 9.86 ms | 115.33 ms | 546.28 ms |
| markdown-it-py 4.2.0 | Python | 102.34 ms | 1064.42 ms | 5675.33 ms |

At 1 MB, GMSetzer is about **3.9× as fast as swift-markdown** in
this setup. C and Rust lead the table; their services differ: ‡ MD4C consumes
callbacks and pulldown-cmark consumes offset-bearing events, without GMSetzer's
retained, validated, source-positioned AST. † swift-markdown uses its default
extensions and Swift tree, so its row is contextual.

Eight independent batch processes per case, three warmups per process, rotating
parser order. Startup and file I/O are excluded. Swift 6.4.3 / Rust 1.100.0 /
Python 3.14.10 / Node 26.13.1; native builds use Release optimization. Actual
inputs are 100,284 / 1,000,100 / 5,000,500 UTF-8 bytes. GMSetzer uses CommonMark,
source positions on and optional syntax tokens off. Parse rows exclude HTML,
indexes and linting. See [HTML timings, ranges, options and evidence](Docs/Performance/1.1.0.md#current-gmsetzer-11-cross-language-comparison--22-december).

**The public synchronous lint service is not freshly timed, and performance
targets are not all met.** These parser results do not close those release gaps.

## Limits and safety

- The library operates on supplied bytes and snapshots; it never discovers
  files, fetches network resources or executes builds.
- Raw HTML is escaped by default, comments omitted and dangerous URL schemes
  neutralised. Raw-HTML opt-ins and hook output are caller trust boundaries.
- Native linting of large prose can reach finding/work limits, including the documented
  5-MB boundary. Check completeness and skipped-rule reasons; fixes stay advisory.
- Public analysis is synchronous. Internal async/four-worker experiments
  remain outside the supported API and default path.

### Progressive HTML

Progressive structural output follows a complete parse. Giant blocks, raw HTML
or ordered hooks can require whole-document fallback; input streaming and
bounded peak memory are not promised. See [progressive HTML](Docs/README.md#progressive-html)
and the [release decision](Docs/Plans/release-1.1-readiness.md).

## Documentation

[Package guide](Docs/README.md) · [1.6 release notes](Docs/Releases/1.6.0.md) ·
[Release checks](Docs/Validation/Release/1.6.0.md) · [Development and roadmap](Docs/Development.md)

### GMSetzer 1.2 — portable document services

The published release includes four service families: public sections and
source selections; source-mapped text projections and metrics; traversal and
typed queries; protected source partitions. See the
[1.2 release plan](Docs/Plans/release-1.2-document-services.md) for contracts,
acceptance and exclusions. [PR #96](https://github.com/kerker00/GMSetzer/pull/96)
merged all four packages into main; see [public contracts](Docs/DocumentServices.md).
They are available in the published 1.2.0 tag after release-preparation
[PR #98](https://github.com/kerker00/GMSetzer/pull/98). See
[1.2 notes](Docs/Releases/1.2.0.md) and [release checks](Docs/Validation/Release/1.2.0.md).

The separate GMSetzerCLI project (`mdsetzer`) owns terminal commands, selectors,
versioned JSON output, context packing, agent presets and MCP. GMSetzer supplies
consumer-neutral Markdown APIs; CLI and library versions remain independent.

<a id="architecture-maintenance--unreleased"></a>

## Architecture maintenance — 1.5

Native extension HTML is available independently through `SetzerExtensionsHTML`,
while the GMSetzer wrappers preserve existing source APIs. Shared extension
ownership, located transform errors, earlier metadata admission, consolidated
development flags and a small Linux PR build address the December review.
[PR #105](https://github.com/kerker00/GMSetzer/pull/105) integrated the reviewed
PR #104 changes into `main` as `606f3e4`. These changes ship in 1.5.0.
See [maintenance decisions](Docs/Plans/architecture-maintenance.md).

<a id="unreleased-work"></a>

## Document transformations — 1.5

Published in 1.5.0 after PRs #103, #105, #106 and #107. Bounded plans return
source-free snapshots with explicit origin mappings. Heading shifts/mappings
and decoded destination callbacks operate on owned scopes. Ordered combination
reconciles footnotes and requires explicit metadata selection/omission for
conflicting inputs. PR #108 corrects footnote HTML identity after transformation,
including repeated calls, callout titles, cyclic notes and grouped output.
See the [contracts](Docs/DocumentTransformations.md), [notes](Docs/Releases/1.5.0.md)
and [verified release record](Docs/Validation/Release/1.5.0.md).

## Development

```sh
swift test
swift test --package-path Tools/SetzerTools
```

Reference tools and benchmarks live in the separate `Tools/` package. Follow
[Contributing](CONTRIBUTING.md) and the [measurement instructions](Docs/Development.md#performance-measurements)
for applicable authorization before full benchmarks or long test runs. All eight
DocC catalogs and the frozen API guard use the repository's Swift maintenance tools.

## Licence

[MIT](LICENSE) · [Third-party notices and fixture licences](NOTICE)

Specification examples are CC-BY-SA 4.0 test data. Raw execution logs and
measurements stay outside Git; the [archive index](Docs/Validation/archive-index.json)
identifies retained historical evidence.
