<div align="center">

# GMSetzer

**Parse, render, and lint Markdown — in pure Swift.**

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
positions and configurable native linting. Six library products, no external
runtime package dependencies, with support for Apple platforms and Linux.

Developed by **Markus Müller** with assistance from **Claude (Anthropic)**
and **Codex (OpenAI)**.

This source implements the **1.1 API**. See [published releases](https://github.com/kerker00/GMSetzer/releases)
for available versions and the [1.1 notes](Docs/Releases/1.1.0.md) for scope and limits.

## Quickstart

### Installation

Use Swift Package Manager once the `1.1.0` tag is available:

```swift
.package(url: "https://github.com/kerker00/GMSetzer.git", from: "1.1.0")
```

Add `.product(name: "GMSetzer", package: "GMSetzer")` to your target.
Individual products are available for syntax, parsing, extensions, HTML and analysis.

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
| Linux | Current 1.1 qualification on x86_64; [1.0 also verified aarch64](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/1.0.0.md#native-platform-builds-after-publication-23-november-2026) |

Declared deployment floors and SDK builds are separate from minimum-OS/device
runtime proof. See the [release checks](Docs/Validation/Release/1.1.0.md) and
[1.x source-compatibility policy](Docs/README.md#source-compatibility).

## Features

| Area | What you get | Details |
| --- | --- | --- |
| Parsing | CommonMark and GFM; all protected 652 CommonMark / 672 GFM examples | [GFM](Docs/README.md#gfm) |
| Optional syntax | Selected front matter, footnotes, alerts, callouts and opaque TeX | [Extensions](Docs/README.md#optional-syntax) |
| HTML | Safe defaults, renderer hooks and progressive structural output | [HTML](Docs/README.md#safe-html-and-hooks) |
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

### Parser comparison — Apple M2

In this recorded setup, GMSetzer parses about **11× as fast as swift-markdown**;
the **cmark-gfm C core remains faster**.

| Input | GMSetzer CommonMark | cmark-gfm C core | swift-markdown |
| --- | ---: | ---: | ---: |
| 100 KB | **2.13 ms** | 1.68 ms | 24.41 ms |
| 1 MB | **23.13 ms** | 18.76 ms | 249.82 ms |

**Historical snapshot: 22 November 2026**, Apple M2 / macOS 27.0.1 /
Swift 6.4.2, Release, GMSetzer source `f2e0a0e`. Median parse times for the
same `mixed-v1` inputs (100,284 / 1,000,100 UTF-8 bytes), including parser/tree
construction and teardown, excluding HTML. GMSetzer and C retain source positions;
GMSetzer syntax tokens are off. `swift-markdown` has different default options
and includes its Swift tree, so this is a contextual comparison. These are
**not final 1.1 timings**. See [conditions, raw results and control checks](Docs/Performance/1.1.0.md#historical-m7-comparison-on-apple-m2).

### Latest parser snapshot — Linux

Latest normal Release parser snapshot: **21 December / Linux x86_64 /
i5-6600K / Swift 6.4.3**, source `0aa3109`, `mixed-v1` input. Source positions
are on; optional syntax tokens are off.

| Input | CommonMark | GFM |
| --- | ---: | ---: |
| 100 KB (100,284 bytes) | 2.72 ms | 3.63 ms |
| 1 MB (1,000,100 bytes) | 30.13 ms | 43.22 ms |

Medians across three independent processes per case, including parser/tree
construction, validation and teardown. These predate the final tag; HTML,
indexes and linting are outside the table. **The final public synchronous lint
service is not freshly timed, and performance targets are not all met.**
Private four-worker results have their own scope in the
[full timing summary](Docs/Performance/1.1.0.md). The Linux rows and the older
Apple-M2 comparison use different hosts and sources; do not combine their timings.

## Limits and safety

- The library operates on supplied bytes and snapshots; it never discovers
  files, fetches network resources or executes builds.
- Raw HTML is escaped by default, comments omitted and dangerous URL schemes
  neutralised. Raw-HTML opt-ins and hook output are caller trust boundaries.
- Large native prose can reach finding/work limits, including the documented
  5-MB boundary. Check completeness and skipped-rule reasons; fixes stay advisory.
- Public 1.1 analysis is synchronous. Internal async/four-worker experiments
  remain outside the supported API and default path.

### Progressive HTML

Progressive structural output follows a complete parse. Giant blocks, raw HTML
or ordered hooks can require whole-document fallback; input streaming and
bounded peak memory are not promised. See [progressive HTML](Docs/README.md#progressive-html)
and the [release decision](Docs/Plans/release-1.1-readiness.md).

## Documentation

[Package guide](Docs/README.md) · [1.1 release notes](Docs/Releases/1.1.0.md) ·
[Release checks](Docs/Validation/Release/1.1.0.md) · [Development and roadmap](Docs/Development.md)

### Planned: tools for AI agents — 1.2

Section reading, structure-aware chunking, versioned JSON output, lint presets
for model-written Markdown and a separate `mdsetzer` command-line project are
planned after linting. See the [1.2 plan](Docs/Development.md#12--tools-for-ai-agents-and-automation).

## Development

```sh
swift test
swift test --package-path Tools/SetzerTools
```

Reference tools and benchmarks live in the separate `Tools/` package. Follow
[Contributing](CONTRIBUTING.md) and the [measurement instructions](Docs/Development.md#performance-measurements)
for applicable authorization before full benchmarks or long test runs. All six
DocC catalogs and the frozen API guard use the repository's Swift maintenance tools.

## Licence

[MIT](LICENSE) · [Third-party notices and fixture licences](NOTICE)

Specification examples are CC-BY-SA 4.0 test data. Raw execution logs and
measurements stay outside Git; the [archive index](Docs/Validation/archive-index.json)
identifies retained historical evidence.
