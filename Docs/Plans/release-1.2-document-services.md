# GMSetzer 1.2 — portable document services

**Status: completed and published as [1.2.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.2.0).** All four service
packages merged via PR #96 (`0cf761e`), release preparation via PR #98 (`051b520`).
The immutable tag targets `9cd541449527af17720237d28c733f2f258e5f3e` after full main and tagged qualification.
See [public contracts](../DocumentServices.md) and the
[release record](../Validation/Release/1.2.0.md). The previous 1.1.0 tag remains
unchanged at `1a9c3697663a9c71aaeefa0ee63ca9ded2b21004`.

## Goal and delivery order

Make existing Markdown facts reusable through public, consumer-neutral APIs,
so callers share section semantics, text/metric definitions, structured queries
and protected source partitions. Preserve the existing parser, renderer, lint
and fix contracts. Reuse internal services after reviewing their suitability;
private lint behavior is not automatically an extraction contract.

| Order | Work package | Deliverable | Depends on |
| --- | --- | --- | --- |
| 1 | WP12.1 — sections and shared contracts | Public section ownership/boundaries and original-source selections; establish the common result/provenance/control conventions | Published 1.1; existing document, outline and source indexes |
| 2 | WP12.2 — text projections and metrics | Public source-mapped text projections and policy-defined document/section/subtree metrics | WP12.1 ownership/control contracts |
| 3 | WP12.3 — traversal and typed queries | Public source-ordered traversal and typed block/link/image/task/table projections | WP12.1 provenance and WP12.2 projection rules |
| 4 | WP12.4 — protected source partitions | Structural boundaries and deterministic byte partitions without silently splitting protected content | WP12.1–3 |
| Gate | WP12.R — release qualification | Integrated 1.2 API/DocC/spec/platform/independent-consumer acceptance and release preparation | All four packages accepted |

Owner direction, 22 December: complete WP12 as one reviewable feature branch
and present one PR after integrated acceptance, retaining focused implementation
commits and documentation. This supersedes the earlier per-package PR schedule.
The owner merges. The task branch stays active in
the normal checkout until merge; preserve unrelated work. Complete branch
cleanup and documentation reconciliation after each confirmed merge. Tagging,
publication, long tests and benchmarks follow existing authorization rules;
planning 1.2 does not authorize its release publication.

## Architecture and shared contract, established in WP12.1

- Operate on an immutable caller-owned `Document` and its original bytes. Parse
  once; construct indexes/projections on demand. No mutable global cache or
  dependency on a consumer checkout, session, filesystem or process.
- Keep section/tree/source/partition services alongside `DocumentIndex` in
  `SetzerSyntax`; keep analysis metrics in `SetzerAnalysis`. Factor reusable
  projection primitives below analysis where needed. Never introduce a
  `SetzerSyntax` dependency on `SetzerAnalysis` or expose private lint caches.
  The existing umbrella re-exports these modules; no new target is required.
- Establish concrete typed results for source selections, projections, issues,
  completeness and limits before independently designing the four APIs. Reuse
  existing public coordinate types. Names in implementation proposals remain
  provisional until API review; avoid a universal untyped property dictionary.
- Every selection belongs to exactly one document snapshot. Specify ownership
  validation before accepting a selection in another call; bare integer ranges
  do not prove source identity. Expose opaque snapshot-local handles or explicit
  owner-bound selections rather than stable internal storage indices.
- Ranges are original UTF-8 bytes, zero-based and half-open. Preserve BOM, CRLF,
  malformed UTF-8 and Unicode spelling. Use `SourceIndex` for physical/scalar
  and UTF-16 conversions; never infer original offsets from decoded text.
- Distinguish contiguous source, ordered source segments and generated text.
  Define exclusion/reordering/overlap explicitly. A concatenated extraction
  may be exact bytes without being independently equivalent Markdown.
