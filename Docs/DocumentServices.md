# Read-only document services (WP12, 1.2)

These additive services merged into main via [PR #96](https://github.com/kerker00/GMSetzer/pull/96)
at `0cf761e` and are available in the published 1.2.0 tag. They use the six existing library modules, no Foundation or runtime
packages. Parse once and retain an immutable `DocumentServices` view. Existing
parser/HTML/lint/fix defaults remain unchanged. Release-preparation PR #98
merged runtime/provider identity 1.2.0 into main; these APIs are preserved in
published 1.3.0. See the original [1.2 release record](Validation/Release/1.2.0.md)
and current [1.3 release record](Validation/Release/1.3.0.md).

```swift
import GMSetzer

let document = MarkdownParser(profile: .gfm).parse("# Start\n\nRead [guide](guide.md).\n")
let services = DocumentServices(document)
let sections = services.sections()
if sections.isComplete, let first = sections.value?.sections.first {
    let body = services.source(of: first, includeHeading: false)
    if body.isComplete, let selection = body.value {
        let original = services.bytes(in: selection) // original bytes, not rewritten Markdown
        let prose = services.text(in: selection, policy: .prose)
        if prose.isComplete, let projection = prose.value {
            let metrics = DocumentMetrics.measure(projection, wordsPerMinute: 200)
            // Inspect metrics.isComplete/status/issues before using its value.
        }
        // Inspect original.isComplete/status/issues before using its value.
    }
}
```

## Ownership, results and limits

`DocumentServices` owns a value snapshot and an opaque view identity. Its copies
share that identity. A new view, even over identical bytes/the same `Document`,
has a different identity. `DocumentNodeHandle` and `DocumentSelection` have no
public constructors; cross-view inputs are refused as `invalidSelection`.
Handles are process-local references, not persistent/export IDs, capabilities
or source-edit preconditions. Hash values are never a serialization contract.

Selections contain ordered non-overlapping original UTF-8 ranges. `wholeSource`
includes BOM, CRLF, malformed bytes and trailing whitespace. `source(of: node)`
returns that node's syntax span: container prefixes can be outside it. Raw byte
extraction neither decodes nor promises independently equivalent Markdown.
Use `SourceIndex` for physical/scalar/UTF-16 conversions.

Every operation returns `DocumentServiceResult<Value>` with `value`, extensible
`status`, coded `issues`, actual charged `progress` and `coverage`:

| Status | Value and meaning |
| --- | --- |
| `complete` | Request completed under its stated inclusion/skip policy |
| `incompleteParse` | Fallback value available, but the original document has parser diagnostics |
| `limited` / `cancelled` | No partial value is published; request must not be treated as complete |
| `invalidSelection` | Foreign view ownership refused |
| `unsupported` | Unsupported container selection, invalid budget/rate/action or invalid source boundary |
| `stopped` | Walk summary available; caller explicitly requested early stop |

`coverage.requested` is set after source/ownership admission. `completed` is
present only for a complete operation and names the scope of that request, not
a claim that every byte/custom payload was semantically analyzed. A complete
walk with an explicitly skipped subtree or an opaque-content query remains
complete under that policy. Stops, limits and parser diagnostics certify no
completed selection. Progress counters do not imply source-byte coverage.

Default limits per call: 256 MiB admitted source, 1,000,000 node visits,
100,000 allocated/emitted entries, 1 MiB copied/produced text or payload bytes,
4,000,000 logical work units. Inputs to the control initializer must be
nonnegative (programmer precondition). Entries include intermediate text runs,
table records and metric scalar units; node visits include repeated projections.
Metadata-only partitions do not copy source bytes. Work units are not measured
CPU instructions or a wall-clock deadline. Cancellation is checked before work
and at bounded checkpoints; synchronous caller callbacks are trusted code.
Metric counting's bounded native pass checks cancellation before and after it.

Stable issue families include `limit.sourceBytes`, `limit.visitedNodes`,
`limit.entries`, `limit.outputBytes`, `limit.work`, `cancelled`,
`selection.foreignOwner` and `parse.incomplete`. Original detailed parser
findings stay on the supplied `Document.diagnostics`.

## Sections

`sections()` lists all headings in linked source order. Each section carries
its opaque heading/container handles, semantic title/level, heading source,
container-scoped `parentHeading`, optional root `range`, `bodyRange` and
`directBodyRange`. Parent hierarchy uses heading levels within the immediate
structural container. Skipped levels introduce no nodes; duplicates stay distinct.
This deliberately differs from the older global outline hierarchy, which can
cross container boundaries. Neither existing outline behavior nor lint's private
section semantics changes.

Top-level headings define contiguous root sections. A section ends at the next
root heading of equal/lower level or EOF; its direct body stops at the next root
heading of any level. Heading syntax includes the parser's original terminator
and Setext underline. Whitespace/reference definitions remain in the containing
body. `preamble` owns every byte before the first root heading, including BOM;
without root headings it owns the whole source. Preamble plus root sections
without parents reproduces the source exactly.

Headings inside quotes, lists and custom containers are visible but have nil
extraction ranges. `source(of: section)` refuses them with
`section.containerUnsupported`; they cannot terminate a root section or capture
unrelated container bytes. Their bytes remain inside the enclosing root section
or preamble. A later additive segmented-container extraction contract can extend
this refusal boundary. WP12 does not pretend a heading-to-heading span is an
independent container section. Node/heading source spans remain readable as raw
syntax without that semantic extraction promise.

`source(of: section, includeHeading:includeSubsections:)` supports heading plus
body, body only, and omission of child sections for supported root sections.
Empty bodies are legitimate zero-length ranges. No source-splice/write safety
is implied. Selectors, ambiguity reporting, breadcrumbs and stale-file checks
belong to consumers.

## Text projections and metrics

`text(in:policy:)` projects an admitted source selection; `text(of:policy:)`
projects one subtree. `DocumentTextPolicy.semantic` includes headings, inline
code, image labels and autolinks; code blocks are opt-in. `.prose` excludes
inline/block code, image labels and source links not beginning with `[`.
Headings can be excluded independently. Raw HTML, definitions and custom payloads
are opaque and never decoded as visible browser content. Literal text inside
HTML inline tags follows the actual text children. Metadata remains opaque.

A synthetic LF separates paragraph/heading/table-cell blocks; included code
blocks receive a block separator while retaining their literal terminators.
Soft/hard breaks become a mapped space. Excluded inline material creates a
synthetic space when needed to prevent adjacent words joining. Existing spaces
are not normalized or trimmed. Empty/excluded trailing material does not
publish a pending separator. These are semantic projections, not renderer output.

A projection contains its explicit policy, original source scope, parser-quality
flag, ordered `DocumentTextRun` values and concatenated `text`. An exact run's
source ranges concatenate to exactly its text UTF-8. Changed entities, escapes,
code normalization and malformed-byte decoding use conservative whole-leaf
source segments: the API does not claim per-character edit-safe positions in
those runs. Generated separators have no source ranges. A selection cutting
only part of a semantic leaf is refused as `text.partialLeaf`.

`DocumentMetrics.measure` counts one explicit projection with the existing
native lint word/sentence counter (`gmsetzer.metric-words.v1`). Word scalars are
Unicode letters/numbers/marks and underscore; straight/curly apostrophes join
word scalars internally. Sentence punctuation includes `. ! ? 。 ！ ？`; a dot
between decimal digits does not end a sentence. It reports words, scalars,
Swift grapheme clusters, sentence estimates and estimated reading seconds at
an explicit positive words-per-minute input. Invalid rates use
`metrics.invalidRate`. Parse incompleteness propagates from the projection.

Unicode properties and grapheme clustering use the selected Swift toolchain’s
Unicode tables. Counts describe projected text, including its declared headings/separators,
not Markdown source spelling. Existing lint projections/default exclusions and
per-rule scopes are unchanged; a paragraph fixture with matching exclusions
proves native word/sentence agreement. Scalar/grapheme counts describe the
actual public projection and its separators, not private lint barrier spelling. Tokenizers, model budgets and linguistic/browser visibility claims
are outside this API.

## Traversal and typed queries

`walk(from:control:_:)` emits entry and leave events using validated linked
relationships; flat node storage order is irrelevant. Depth and parent are
relative to the requested subtree. `descend`, `skipChildren` (entry only) and
`stop` are the documented decisions; unknown decisions use `walk.invalidAction`.
Skipping still emits the leave event. Stop/cancellation can interrupt the event
sequence; no balancing events are fabricated after interruption.

`blocks`, `links`, `images`, `tasks` and `tables` accept an optional owned subtree.
Results retain opaque handles/source selections and semantic fields, not private
node arrays. Links/images carry decoded destination/title and shared semantic
label projections. Tasks carry checked state and content. Tables carry column
alignment, header/body rows, cell source selections and cell projections.
Blocks carry structural kind/depth/parent, optional heading level and optional
code info/literal. Custom blocks are listed but opaque by default;
`blocks(includeCustomContent: true)` explicitly visits their children. Other
queries/text projections keep custom content opaque. Walk visits actual custom
children unless the caller skips them.

Consumers define their own JSON schema/envelope and IDs. For example, an adapter
may map a `DocumentLink` to `{destination, label, ranges}` using its public fields;
encode each `SourceRange` as `{startByte, endByte}`. Check result completion first.
No raw storage index, synthesized Codable layout or `Hashable` output is part
of that adapter contract. JSON encoders, transport framing and schema versions
remain outside library targets.

An adapter can use its platform JSON encoder without adding it to library targets.
For example, given the `services` view above (this is an illustrative consumer
schema, not a library or CLI wire-format promise):

```swift
import Foundation // consumer only; never needed by the library

struct RangeJSON: Encodable {
    let startByte: Int
    let endByte: Int
    init(_ range: SourceRange) {
        startByte = range.lowerBound; endByte = range.upperBound
    }
}
struct LinkJSON: Encodable {
    let destination: String
    let label: String
    let ranges: [RangeJSON]
    init(_ link: DocumentLink) {
        destination = link.destination; label = link.label.text
        ranges = link.source.ranges.map(RangeJSON.init)
    }
}
struct LinksJSON: Encodable {
    let schemaVersion = 1 // this adapter's format, independent of library version
    let links: [LinkJSON]
}
let queriedLinks = services.links()
if queriedLinks.isComplete, let links = queriedLinks.value {
    let json = try JSONEncoder().encode(LinksJSON(links: links.map(LinkJSON.init)))
    // Deliver json through the consumer's own output adapter.
}
```

## Exact source partitions

`partitions(maximumBytes:)` greedily packs root blocks and inter-block gaps in
source order. Maximum bytes must be positive (`partition.invalidBudget`). Root
containers are atomic, conservatively protecting every nested list item, code
block and table. WP12 does not yet split a large list/quote between its children;
the whole container is reported oversized when necessary. Indivisible oversized
blocks/gaps remain intact with `isOversized = true`. No input bytes are discarded.

Each part contains one contiguous original selection. Parts never overlap or
leave gaps and concatenate byte-for-byte to the source, including BOM, blank
lines and final bytes. Empty source has zero parts. Arbitrary caller-built trees
with root blocks cutting scalar/CRLF boundaries are refused as
`partition.invalidBoundary`. `headingContext` is the active root heading ancestry
before the partition starts; it contributes no generated text/source bytes.

Partition metadata is bounded by node/entry/work limits; copying bytes is a
separate bounded call. Context overlap, synthetic breadcrumbs, token counts,
relevance ranking, final prompt budgets and multi-file packing remain consumer
policies. These are source partitions, not a model-specific context packer.

## Acceptance and CI execution budget

Local macOS arm64 / Swift 6.4.2 and PowerG5 Linux x86_64 / Swift 6.4.3 pass
687 tests in both Debug and Release, including all protected corpus IDs.
The local six-catalog DocC build and frozen API check pass at 1,711 declarations;
all 145 published 1.1 Swift source files remain byte-identical.

Initial minimum-Swift CI51080879698 qualifies Linux, DocC/API and the macOS
Debug/Release library/tool suites. Its macOS independent-consumer step hits the
existing 20-minute overall job limit; no failing test assertion precedes it.
The test-job budget is raised to 30 minutes for cold library and isolated
consumer builds. Test commands, compiler/runner matrix, API/spec baselines and
runtime code are unchanged. The final acceptance record distinguishes this
cancelled attempt from the retry; cancellation is not a consumer pass.

The timeout-corrected [CI51086187039](https://github.com/kerker00/GMSetzer/actions/runs/51086187039)
at `d4ebdf3` passes all three executed jobs: macOS/Linux Swift 6.2 Debug/Release
687-test suites, 116 tool tests per OS, eight independent public-HTTPS API groups
per OS/mode, and six DocC/API catalogs (1,711 declarations). The seven Apple SDK
variants pass separately in the original run at source-equivalent `6627747`;
that run retains its cancelled overall status. Original and retry logs are
readback-verified archives; details and hashes are in the
[WP12 acceptance record](Validation/DevelopmentHistory.md#wp12--portable-document-services-feature-branch).
These results qualify the reviewed implementation. Merge `0cf761e` has the
same tree as final reviewed head `37b6e40`; no new test run is inferred from
merging or documentation reconciliation. Final merged-main qualification,
tagged checks and actual 1.2 publication are recorded separately in the
[release record](Validation/Release/1.2.0.md).