- Define compatible opt-in limits for visited nodes, source/projection bytes
  and produced entries, plus cancellation. Check before allocating large
  results. Distinguish complete, cancelled, limited and unsupported work;
  include reasons and processed/unprocessed coverage. A caller-requested early
  stop is different from an unexpected resource-limit stop.
- Preserve 1.x source compatibility: additive declarations and extensible
  identifiers; do not add cases to existing closed public enums or change safe
  defaults. No runtime package dependencies or Foundation in library targets.

## WP12.1 — public sections and source selections

Review `MetricSectionFacts` and `DocumentIndex.outline()` together. The former
supports lint scope/presence queries; it must not simply become public with an
assumption that its global heading spans are safe extraction/edit boundaries.

Deliver public section relationships, heading/body bounds and child ownership,
with selections for heading plus body, body only, and with/without descendant
sections. Define document preamble and trailing-byte ownership explicitly.

Before implementation, freeze a truth table for:

- Empty/heading-free documents, preamble, trailing whitespace and a final line
  terminator; sections must not lose otherwise unowned source bytes.
- ATX/Setext, skipped levels, duplicates and headings with inline content.
- Nested quotes/lists and sibling containers, including headings whose global
  outline hierarchy crosses a container boundary. Specify semantic ownership
  independently of the global outline; report unsupported extraction shapes.
- Original container prefixes, discontinuous segments and reference definitions.
  Never describe an enclosing byte span as an independent edit-safe section.
- BOM, CRLF, malformed UTF-8, emoji and combining sequences; parser diagnostics
  and incomplete trees retain explicit completeness.

**Acceptance:** independent expected-byte fixtures and source coverage checks,
including a nested-container case that would leak unrelated bytes under naive
heading-to-heading slicing; parent/child consistency and cross-snapshot misuse
rejection; cancellation/limits; macOS/Linux Debug/Release and protected corpora.
Publish a compiling public-API example without CLI selector syntax or JSON.

**Consumer handoff:** enables CLI read-only sections. Heading text/path/index/ID
selectors, ambiguity messages, breadcrumbs and stale-file write checks remain
consumer responsibilities. Source-splice writes still need their separate edit
contract; a section read API does not authorize or certify editing.

## WP12.2 — source-mapped text and public metrics

Review existing `MetricFacts`, `MetricText`, bounded heading text and plain-text
queries. Reuse qualified behavior after documenting policies; preserve current
lint outputs/defaults and prove equivalence when factoring shared helpers.

Provide explicit projection policies for document, section and subtree scopes.
Define inclusion of heading text, code spans/blocks, image labels, link text,
HTML, metadata and unknown/custom nodes, as well as inserted whitespace and
line breaks. Map decoded units/runs back to original source segments and mark
synthetic separators. Repeated projections must have deterministic output.

Expose words/scalars and other selected metrics as typed results with their
counting-policy identity. Define Unicode word boundaries and scope exclusions;
source bytes, Unicode scalars, grapheme clusters and prose characters are
separate concepts. Reading time uses an explicit caller-supplied rate and is
labelled an estimate. Reuse current lint counting policy where appropriate;
never silently change existing rule semantics for a more convenient CLI count.
Tokenizer/model integrations remain outside the core. Any byte-derived token
estimate must be labelled as such and cannot certify a model-token limit.

**Acceptance:** exact projection/provenance fixtures for entities, escapes,
soft/hard breaks, image labels, code, HTML, containers and malformed UTF-8;
independent count oracles for the documented policies; same-policy agreement
between lint and public metrics; limits/cancellation and both platforms.
Do not advertise semantic plain text as guaranteed browser-visible text.

## WP12.3 — public traversal and typed queries

Add source-ordered document/subtree traversal with explicit enter/leave or
visitor semantics, subtree skipping and caller-requested early stop. Traversal
follows public tree relationships, regardless of flat storage order. Define
custom-node treatment and retain source ownership throughout.

Provide small typed projections for blocks, links, images, tasks and tables:
semantic fields such as link destination/title, task state and table alignment,
plus original ranges/segments and snapshot-local relationships. Distinguish
source spelling from decoded values. Reuse WP12.2 text policy instead of
creating another title/label/plain-text interpretation.

This is the shared data model for consumers' structured output. Specify field
meaning, optionality, ordering, extension handling and future additive evolution
in the Swift contract. Internal AST storage layout is not a serialization
format. JSON/JSONL envelopes/schema versions, SARIF and MCP remain in adapters;
no JSON or server dependency enters the core. Consumer examples should show
how to project these types into a chosen JSON contract without serializing
private nodes. A generic full-tree JSON dump is not required for 1.2.

**Acceptance:** own expected projections/order for built-ins and custom nodes,
subtree boundaries, skipping/early stop, empty nodes and source/decoded value
pairs. A deliberately non-storage-ordered valid tree guards traversal order.
Compile independent consumers using only public APIs; retain macOS/Linux,
limits and cancellation coverage.

## WP12.4 — protected block boundaries and partitions

Expose structural partition candidates and deterministic original-byte
partitions, preserving section context and treating code blocks, tables and
list items as protected units. Define nested protection/ownership and a
caller-supplied byte budget. An oversized indivisible unit is returned with
explicit oversize status; it is never silently cut or discarded.

The base partition is ordered, non-overlapping and accounts for every source
byte exactly once, including preamble, blank lines, prefixes, BOM and trailing
bytes. Overlapping context and synthetic headings are separate metadata, not
part of that accounting. Reassembly of base ranges must reproduce original
bytes exactly. Refuse shapes that cannot satisfy the declared contract.

Tokenization, final prompt-budget calculation, relevance ranking, multi-file
selection, model profiles and overlap presentation stay with consumers. The
library supplies source boundaries and ownership rather than a model-specific
context packer. Reuse existing section/query results within an invocation.

**Acceptance:** exact/no-fit/oversize and deterministic tie cases, nested
containers, giant protected blocks and empty/Unicode/malformed-byte sources;
byte-for-byte round trip and no overlap/gap invariants; no silent protected
split; limits/cancellation; macOS/Linux and public consumer examples.

## WP12.R — integrated release acceptance

Require all four packages, documentation and reviewed additive APIs on main.
Run the protected 652 CommonMark and 672 GFM IDs with no compensating regressions;
Debug/Release suites on macOS/Linux; six warnings-as-errors DocC catalogs and
the frozen 1.0 API guard plus compatibility with the published 1.1 surface.
Exercise source-only independent consumers and the declared Apple-target build
matrix using the existing release workflow. Record actual tools/architectures
and distinguish builds from minimum-OS/device runtime proof.

New-service fixtures must exercise completeness, cancellation and limit refusal
as well as success. Keep old lint/fix/HTML golden behavior intact. Any measured
performance work needs its own fixed input/source/command record and existing
approval; a full benchmark campaign is not implicit in this plan. The 1.1
performance exception is historical and does not qualify new 1.2 services.

Prepare versioned notes, runtime identity and exact merged-source qualification
only after the four packages are accepted. Consumers then adopt a tested tag;
no sibling checkout is a shipping dependency strategy. Publication of 1.2
requires separate owner authorization under the normal release checklist.

## Exclusions and next action

No additional authoring syntax, Markdown writer/tree mutation, HTML input,
input streaming, incremental parsing, production parallel-lint integration
or new optimization campaign is included. Additional lint rules require a
separate demonstrated gap; agent presets and terminal commands live outside
this library. The library version and CLI milestones remain independent.

**Completed:** WP12.1–4 and WP12.R, including exact merged-main qualification,
immutable tagging and owner-authorized publication. Consumers can now adopt the
tested 1.2.0 tag and implement their own selectors, structured output and CLI
adapters. The library version and CLI milestones remain independent.

**Subsequent planning, 23 December 2026:** the [1.3 plan](release-1.3-markdown-writer.md)
now prioritizes the public Markdown writer and HTML input. Additional syntax and
general transformations move to 1.4 or later; the completed 1.2 scope is unchanged.
