# GMSetzer package guide

Development 1.7 selects source commands, lists, tables and TOC in one release.
Merged [PR #123](https://github.com/kerker00/GMSetzer/pull/123) adds
[snapshot-bound heading/task plans](SourceEditing.md);
merged [PR #124](https://github.com/kerker00/GMSetzer/pull/124) adds
[validated inline formatting](SourceEditing.md#inline-formatting-r2).
R3 [list commands](ListEditing.md) merged in
[PR #125](https://github.com/kerker00/GMSetzer/pull/125). Keyboard-review fixes
merged in [PR #126](https://github.com/kerker00/GMSetzer/pull/126). Complete Debug/Release suites pass on Mac and Linux
x86_64/ARM64; the original R3 evidence was not reused to qualify the correction.
R4 [native table commands](TableEditing.md) are qualified in
[PR #127](https://github.com/kerker00/GMSetzer/pull/127), pending owner review/merge.
TOC and final acceptance are open. Published 1.6.0 below
remains the stable consumer baseline.

GMSetzer 1.6.0 is the published stable source-only release, including native
editing APIs, portable filename policy and footnote facts. See
[release notes](Releases/1.6.0.md) and the
[exact-source release record](Validation/Release/1.6.0.md).

Checked core reference/file-link rename carries an explicitly
selected footnote parser profile into its strict comparison writer. Mixed
documents retain footnote binding and definition-body links; unknown custom
syntax continues to refuse. This does not enable footnotes in default grammars.

`Footnotes.occurrences(in:control:)` in 1.6 provides native
normalized keys, exact label components and first-definition source ranges.
It requires complete parsing with syntax details and returns no partial results
after a limit, cancellation or unsupported source spelling. Ordinary CommonMark
and GFM parsing remain unchanged; footnotes are opt-in. See the
[footnote fact contract](Plans/footnote-navigation-facts.md).

Filename checking in 1.6 supports `file-name-characters` option
`portable: true`, alongside the existing `unicode` option. It rejects documented
reserved device names, forbidden characters and trailing periods/spaces in every
logical document-path component. Defaults are unchanged; no file is renamed.
See [portable filename policy](Plans/portable-file-names.md).

With `portable` absent or false, the effective filename policy retains its
pre-option configuration identity. Metadata still includes the false default.
True and meaningful ordered false overrides remain distinguishable; this
compatibility rule does not remove other options from configuration identities.

The [native editing API qualification](Validation/NativeEditorAPIs.md) records
the tests, DocC/API checks, review correction, completed PR merges and publication
gates at their historical checkpoint. The APIs below are published in 1.6.0;
its final-main, tagged-consumer and archive evidence is in the release record.

Changed workspace selected-fix candidates require refreshed caller navigation
source/line locations; document-wide locations remain valid. See
[workspace-aware selected fixes](Plans/workspace-selected-fixes.md).

Checked selected fixes can use a complete supplied workspace while
preserving configured rules and captured context; see
[workspace-aware selected fixes](Plans/workspace-selected-fixes.md). Published in 1.6.0.

`MarkdownDestinationCompletion` provides complete/still-open native
destination contexts and protected source spelling; see
[completion context](Plans/destination-completion-context.md). Published in 1.6.0.

`MarkdownFileLinkRename.prepare` maintains parsed Markdown
destinations through one supplied logical file move, without file I/O; see
[checked file link maintenance](Plans/file-link-rename.md). Published in 1.6.0.

`LintWorkspaceDestination` exposes the checked native logical target
and fragment policy; see [workspace destinations](Plans/workspace-destination-facts.md).
This additive API is published in 1.6.0.

Reference rename prepares reviewed exact-byte edits while preserving
visible labels and checking native semantics; see [reference rename](Plans/reference-rename.md).
Published in 1.6.0.

Navigation APIs provide normalized reference occurrences with exact
source segments and located native fragment identifiers; see
[navigation facts](Plans/document-navigation-facts.md). Published in 1.6.0.

`MarkdownLint.applySelected` provides a checked one-round
safe-fix selection without filesystem effects. See the
[contract and qualification limits](Plans/checked-selected-fixes.md); this API
is published in 1.6.0.

This is the current usage and source-contract guide for the library products.
For requirements, architecture, roadmap, validation and publication, read
[Development](Development.md). The [DocC catalog](../Sources/GMSetzer/GMSetzer.docc/GMSetzer.md)
provides task guides and individual symbol references.

- [Installation and quick start](#installation-and-quick-start)
- [Performance and measurement scope](#performance-and-measurement-scope)
- [Source compatibility](#source-compatibility)
- [Tree and source coordinates](#tree-and-source-coordinates)
- [Position and tree queries](#position-and-tree-queries)
- [Syntax tokens](#syntax-tokens)
- [Safe HTML and hooks](#safe-html-and-hooks)
- [Progressive HTML](#progressive-html)
- [GFM](#gfm)
- [Optional syntax](#optional-syntax)
- [Custom extensions](#custom-extensions)
- [Analysis and suggested fixes](#analysis-and-suggested-fixes)
- [Native message catalogue](#native-message-catalogue)

## Read-only document services — 1.2

WP12, merged into main via PR #96, adds owned source selections, public root-section extraction,
source-mapped text/metrics, typed traversal/queries and protected source
partitions. See [the full contracts](DocumentServices.md), including the explicit
container-section refusal, opaque-content policies, completeness and limits.
These APIs are in the published 1.2.0 tag. See [1.2 notes](Releases/1.2.0.md)
and the [release record](Validation/Release/1.2.0.md). Existing examples below
continue to use preserved 1.x APIs.

## Markdown writing and HTML input — 1.3

The new `SetzerMarkdown` product implements CommonMark/GFM writing, generated
trees and HTML-to-tree-to-Markdown conversion, merged via
[PR #99](https://github.com/kerker00/GMSetzer/pull/99) as `d285409`. See
[conversion contracts and examples](MarkdownConversion.md) and the
[delivery plan](Plans/release-1.3-markdown-writer.md). These APIs are in the
published 1.3.0 tag; see the [release record](Validation/Release/1.3.0.md). Structured reports, strict/best-effort modes, HTML fragments
and caller-controlled links/images are included. Published 1.4 adds owned
section/subtree output and explicit writing flags for existing front matter,
footnotes, math, alerts and callouts. See the [1.4 plan](Plans/release-1.4-writer-completeness.md)
and [release record](Validation/Release/1.4.0.md). File handling, `--check`, previews and controlled overwriting
remain consumer responsibilities; OCR/layout recognition remains future adapter work.

<a id="document-transformations--unreleased-15"></a>

## Document transformations — 1.5

GMSetzer 1.5.0 is published with runtime identity 1.5.0. See the
[notes](Releases/1.5.0.md) and [exact-source release record](Validation/Release/1.5.0.md).

WP15.1–2, merged into `main` via PR #103 (`521cba5`), add read-only copy/heading plans,
source-free validated results, exact-view provenance and bounded reports. Heading
shifts and simultaneous mappings target the document, an owned subtree or a
container-scoped section; out-of-range targets refuse. Raw HTML and unknown
custom nodes require explicit retention and opaque payloads stay unchanged.
These APIs ship in 1.5.0. WP15.3–4 and integrated branch acceptance merged
through [PR #106](https://github.com/kerker00/GMSetzer/pull/106) as `24cd13c`.
Typed destination mapping uses keep/replace/refuse and explicit URI scheme
admission. Ordered block, section and document combination closes footnote
dependencies, repairs label
collisions deterministically, and requires explicit metadata selection/omission
for conflicting inputs. Fragments are preserved with a report or explicitly refused;
no inferred heading IDs or resource I/O are added.
PR #105 integrated the architecture corrections from PR #104 into `main`
(`606f3e4`); these also ship in 1.5.0. See [contracts and examples](DocumentTransformations.md).

<a id="standalone-extension-html--unreleased"></a>

## Standalone extension HTML — 1.5

`SetzerExtensionsHTML` supplies `AdmonitionHTML.renderer` and
`FootnotesHTMLRenderer` without linking `SetzerAnalysis` or `SetzerMarkdown`.
The original module-qualified `GMSetzer` types delegate to those implementations
and remain source-compatible. Import one presentation API or qualify names when
using both. See the [product catalog](../Sources/SetzerExtensionsHTML/SetzerExtensionsHTML.docc/SetzerExtensionsHTML.md)
and [maintenance record](Plans/architecture-maintenance.md).

## Installation and quick start

Requires Swift 6.2+, with declared deployment minimums macOS 15, iOS 18 and
visionOS 2; Linux is supported. The package has no runtime dependencies.
`1.0.0` builds natively on Linux x86_64 and aarch64 (Ubuntu 24.04, CachyOS,
Debian 13 on Raspberry Pi 5); see the [native build record](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/Release/1.0.0.md#native-platform-builds-after-publication-23-november-2026).
GMSetzer `1.0.0` was the first stable source release. This guide describes the
published 1.6 API and preserved 1.x contracts; see [published releases](https://github.com/kerker00/GMSetzer/releases)
for available versions, the [1.6 notes](Releases/1.6.0.md), and the
[release decision](Plans/release-1.1-readiness.md). Public execution is synchronous;
unmet performance targets and partial large-prose reports are documented.
Internal parallel prototypes are not a supported API.
The [release checklist](Development.md#release-checklist) distinguishes tagging
from release publication.
The [1.2 document-services plan](Plans/release-1.2-document-services.md) records
the delivered scope; examples below also retain the existing 1.x contracts.

GMSetzer 1.6.0 is published; depend on the tagged 1.x series:

```swift
.package(url: "https://github.com/kerker00/GMSetzer.git", from: "1.6.0")
```

Select `.product(name: "GMSetzer", package: "GMSetzer")` for the umbrella
product, or depend on individual products listed in the
[module graph](Development.md#architecture). Older previews require their matching
API; `MarkdownHTML` is not part of the 0.6.0 tag.

```swift
import GMSetzer

let parser = MarkdownParser(profile: .gfm, collectSyntaxDetails: true)
let html = try MarkdownHTML.render("# Hello\n\n- [x] Done", parser: parser)
let document = parser.parse("# Hello\n\nText with *emphasis*.")
let outline = DocumentIndex(document).outline()
```

`MarkdownHTML.render` accepts a String or original bytes and validates the
supplied parser configuration before parsing. It composes standard HTML for
selected footnotes, alerts and callouts. Front matter keeps its escaped fallback
unless a caller hook hides it; math stays opaque. The lower-level
`MarkdownParser.parse` and `HTMLRenderer.render` APIs remain available.

## Performance and measurement scope

The [1.1 timing summary](Performance/1.1.0.md) gives the latest normal parser
measurements with exact source/hardware/byte counts and separate experimental
lint timings. The public lint API is synchronous; its final-source latency is
not freshly measured. Private four-worker and historical Apple-M2 numbers
retain their recorded scopes. Check completeness/skipped reasons on large
inputs; correctness/platform/API CI is separate from performance acceptance.

## Source compatibility

### Supported surface

The original six public library products remain supported: `GMSetzer`, `SetzerSyntax`,
`SetzerParser`, `SetzerExtensions`, `SetzerHTML` and `SetzerAnalysis`.
The merged 1.3 implementation adds `SetzerMarkdown`, re-exported by `GMSetzer`, as a seventh
product without altering the existing six source contracts. Unreleased main
adds an eighth product, `SetzerExtensionsHTML`, preserving the original qualified
umbrella declarations through delegation.
`GMSetzer` preserves the five existing lower-level exports and additionally
re-exports `SetzerMarkdown`. None acquires
a runtime dependency, platform UI framework, file/network access or consumer
checkout requirement. Swift 6.2 and the existing declared Apple deployment
minimums (macOS 15, iOS 18, visionOS 2) are the declared 1.0 floor; Linux remains
supported. Actual runtime/minimum-compiler evidence has its own recorded scope.
The [1.1 release record](Validation/Release/1.1.0.md) now records all seven
Apple deployment builds using installed Xcode 26.2 SDKs, plus independent
public-HTTPS clients on macOS ARM and Linux x86_64 in Debug/Release with
Swift 6.2. These are exact-revision/source proofs; exact-version/tag verification
and minimum-OS/device/UI behavior retain their separate scopes. Earlier WP25b/
WP25c receipts remain historical evidence at their original revisions.

The frozen source API inventory is [API/1.0.0.json](API/1.0.0.json). The earlier candidate has identical declarations and is retained in the
[pre-cleanup snapshot](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/API/1.0-candidate.json). Its 611 export records include 610 source-declared public symbols
and one presentation-only `extension Profile` grouping node. Checks normalise
that grouping node while retaining the actual `Profile` type, the GFM member
and declared conformances. The baseline is preserved without source paths or line numbers.
Compiler-synthesised declarations and re-export duplicates are not counted as
new owned declarations. This is the compatibility baseline used by release
and subsequent 1.x CI.

### 1.x policy

- Preserve public source signatures, module/product names, existing
  conformances, documented coordinate/ownership contracts and safe defaults.
- Keep CommonMark and GFM selections explicit. New grammar is opt-in; passing
  an extension implementation alone does not activate it.
- Preserve named built-in extension/rule/token identifiers and the documented
  native-message key/argument catalogue. Default finding text can be corrected
  or translated; consumers identify findings through keys, not English strings.
- Use a major release for source-breaking signature/default changes, removals,
  newly required throwing behaviour, tighter documented preconditions or enum
  changes that invalidate exhaustive client switches.
- Correct parsing/specification and safety bugs in compatible releases, with
  regression tests and release notes. Exact incidental HTML whitespace and
  internal node ordering are not a cross-version serialisation promise.

This is source compatibility, not binary ABI, stable memory layout, persistent
tree schemas, stable hash values, cross-snapshot node IDs or fixed performance.
Public enums are not an invitation to add cases silently in a patch release.

## Tree and source coordinates

### Values and construction

`Document` owns the original `[UInt8]`, an immutable `[Node]` and parse
diagnostics, optional generic `tokens`, plus sparse `customLeafFallbacks` keyed
by custom leaf index. It is
`Sendable`. Root index is always zero; indices belong to
one document snapshot, not to later parses. Consumers own snapshot revisions
and configuration fingerprints outside this module.

`Node.data` is a typed `NodeData` enum. `Node.kind` is derived from it, so a
heading cannot accidentally carry code-block data. `NodeKind` names identify
renderer hooks and custom kinds; they do not replace typed built-in payloads.

| Current payload | Children | Meaning |
| --- | --- | --- |
| `document` | Block nodes | Root covering the entire original input |
| `paragraph` | Inline nodes | A leaf block's inline content |
| `heading(level:)` | Inline nodes | ATX/setext heading, level 1 through 6 |
| `text(String)` | None | Decoded text; source range retains escapes/entities |
| `softBreak` | None | A physical line break between inline content lines |
| `hardBreak` | None | Backslash or two-space line break |
| `code(String)` | None | Normalised inline code literal |
| `emphasis`, `strong` | Inline nodes | Resolved CommonMark delimiter span |
| `link(destination:title:)`, `image(destination:title:)` | Inline nodes | Decoded destination/title and label/alt children |
| `htmlInline(String)` | None | Source HTML with normalised line endings; escaped by default |
| `thematicBreak` | None | Horizontal rule |
| `codeBlock(info:literal:)` | None | Optional fence info and literal code |
| `referenceDefinition` | None | Raw label, destination and optional title; emits no HTML |
| `htmlBlock(HTMLBlock)` | None | CommonMark start/end class and normalised literal; escaped by default |
| `blockQuote` | Block nodes | Quoted blocks, including nested containers |
| `list(ListAttributes)` | List items only | Bullet marker or ordered start/delimiter, plus tightness |
| `listItem` | Block nodes | Item content; its range includes its own marker |
| `taskListItem(checked:)` | Block nodes | GFM task list item; a list item with a checkbox state |
| `table(TableAttributes)` | Table rows only | GFM table; one alignment per column, the first row is the header |
| `tableRow(isHeader:)` | Table cells only | One table line; the delimiter row has no node |
| `tableCell(alignment:)` | Inline nodes | Raw bytes between pipes; text excludes escaping backslashes |
| `strikethrough` | Inline nodes | GFM tilde span |
| `custom(kind:role:attributes:)` | See below | Namespaced extension kind with portable data |

`SyntaxValue` supports strings, integers, booleans, arrays and objects. A custom
inline node can contain inline children; a custom block can contain block or
inline children, with list items allowed only under lists. Extension-specific restrictions are the extension's
responsibility. A built-in leaf cannot have children.

`DocumentBuilder` appends children to existing parents in constant time.
`finish` completes an open node's data/range while retaining its child/sibling
links; incomplete values never escape as a `Document`.
`build()` performs one iterative validation. `Document(source:nodes:)` also
validates externally assembled trees and throws `DocumentError` for invalid
root/ranges, indices, content models, heading levels, list markers/starts, segments, reserved
custom kind names, repeated nodes, overlapping siblings or unreachable nodes.
Fallback entries must refer to existing custom nodes without children;
otherwise validation throws `DocumentError.invalidFallback(node:)`. Builder
`append` accepts an optional `fallbackLiteral`; `finish` replaces it when
supplied and preserves it when omitted. `clearFallback(for:)` explicitly removes it. Built-in-only documents keep the table empty.
Only zero is a document root. Siblings follow non-overlapping source order;
children stay within their parent. Empty ranges are allowed. Custom extension
names should use a namespace such as `example.notice`.

Validation uses direct optional-index checks and a dense visited buffer after
all indices have been checked. It remains iterative and active in release;
there is no unchecked parser-only construction path. Validated construction remains part of performance measurements.


The parser treats a failure of its own builder validation as an implementation
invariant violation. Extension match results are checked before insertion, so
malformed returned ranges or consumption counts do not reach that boundary.

### Source ranges and literals

- All ranges are half-open `[lowerBound, upperBound)` byte offsets into
  `Document.source`. Bounds are immutable, non-negative and ordered.
- Root range includes every byte, including blank lines and final line endings.
- A single UTF-8 BOM at byte zero is ignored for block recognition. It remains
  in `Document.source` and the root range. First-line block/content offsets
  begin after those three bytes, while `SourceLine.physicalRange` retains
  byte zero and indentation columns start at zero after the BOM. Later U+FEFF
  characters and incomplete BOM byte sequences are not stripped.
- Top-level block ranges start at the physical line start (after an initial
  BOM, if present). Nested blocks start
  after enclosing quote/item prefixes, retaining their own indentation/markers.
  Ranges include consumed final line endings and may span ancestor prefixes on
  subsequent lines. Headings include opening and
  closing markers or the setext underline; fenced blocks include their fences.
- Inline text ranges address contributing original bytes. Heading delimiters,
  removed indentation and a heading's closing marker are excluded from its
  text children. Soft breaks cover the original CRLF/CR/LF bytes.
- `sourceSegments` lists ordered, non-overlapping contributing ranges within a
  node. Paragraph/heading segments identify content lines. Code-block segments
  include code line endings, but exclude fences and removed indentation.
  Nodes store zero or one segment inline and only allocate an array for
  several; `sourceSegments` builds the public array view on access.
- A segment is provenance, not a guarantee that slicing it equals the decoded
  literal. Code line endings become LF; a missing final code newline is
  synthesised. A tab partially removed by a container prefix or indentation contributes residual
  virtual spaces, and the corresponding source segment includes that tab byte.
- `parse(bytes:)` preserves malformed UTF-8 exactly in the source array. Literal
  decoding uses Swift UTF-8 replacement decoding and replaces NUL with U+FFFD.
  The `String` entry point feeds its UTF-8 bytes into the same path.

Tabs advance to the next four-column stop for block indentation. Position
conversion uses zero-based UTF-16 offsets and one-based lines/Unicode
scalar columns (a tab counts as one scalar, separately from visual indentation).
Offsets inside a UTF-8 scalar, a replacement-decoding subpart or a CRLF pair
are rejected, so conversions cannot silently round source locations.
`SourceIndex` implements the optional coordinate conversions described below. No source-to-rendered-character map is implied
by these provenance segments.

Example input: `## A\n\none\ntwo\n` (14 bytes).

```text
0 document                 [0, 14)
  1 heading(level: 2)      [0, 5)   segments: [3, 4)
    2 text("A")            [3, 4)
  3 paragraph              [6, 14)  segments: [6, 9), [10, 13)
    4 text("one")          [6, 9)
    5 softBreak            [9, 10)
    6 text("two")          [10, 13)
```

Fenced input: ` ```txt\nx\n```\n` without the leading space (13 bytes).

```text
0 document                               [0, 13)
  1 codeBlock(info: "txt", literal: "x\n") [0, 13)  segments: [7, 9)
```

Reference input: `[a]: /x\n\nA\n` (11 bytes). Definitions remain available to
the inline phase without appearing in HTML.

```text
0 document                                     [0, 11)
  1 referenceDefinition(label: "a", dest: "/x") [0, 8)
  2 paragraph                                  [9, 11)  segments: [9, 10)
    3 text("A")                                [9, 10)
```

These examples are executable contracts in `SyntaxTreeTests`; additional
boundary cases live in `LeafBlockTests`, `ContainerTests` and `ExtensionTests`.

Nested input: `- > Ä\r\n  > B\r\n` (15 bytes). Ancestor prefixes do not enter
the paragraph's content segments, and the soft break retains the original CRLF.

```text
0 document                     [0, 15)
  1 list(bullet: "-", tight)    [0, 15)
    2 listItem                 [0, 15)
      3 blockQuote             [2, 15)
        4 paragraph            [4, 15)  segments: [4, 6), [12, 13)
          5 text("Ä")          [4, 6)
          6 softBreak          [6, 8)
          7 text("B")          [12, 13)
```

### Open containers and limits

The parser matches open quote and item prefixes once per physical line, then
continues its current leaf or opens/closes containers. It does not recursively
strip and reparse substrings. Tabs use absolute four-column stops, and a partly
consumed tab keeps a virtual suffix tied to its original byte.

Only an open paragraph can accept a lazy line with missing prefixes. A new
block at the matched outer level closes unmatched containers. In particular,
`2.` cannot interrupt an existing paragraph at the same level, but can start a
list outside a quote whose prefix is missing. Empty markers follow the same
distinction. Ordered list delimiters and bullet markers determine list grouping.

List tightness tracks blank separation between direct blocks/items. Blank lines
inside quotes or fenced code do not automatically loosen an enclosing list.
The renderer unwraps only direct item paragraphs in tight lists; nested quotes
and loose lists retain their own paragraph tags.

`ParserLimits.maximumContainerDepth` defaults to 128 and accepts 1 through 256.
Quotes, lists and items each consume a slot, so opening a new list requires two
slots. At the limit the remaining syntax is kept as escaped paragraph text and
`nestingLimitExceeded` is reported. The parser, validator and renderer are
iterative for built-ins; custom child parsing uses bounded recursive calls over
projected views, counting custom and built-in containers against the same limit.
No release performance target is established by correctness tests alone.

## Position and tree queries

`SourceIndex(document)` (or `SourceIndex(bytes)` before parsing) owns the exact
original byte snapshot; the bytes are not exposed. It converts
UTF-8 byte offsets, zero-based UTF-16 code-unit offsets/ranges, and one-based
physical lines/Unicode-scalar columns, and answers `lineCount` and
`utf8Offset(ofLine:)`. Tabs count as one scalar, combining scalars separately.
Columns are not UTF-16 columns as used by LSP or TextKit; such APIs use the
UTF-16 offsets and ranges. A BOM and NUL each contribute one UTF-16 unit; malformed
UTF-8 uses Unicode maximal-subpart replacement decoding. No normalization of
the stored bytes occurs. CRLF advances two UTF-16 units and one physical line.
Its interior, surrogate halves, scalar interiors and invalid-subpart interiors
are rejected with `nil`. Empty and EOF ranges are valid boundaries.

Checkpoints occur at line starts and about every 128 bytes, stored as 16-byte
`Int32` records (native width beyond 2 GiB). Construction skips ASCII runs
without CR/LF eight bytes at a time. The opt-in index uses O(bytes/128 + lines)
memory and bounded decoding after binary search, including on very long lines.
It is not constructed by the parser.

`DocumentIndex` stores parents and source-order children in a compressed
sparse row layout: three flat `Int32` tables (native width for larger trees),
built in two passes without per-node allocation. `ancestors(of:)` is a lazy
sequence. It adds `node(atUTF8Offset:affinity:)`.
A constant-size UTF-8 boundary check avoids constructing a position index.
Downstream uses `[start,end)`, upstream `(start,end]`; zero-length nodes never
capture a caret. Downstream EOF and upstream BOF return the root. Sibling search
is binary followed by boundary/empty-node handling. `outline()` visits block
containers in source order once, never descending into paragraph or heading
inlines except to build titles, and returns node/range/level/plain title and the
nearest preceding lower-level heading. The outline is global: headings inside
quotes, list items and custom block containers are included, and the parent
heading can lie outside the heading's container. Plain titles include text, code and image labels, omitting
raw HTML and unknown custom content. Node identities belong to this snapshot.

## Syntax tokens

`collectSyntaxDetails: true` records optional original-byte `(role, range, owner)`
values in `Document.tokens`; `nil` means collection off, `[]` means collected
with no tokens. Tokens can overlap, include empty insertion ranges and remain
in emission order, rather than a global source sort. Owners are local to the
returned snapshot. Public construction validates every owner and range.

Emphasis/code delimiters, escapes/entities, hard breaks, link/reference parts,
raw HTML and fences retain their exact spelling. Disjoint projections produce
separate tokens; contiguous pieces coalesce. Semantic bounds and lexical marker
ranges are distinct. `referenceSyntax(for:)` provides a linear on-demand scan of
reference tokens; avoid calling it once per node on large trees.

### Contract

`MarkdownParser(collectSyntaxDetails: true)` records these additional roles in
`Document.tokens`. They use original, half-open UTF-8 byte ranges, like all
other `SyntaxToken` values. Consumers map them through `SourceIndex` when
they need UTF-16 editor ranges.

| Role | Source spelling | Owner before consumer transforms |
| --- | --- | --- |
| `core.blockQuote.marker` | Exactly one explicit `>` byte; no indentation, optional padding or line ending | The quote whose prefix was matched or opened on that physical line |
| `core.list.marker` | One `-`, `+` or `*`, or every original ordered-list digit plus its `.` / `)` delimiter | The individual `listItem` or GFM `taskListItem`, not the enclosing list |

There is one quote token for each explicitly consumed quote prefix, including
prefixed blank lines and multiple nested prefixes on the same physical line.
Lazy continuation lines without `>` do not receive a synthetic token. List
markers occur on each item's opening line; continuation indentation is not a
list marker. An empty item's existing marker is still syntax. Original digit
spelling is retained, including leading zeros; the list's semantic integer
start value is not used to reconstruct it.

Tabs, partial-tab virtual spaces and enclosing prefixes do not enlarge the
marker. Leading BOM bytes and CRLF remain part of the original snapshot and
offsets, but are not marker bytes. Recognition still follows the selected
rules, precedence and depth limits. Disabled rules, overflow literal fallback,
escaped text, indented/fenced code content, thematic breaks and setext
underlines do not acquire false list/quote roles. An explicit parent quote
prefix around fenced code is still a quote marker.

GFM checkboxes keep their separate `gfm.tasklist.marker` role. A recognised
task item's bullet and checkbox share its item owner, but have separate ranges.
Task-list semantics are unchanged by this provenance step.

Tokens follow the existing emission-order contract; the array is not globally
sorted by source position. Core subtree imports and inline rebuilding remap
owners into the returned document. A transform that converts a quote into a
custom alert/callout can preserve its quote-marker provenance; the owner's
final kind can then be custom. Owners are indices in this snapshot only.

### Optional collection and extension boundaries

```swift
import GMSetzer

let document = MarkdownParser(collectSyntaxDetails: true)
    .parse("> - item\n>   continuation\n")
let positions = SourceIndex(document)
let markerRanges = (document.tokens ?? [])
    .filter { $0.role == "core.blockQuote.marker" || $0.role == "core.list.marker" }
    .compactMap { positions.utf16Range(for: $0.range) }
```

Only actual accepted prefixes produce tokens. Callback lookahead and
speculative rule matching remain free of token side effects. If an accepted
extension consumes several lines and skips the normal per-line parser loop,
the core collects enclosing quote prefixes for those consumed continuation
lines after match validation. Both custom leaves and parsed-child containers
are covered. Projected child parsers collect their own nested marker syntax
over the same original source.

Collection defaults to off and leaves `tokens == nil`. Enabling it does not
change the source, semantic nodes, source segments, diagnostics or HTML. It
does not add a parsing rule, editor dependency, theme or runtime dependency.


## Safe HTML and hooks

Generated URLs allow relative addresses and the schemes in
`allowedURLSchemes`, by default `http`, `https` and `mailto`. `HTMLURLScheme`
validates RFC 3986 scheme names, compares case-insensitively and predefines
`tel` and `ftp` for callers that opt in. Unknown schemes, `data`, `file`,
JavaScript and control/case obfuscations are blocked independently of raw-HTML
permission. A colon after a path/query/fragment
separator is part of a relative URL. Attribute and literal escaping remain in
force. This deliberately narrows the previous scheme denylist; consumers that
explicitly trust every destination can choose `allowUnsafeURLs`.

Raw HTML and hooks remain explicit caller trust boundaries, not a sanitizer.
The trusted-fixture `.conformance` setting retains exact spec behavior.
`sourceAnchorPrefix` (escaped once per renderer) adds unique per-node IDs to generated block tags;
`includeSourceRanges` independently adds original byte bounds. IDs are namespaced
by the caller and are not stable across edits. Tight paragraphs have no generated
tag; their containing list item still has an anchor. Raw HTML is not rewritten.
Contextual hooks can read `sourceAnchorID`, built only on access, and own any
wrapper/anchor they emit.

Hooks can replace a node, wrap its rendered children or return nil for normal
rendering. Contextual hooks take precedence over legacy hooks, and receive
snapshot node identity, parents, ancestors and tight-item state. Use
`HTMLRenderer.escape` for source-derived values. Unknown custom containers
render children; unknown leaves use escaped projected fallback text, or raw
node-range bytes for a hand-built tree without fallback metadata. Preserve
`customLeafFallbacks` when rebuilding a document.

`wrapChildren` retains built-in list/item scheduling and tightness. Hooks own
their wrapper whitespace and any anchors they emit. `SetzerHTML` depends only
on `SetzerSyntax`; rendering does not require a parser or extension catalog.


### HTML blocks

`NodeData.htmlBlock(HTMLBlock)` stores the seven CommonMark start/end classes
and the literal with LF-normalised line endings. Original bytes and projected
line segments remain in the document. HTML content is not parsed as Markdown;
code fences inside an HTML block do not start code blocks. Container boundaries
still end the block, and only paragraph leaves allow lazy continuation.

Types 1–5 end at their respective terminator or container/EOF boundary. Types
6/7 end before a blank line. Type 7 cannot interrupt a paragraph at its own
level, but can start at an outer level after a quote/item prefix fails. Matching
uses byte scanners, including complete-tag attributes and quoted values.

The renderer defaults to escaped HTML and omitted recognised comments. Comment
filtering runs only inside recognised HTML blocks, respecting quoted tag
attributes, processing instructions, CDATA and raw-text elements; it never
strips comment-shaped text from Markdown/code literals.

```swift
let document = MarkdownParser().parse("<!-- hidden -->\n<div>visible</div>\n")
let safeHTML = HTMLRenderer().render(document)
let specHTML = HTMLRenderer(allowRawHTML: true, preserveHTMLComments: true)
    .render(document)
```

Raw HTML permission and comment preservation are independent options; hooks
still supply trusted caller HTML. Raw block output is not rewritten to add
source-anchor attributes. Inline raw HTML uses with the same explicit HTML/comment options,
and generated links/images with decoded URL-scheme checks. Existing source anchors apply to the supported generated block elements.

### Reference definitions

Definitions are extracted from the beginning of a collected paragraph. Labels,
destinations and titles may use their specified continuation lines; blank lines
or a new containing block cannot be crossed. Quoted titles can span lines.
Malformed next-line title candidates fall back to a complete destination line,
leaving the candidate as paragraph content. Malformed same-line titles invalidate
that definition. Labels allow at most 999 Unicode scalars, need a character other than a space/tab/line ending, and do not allow unescaped nested brackets.

Lookup compares fully folded UTF-8 bytes, without canonical Unicode-equivalence
matching. Label whitespace folding applies only to ASCII spaces, tabs and line
endings; other separators such as NBSP remain part of a label. Destination/title
values decode escapes/entities once. Generated entity and non-Turkic Unicode
case-folding tables use pinned data, without a runtime locale or dependency.

Every definition is retained as a node, including duplicates. The parser resolves
references with first-definition-wins lookup, Unicode full folding and collapse of ASCII label
spaces/tabs/line endings. Raw component text has paragraph indentation/container
prefixes removed and line endings normalised. The payload keeps escapes and
entities source-spelled; inline lookup decodes destination/title values once. Original spelling remains in `Document.source` and node segments.

Definitions emit no HTML and do not create phantom visible children that make
a list loose. A setext candidate with only definitions before it stays paragraph
text, rather than becoming an empty heading or a new list item.

## Progressive HTML

This API consumes an already parsed, complete `Document`; it does not stream
or incrementally parse Markdown.

### Prepare and consume

```swift
import GMSetzer

let document = MarkdownParser(profile: .gfm).parse(source)
let renderer = HTMLRenderer(includeSourceRanges: true)
let plan = try renderer.prepare(document, maximumSourceBytesPerGroup: 32_768)

try plan.forEachGroup { group, html in
    print(html, terminator: "")
    return true // false stops before the next group is rendered
}
```

The complete document and the renderer options belong to the plan. Preparation
groups top-level blocks and creates a shared `DocumentIndex` only when
contextual hooks need it. It does not render body blocks or call hooks.
Known non-rendering reference definitions are omitted from structural groups;
a custom reference-definition hook still receives them.

`maximumSourceBytesPerGroup` is a positive, soft source-byte budget. A complete
table, list, quote, code block or custom container is never cut in half. A block
larger than the budget remains one group; HTML escaping and source attributes
can make output much larger than its source. This is not a strict HTML-byte,
time or memory limit. Empty documents have no groups unless a document-level
fallback/hook requires output. A caller hook can produce an empty group.

Each `HTMLRenderGroup` supplies its ordinal, body/appendix kind, source range
and top-level node indices. These are snapshot-local values, not stable IDs
across edits. A body group's range spans its nodes, possibly including source
gaps. An appendix uses the whole document's range and has no body node indices.

`renderGroup(at:)` materialises only the requested group. Structural groups can
be requested in any order, including concurrently, and placed back in ordinal
order by a consumer. `forEachGroup` is synchronous and pull-based: it has no
producer queue, and does not retain previously delivered HTML. Its return value
counts groups handed to the consumer, including the final group returning false.
The plan itself retains the full syntax document and its small grouping/index
metadata. It does not promise constant total memory or evict source/tree data.

### Stopping and cancellation

```swift
let html = try plan.renderGroup(at: ordinal, checkpoint: {
    try Task.checkCancellation()
})
```

Checkpoints run before/after group output and between renderer events. Throwing
aborts the current render without delivering an incomplete group; the plan is
still reusable. A literal conversion, a caller hook, or a hook recursively
rendering its children is indivisible until it returns. Synchronous parsing and
preparation have already happened and are not cancelled by this callback.
Invalid nonpositive budgets and invalid ordinals throw `HTMLRenderPlanError`.

Consumers own revision/configuration checks, latest-work scheduling, cache
lifetime, backpressure across asynchronous boundaries and UI insertion. No app
session type, Foundation, JavaScript or UI dependency is added to the library.

### Explicit fallbacks and hooks

`plan.mode` distinguishes `.structural` from `.wholeDocument(reason)`:

| Reason | Why the whole output remains one group |
| --- | --- |
| `.rawHTML` | Raw source HTML can open a wrapper in one block and close it in another. Any renderer allowing raw HTML conservatively uses this fallback, including `.conformance`. |
| `.documentHook` | A root replacement/wrapper can change the structure of all children. |
| `.documentOrderHooks` | Caller hooks have not promised independent execution. |

The precedence is raw HTML, document hook, then document-order hooks. Fallback
preparation remains lazy, but its only output group materialises the complete
result. Such a plan does not shorten first-output latency through grouping.

Custom hooks default to `HTMLHookBehavior.documentOrder`. Only opt into
`.independent` when every hook is deterministic, thread-safe, has no dependence
on invocation order and returns markup contained inside its block. The promise
is the caller's responsibility; `Sendable` alone does not establish it.
Repeated requests to a fallback plan re-run its whole renderer and may repeat
caller effects, just as repeated full `render` calls do. The caller should
consume such a result once rather than treating it as independent tiles.

The existing escaping, URL policies, original node-based anchors and trusted
caller-hook boundary apply unchanged. Preparing groups is not an HTML sanitizer.
The existing `render(_:) -> String` API remains available.

### Footnotes and other extensions

`FootnotesHTMLRenderer.prepare` numbers all references over the complete
document, including forward, repeated and cyclic calls, and shares the
prepared renderer/index with every group. Top-level definitions are suppressed
in the body and cited notes become one lazy appendix group at the end. The
appendix can be requested first without changing numbering/backlinks, but must
be placed last. A whole-document fallback includes that appendix in its single
group. The appendix may itself be large and is intentionally indivisible.

Calls are identified by snapshot-local node indices, not source ranges. Generated
and transformed documents with empty or overlapping ranges retain distinct
reference IDs, note targets and backlinks through both `GMSetzer` and
`SetzerExtensionsHTML`, including references in callout titles and note bodies.

`AdmonitionHTML.renderer` certifies its own built-in hooks as independent.
Combining it with footnotes preserves title rendering, nesting, source anchors
and complete-document context. A caller hook requiring document order keeps
the combined renderer in fallback mode. Math hooks and front-matter omission
remain caller policies; pure custom hooks must explicitly opt into independence.

## GFM

### Profile and switches

`Profile.gfm` selects six built-in identifiers (`BuiltinExtension`). Each can
be selected alone or combined; no implementation is supplied by the caller,
and supplying one with the same identifier is a configuration issue.

| Identifier | Effect |
| --- | --- |
| `gfm.table` | `table(TableAttributes)`, `tableRow(isHeader:)`, `tableCell(alignment:)` |
| `gfm.tasklist` | `taskListItem(checked:)` in place of `listItem` |
| `gfm.strikethrough` | `strikethrough` inline (one or two tildes) |
| `gfm.autolink` | `link` nodes for www, http(s)/ftp URLs, email, `mailto:` and `xmpp:` |
| `gfm.tagfilter` | Rendering policy `filtersDisallowedRawHTML` |
| `gfm.collapseNestedStrong` | Rendering policy `collapsesNestedStrong` |

Rendering policies live in `Document.renderingPolicy`, set by the parser from
the profile and applied by `HTMLRenderer`. They change output only. The tag
filter acts when raw HTML is emitted (`allowRawHTML`); safe default rendering
escapes raw HTML anyway. Extended autolinks are ordinary links: under safe
rendering an `ftp:` destination is blank unless `allowedURLSchemes` contains
`.ftp`.

### Recognition

GFM rules use the byte/line model below. Ported algorithms retain their BSD-2
attribution in [NOTICE](../NOTICE).

- **Tables.** A delimiter row (`[|]? marker ([|] marker)* [|]?`, marker
  `:?-+:?`) on a fully matched paragraph continuation line, at most three
  columns indented, after every other block start failed, turns the paragraph's
  last line into a header with the same cell count. A header that continued
  the paragraph lazily keeps its whitespace after the matched containers, as
  cmark-gfm stores lazy lines; a leading space then adds an empty first cell.
  A paragraph that fails this
  check is never rechecked. Rows continue until a blank line, a lazy line, any
  other block start (including indented code and HTML type 7) or a line that is
  not a row. Short rows are completed with empty, unaligned cells; extra cells
  are dropped. A pipe after a backslash belongs to its cell; that backslash is
  removed from the cell text. cmark-gfm's limit of 0x80000 completed cells
  applies.
- **Lines before a table header** become a paragraph exactly as cmark-gfm
  inserts it: reference definitions in it remain text and `\|` loses its
  backslash. GitHub renders the same.
- **Task lists.** The physical line must match
  `spacechar* (-|+|*|digits any) spacechar+ [ ]|[x]|[X] spacechar+`, with the
  checkbox at the content start of the item opened on that line. Items inside
  block quotes therefore stay plain, as on GitHub. The rest of the line is
  always paragraph text.
- **Strikethrough.** Runs of at most two tildes (scanned up to 100) flank like
  `*`, using cmark-gfm's Unicode P-category punctuation. Equal openers and
  closers wrap; unequal ones remain text.
- **Autolinks.** www and URL matches run at `w` and `:` outside open brackets,
  with cmark-gfm's domain, underscore, trailing-punctuation, parenthesis and
  entity trimming rules. Email, `mailto:` and `xmpp:` matches run after the
  leaf over consecutive decoded text outside links, so `a\@b.cd` links like in
  cmark-gfm. Links keep exact source ranges; a boundary inside an escape or
  entity snaps to its start.
- **Tag filter.** `<` of `title`, `textarea`, `style`, `xmp`, `iframe`,
  `noembed`, `noframes`, `script` and `plaintext` (case-insensitive, followed by
  whitespace, `>` or `/>`) becomes `&lt;` in emitted raw HTML.

### Source ranges and syntax tokens

Rows span their line; cells span the raw bytes between pipes; a cell's text
segments exclude escaping backslashes and trimmed whitespace. With
`collectSyntaxDetails`, the parser records `gfm.table.delimiterRow`,
`gfm.table.row` (the complete native row, including hidden source cells), `gfm.table.pipe`, `gfm.tasklist.marker`, `gfm.strikethrough.open/close` and
`gfm.autolink` tokens. Analysis, outline and traversal descend into task list
items like list items; tables contain no headings.

## Optional syntax

Strict CommonMark and GFM selections stay unchanged. For each optional feature,
both select its identifier and supply its implementation; registration alone
does not activate it. To combine all shipped optional syntax with GFM:

```swift
let implementations = [FrontMatter.implementation, Footnotes.implementation,
                       Math.implementation, Alert.implementation, Callout.implementation]
let profile = Profile(name: "gfm-with-extras", extensions: Profile.gfm.extensions
    + implementations.map { ExtensionConfiguration($0.identifier) })
let parser = try MarkdownParser(profile: profile, extensions: implementations,
    collectSyntaxDetails: true).validated()
let html = try MarkdownHTML.render(source, parser: parser)
```

Typed views are `Hashable`/`Sendable` and bound to the supplied snapshot. Invalid
indices, kinds or payload shapes return nil. Syntax collection off preserves
semantic nodes and HTML. No YAML/TOML serializer, TeX engine, stylesheet or
external resource loader is bundled.

### Front matter

`FrontMatter(document, at:)` exposes `.yaml` / `.toml` format, full `range`,
`contentRange`, owned `rawBytes` and computed replacement-decoded `rawText`.
Disable formats with `frontmatter.yaml` / `frontmatter.toml` in
`Profile.disabledRules`; disabling both restores ordinary Markdown recognition.

#### Fence grammar

- Open on the original first physical line, at column zero, optionally after
  one UTF-8 BOM. No preceding blank line or indentation is accepted. Quotes,
  lists and projected extension children cannot restart this recognition.
- YAML uses exactly `---` on both fence lines; TOML uses exactly `+++`.
  Only ASCII spaces/tabs may follow the three markers. The closing delimiter
  is also at column zero and may end at EOF without a line ending. LF, CRLF
  and CR are supported.
- The first matching closing fence ends the block. A closing fence is
  required; dangling/mismatched fences leave all input to ordinary Markdown
  parsing without an extension diagnostic. Empty metadata is valid.
- Interior data is opaque. Invalid YAML/TOML is still front matter, and
  serialization string quoting does not change markup fence recognition.
  No fields, values, references or document settings are interpreted.
- JSON, YAML `...` closing delimiters and configurable alternative fences
  are outside the supported grammar. Later front-matter-looking blocks are normal
  Markdown.

Behavior references are [Hugo's delimiter examples](https://gohugo.io/content-management/front-matter/)
and [remark's frontmatter syntax extension](https://github.com/remarkjs/remark-frontmatter).
This is not a claim of complete compatibility with those systems/serializers.

#### Source and extension contract

The node is `.custom(kind: FrontMatter.kind, role: .block, ...)`, with kind
`frontmatter.block`, attribute `format: .string("yaml" / "toml")`, no children
and exactly one source segment covering only the original interior. Empty
metadata retains an empty insertion segment. The node range includes both
fence lines and the closing line ending; it excludes a leading BOM, which
remains in `Document.source`.

`contentRange` starts after the opening line ending and ends at the beginning
of the closing line. Raw bytes, line endings, Unicode, NUL and invalid UTF-8
remain available without normalisation. `rawText` uses Swift replacement
decoding for invalid UTF-8 while preserving valid NUL and line endings. This
is separate from the core's normalized safe fallback.

With collection enabled, three tokens share the metadata node owner:

| Role | Range |
| --- | --- |
| `frontmatter.fence.open` | Exactly the three opening marker bytes |
| `frontmatter.content` | Complete original interior, including an empty insertion range |
| `frontmatter.fence.close` | Exactly the three closing marker bytes |

Collection off keeps identical metadata/body and `tokens == nil`.
`BlockContext.isDocumentStart` is true only on the original first line before
containers open, and false in projected child parsers. Rules still validate
exact indentation/spelling. A wrapper projecting the original first line
without removing bytes cannot accidentally restart front matter.

#### Rendering and other services

Rendering remains a caller policy. The generic fallback displays escaped
metadata including fences; even `allowRawHTML: true` does not execute it as
HTML. To omit front matter from output:

```swift
let renderer = HTMLRenderer(hooks: [FrontMatter.kind: { _, _ in .replace("") }])
let html = renderer.render(document)
// <h1>Body</h1>\n
```

The extension does not depend on `SetzerHTML`. A caller can instead use the
raw metadata to select a template and supply its own hook. Analysis and
outline see an opaque leaf: metadata does not become Markdown headings,
link-reference definitions, lint findings or fixes. Body Markdown and GFM
features continue normally.

### Footnotes

#### Declared grammar and lookup

- A definition starts with `[^label]:`, preceded by zero to three indentation
  columns. It can interrupt a running paragraph. Up to four indentation
  columns after the colon are removed from the first content line; additional
  indentation remains available to Markdown, including indented code.
- Subsequent nonblank definition lines require four indentation columns,
  removed through the core's physical tab-stop projection. Blank lines are
  retained, allowing multiple paragraphs, lists, quotes and code. An
  unindented nonblank line ends the definition. **Lazy unindented continuation
  is deliberately outside the supported grammar.**
- Definitions can be empty and can occur in lists, quotes and nested
  definitions. Existing container boundaries and depth limits apply. Labels
  contain 1...999 Unicode scalars; ASCII controls/space, DEL and unescaped
  brackets are rejected. Backslash escapes of `[`, `]` and `\` are retained
  as part of the source-spelled label. Failed scans have a fixed byte bound.
- References use `[^label]` and resolve against definitions from the complete
  block tree, including forward definitions. Matching uses the existing
  locale-independent Unicode full case folding over raw label spelling, with
  byte-exact equality after folding. No canonical Unicode normalization,
  entity decoding or escape decoding is applied. The first matching
  definition in source order wins; duplicates remain in the tree.
- Only known labels become reference nodes. Unknown/malformed references
  continue through ordinary Markdown parsing without a footnote diagnostic.
  A known reference takes precedence over a following ordinary link target.
- Escaped opening brackets, code, raw HTML, consumed link destinations/titles
  and any open link/image bracket context remain protected. This conservative
  bracket policy also applies when an outer bracket ultimately remains
  unresolved. Pandoc inline `^[...]` notes are not supported.

The syntax starting points are
[GitHub's footnote documentation](https://docs.github.com/en/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/basic-writing-and-formatting-syntax#footnotes)
and [micromark's documented footnote grammar](https://github.com/micromark/micromark-extension-gfm-footnote#syntax).
The explicit continuation and bracket policies above define the supported scope; it is
not a claim of complete GitHub, Pandoc or micromark equivalence. Code and test
strings are original; no third-party implementation or fixture was copied.

#### Tree, numbering and source

`footnotes.definition` is a custom block container with a raw `label` string
attribute and ordinary parsed Markdown children. `footnotes.reference` is a
custom inline leaf with the same raw label attribute. `Footnotes.label(node)`
returns that spelling for either kind. Definition ranges include their marker,
content and consumed line endings; child projections exclude the marker and
continuation prefixes without rebuilding source bytes. Reference ranges cover
the complete `[^label]` spelling. All offsets remain in `Document.source`.

`Footnotes.Index(document)` returns cited notes in display order, each with
`number`, winning `definition` index and `references` indices. Body references
assign numbers first. Then each cited definition body is visited once, in
assigned-note order, discovering further notes. Uncited definition bodies are
not searched for calls. Self references and cycles are finite; no node is
copied or recursively expanded for display. Repeated calls share a number and
receive distinct occurrence identifiers.

The post-inline `footnotes.number` transform stores the computed `number`
integer on cited definitions/references and `occurrence` integer on reachable
references. It preserves node indices, topology, tokens, fallbacks, diagnostics
and rendering policy. `Footnotes.Index` can also compute the same view when
that annotation transform is disabled. Indices/ranges are snapshot-bound;
consumers own revision identity and caches.

With collection enabled, definition and reference nodes own these tokens:

| Role | Exact spelling |
| --- | --- |
| `footnotes.definition.open` / `footnotes.reference.open` | `[^` |
| `footnotes.definition.label` / `footnotes.reference.label` | Original label bytes |
| `footnotes.definition.close` | `]:` |
| `footnotes.reference.close` | `]` |

Body syntax and enclosing quote/list marker tokens remain available. Annotation
off preserves identical nodes, numbering and HTML, with `tokens == nil`.
Disable rules independently through `Profile.disabledRules` using
`footnotes.definition`, `footnotes.reference` and `footnotes.number`.

#### HTML and other services

`FootnotesHTMLRenderer.prepare` supports [progressive HTML](#progressive-html). It prepares numbering/reference context
once, omits top-level definitions from body groups and emits cited notes as
one lazy final appendix. Out-of-order requests preserve numbering/backlinks;
raw HTML or non-independent caller hooks retain a whole-document fallback.
This addition does not change the 0.5.0 grammar or full-string output.

`FootnotesHTMLRenderer(renderer:idPrefix:backlinkLabel:)` renders body calls as
numbered links, then appends a `section.footnotes` with an ordered list of cited
definitions and one backlink per reachable call. Unused and duplicate
definitions are omitted. The wrapper's own numeric IDs use a caller-selected
namespace; unsafe prefix bytes (including underscore) are hex-encoded without
collisions. `backlinkLabel` is plain text that callers may localise.

The supplied `HTMLRenderer` retains URL restrictions, raw-HTML/comment policy,
GFM tag filtering and hooks for other kinds, including front matter. Footnote
hooks are owned by this wrapper. Child block anchors/source attributes remain
those of the base renderer; the generated note wrappers use footnote IDs.
Contextual hooks reuse one `DocumentIndex` across body and note rendering.
All source text and generated attribute values are escaped as appropriate;
caller-returned hook HTML retains the existing trust boundary.

Plain `HTMLRenderer` retains its generic custom-node fallback: parsed children
or escaped source for a leaf. It does not group footnotes or hide unused notes.
Native analysis retains its existing opaque-custom-content policy, including
note bodies. The source-order outline retains its existing traversal through
custom block containers, so headings in notes appear there. Consumers may
filter that outline through `DocumentIndex` parent/ancestor queries.

### Math

`Math(document, at:)` exposes format (`.inline`, `.display`, `.fenced`),
`isDisplay`, full `range`, original `contentRanges`, `rawBytes` and projected
`tex`. Disable forms separately with `math.inline`, `math.display` and
`math.fenced` in `Profile.disabledRules`.

#### Declared grammar

##### Inline dollars

Single `$` delimiters surround nonempty TeX on one physical line. An opener
must not be followed by Unicode whitespace. A closer must not follow Unicode
whitespace or precede an ASCII digit. Backslash-escaped dollars do not delimit;
even/odd backslash parity matters. Delimiters must be runs of exactly one
dollar; longer runs are not separate single-dollar delimiters. Thus ordinary
`$20,000 and $30,000` stays prose. TeX contents are opaque: Markdown emphasis,
code, links, entities and escapes inside an accepted span are not interpreted.

Core escapes, code spans, raw HTML and consumed link destinations/titles stay
protected. Math may appear inside emphasis and link/image labels, using the
existing inline controller. A prepared next-close lookup is built once per
snapshot; each opener is indexed independently, so a dollar in consumed code
cannot steal later pairs. Matches additionally require one contiguous original
source range inside the current projected inline input, preventing cross-cell
or cross-leaf consumption. Failed candidates remain ordinary Markdown without
an extension diagnostic. Selecting a custom trigger can split adjacent text
nodes even when no math matches; unchanged literal cases preserve exact HTML
and source, not necessarily the strict parser's text-node grouping.

The spacing/currency starting point is
[Pandoc's dollar-math rules](https://pandoc.org/MANUAL.html#extension-tex_math_dollars).
The supported grammar excludes multiline single-dollar math and GitHub's
alternative dollar/backtick syntax; it does not claim dialect equivalence.

##### Dollar display blocks

A display opener starts a line after zero to three indentation columns and
may interrupt a paragraph. Supported forms are:

```text
$$ x^2 + y^2 $$

$$
\begin{aligned}
x &= y
\end{aligned}
$$
```

The one-line form has distinct, exact-width `$$` fences; its closing fence
ends the line apart from ASCII spaces/tabs and must be unescaped. Interior
whitespace is retained. In the multiline form, opening and closing lines
contain only `$$` plus optional ASCII spaces/tabs after indentation. The first
matching closing line ends the block, including at EOF. Blank interior lines
and empty bodies are allowed. Content removes up to the opener's indentation,
using the existing physical-tab projection; enclosing quote/list prefixes
remain excluded. A closing fence is required. Unclosed/wrong-width forms fall
back to ordinary Markdown without swallowing input or adding a diagnostic.
Paragraph-internal `text $$x$$` is outside this block grammar.

##### Math code fences

Existing CommonMark backtick/tilde fences are recognised by the core first.
The post-inline `math.fenced` transform converts code blocks whose decoded
first info word is exactly, case-sensitively `math`. Further info words are
permitted. Fence length, indentation, container boundaries, empty blocks and
unclosed-EOF behavior remain those of core code fences. Other languages stay
ordinary code. Unlike dollar blocks, unclosed math code fences are accepted
through EOF, including the core's synthetic final LF in the semantic literal.

[GitHub's mathematical-expression documentation](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/writing-mathematical-expressions)
is the reference for dollar-display and `math`-fence authoring forms. Grammar
details above are this implementation's declared scope. Code/tests are original;
no external implementation or fixture was copied.

#### Tree and source contract

`math.inline` is a custom inline leaf; `math.block` is a custom block leaf.
Both carry string attributes `format` and `tex`, have no Markdown children
and do not validate TeX commands, syntax or macros. `tex` retains TeX spelling
without Markdown entity/escape decoding, normalizes block line endings to LF
and replacement-decodes invalid UTF-8/NUL. Math code fences use the existing
core code literal, including virtual indentation and EOF normalization.

`rawBytes` concatenates only the original `contentRanges`: original CRLF/CR,
Unicode, invalid UTF-8 and NUL remain available. It is provenance rather than
a reconstructed semantic string: a partially consumed tab retains its source
byte, while `tex` contains the projected spaces. An empty block retains an
empty insertion range. Complete block ranges include delimiters and consumed
line endings/indentation; a leading BOM stays in `Document.source` outside
syntax. Inline node segments cover the whole match; the typed view derives
their delimiter-free content range. Block segments cover content only.

With syntax collection enabled, the expression owns `math.fence.open`,
`math.content` and `math.fence.close` tokens. Multiline blocks have one content
token per source segment; empty content has an empty token. Fenced math retains
existing `core.fence.*` tokens verbatim and adds namespaced aliases, including
`math.fence.info`. An unclosed code fence has no closing token. Token emission
order is not a source-sort contract. Annotation off yields the same nodes,
expressions, fallbacks and HTML, with `tokens == nil`.

#### Rendering and other services

The caller uses `Math.inlineKind` / `Math.blockKind` hooks to pass `tex` and
`isDisplay` into a separately chosen TeX engine. This package does not evaluate
TeX, produce MathML, install JavaScript or load external resources. For an
escaped-text presentation, for example:

```swift
let hook: ContextualHTMLRendererHook = { context in
    guard let math = Math(context.tree.document, at: context.index) else { return nil }
    let tag = math.isDisplay ? "div" : "span"
    return .replace("<\(tag) class=\"tex\">\(HTMLRenderer.escape(math.tex))</\(tag)>")
}
let html = HTMLRenderer(contextualHooks:
    [Math.inlineKind: hook, Math.blockKind: hook]).render(document)
```

This example displays escaped TeX text, not typeset formulas. Caller-produced
hook HTML retains the existing trust boundary. Default rendering escapes
custom leaves even with `allowRawHTML: true`: inline and dollar-block fallbacks
retain projected delimiter spelling; converted code fences use their semantic
code literal. Generic outline/plain-text/image-alt and native-analysis handling
keep the existing custom-leaf policies; math contents do not become headings,
references, lint findings or fixes. Image-alt text requires a caller image hook
if it should include a custom math leaf. Math hooks compose with front-matter
hooks and `FootnotesHTMLRenderer` through its base renderer.

### Alerts and callouts

When both implementations match an untitled/unfolded `[!NOTE]`, priority/profile
order decides; select alerts first for the stricter form. Explicit `ruleOrder`
can override `alerts.recognise` / `callouts.recognise`. Folded/titled headers and
other types belong to callouts. Disable recognition with those same rule IDs.
The separate `alerts.wrap` / `callouts.wrap` transforms can be disabled; doing
so deliberately retains an internal header with escaped fallback in a quote.

#### Declared grammar

The marker must start the first physical line of a newly opened core quote,
after its prefix and zero to three indentation columns. A blank initial quote
line, a preceding paragraph, code/HTML context or escaped marker is not a
header. Core quote/list continuation, nesting and depth limits still apply.

- Alerts accept exactly `[!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]` and
  `[!CAUTION]`, followed only by ASCII spaces/tabs. The marker has its own line;
  body blocks start on following lines. Empty alerts are allowed.
- Callouts accept a case-insensitive ASCII type with letters, digits, `_` or
  `-`, including at least one alphanumeric byte. An optional adjacent `+`
  expands by default; `-` collapses. An optional title follows ASCII space/tab
  separation. Trailing ASCII spaces/tabs are removed from the title. A custom
  title is parsed as inline Markdown independently of the body; title-only
  callouts are allowed. Without a title, the normalised type supplies a title.
- Nested callouts and quotes in lists are supported. Body paragraphs, lists,
  tables, code, headings and thematic breaks are parsed normally. A dedicated
  header block prevents a following underline/table delimiter from consuming
  the marker as a heading or table header. There is no Markdown reconstruction
  or second parse of body text.
- Obsidian's built-in style names and aliases are mapped to canonical styles.
  Examples: `summary`/`tldr` → `abstract`, `hint`/`important` → `tip`, `faq`/`help`
  → `question`, `caution`/`attention` → `warning`, `error` → `danger` and `cite`
  → `quote`. Unknown names keep their type but use the `note` fallback style.

Syntax references are [GitHub's alert documentation](https://docs.github.com/en/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/basic-writing-and-formatting-syntax#alerts)
and [Obsidian's callout documentation](https://help.obsidian.md/callouts).
This library also recognises alerts within existing quote/list containers;
GitHub's site documents a narrower nesting policy. No complete site/theme,
Obsidian wikilink/embed/plugin or CSS compatibility is claimed. Implementation
and test strings are original; no external code or fixtures were copied.

#### Tree and typed views

`Alert` and `Callout` are `Hashable`/`Sendable` snapshot views constructed with
`(document, at: nodeIndex)`. Invalid indices, other kinds or malformed typed
payload shapes return nil. `Alert` provides `category` and full quote `range`;
`Alert.Category` supplies the five names and English `defaultTitle` strings.
`Callout` provides normalised `type`, canonical `style`, `fold` (`.none`,
`.expanded`, `.collapsed`), `title`, `hasCustomTitle`, optional `titleNode`
and full `range`. A custom `title` is source-spelled Markdown with replacement
decoding for malformed UTF-8/NUL; original bytes remain in `Document.source`.

Final custom block containers are `alerts.block` and `callouts.block`, with
the original quote range and ordinary body children. Their string attributes
are `type`, plus callout `fold` and optional custom `title`. A custom callout
title is the first child, a `callouts.title` block containing one paragraph
whose inlines are parsed by the normal controller. It retains the exact title
range/segment. Generated titles have no invented source node. Empty wrappers
retain an explicit empty fallback, avoiding phantom marker text/paragraphs.

Recognition first emits an internal `alerts.header` / `callouts.header` leaf
on the marker line. Before inlines, the owning wrapping transform rebuilds
the quote as its custom container and removes the header. Node indices may
change. Consumers must use the returned snapshot rather than retaining node
indices across transforms or revisions.

#### Syntax provenance and transform validation

Header tokens use the owning `alerts.` / `callouts.` namespace:

| Suffix | Exact range |
| --- | --- |
| `marker.open` | `[!` |
| `type` | Original type spelling/case |
| `marker.close` | `]` |
| `fold` (callouts) | Adjacent `+` or `-`, when present |
| `title` (callouts) | Custom title before inline decoding, when present |

Final ownership is the resulting wrapper. Existing core quote/list, body,
title-inline and foreign extension tokens retain role/range and remap to
validated owners. Original BOM/Unicode/CRLF/CR/invalid bytes/NUL remain in
source. Collection off produces identical nodes, fallbacks and HTML with
`tokens == nil`.

`BlockContext.isBlockQuoteStart` identifies a newly opened immediate core
quote on its first physical line with no children. Rules still check their
grammar/indentation; a projected marker alone does not open a core quote.
The signal does not change existing rule selection or precedence.

Tree-rebuilding transforms may remap foreign token owners. The controller
checks a multiset of foreign `(role, range)` spellings: ownership may change
within validated node ranges, but new foreign spellings or extra copies are
rejected before replacing the previous snapshot. Own-namespace tokens remain
extension-controlled. Source identity, collection mode, namespace and tree
validation still apply; callbacks retain their existing compiled-code trust
boundary.

#### Rendering and other services

`AdmonitionHTML.renderer` certifies its built-in
hooks as independent for [prepared HTML groups](#progressive-html). A custom
base hook still requires an explicit `HTMLHookBehavior.independent` promise;
otherwise composition keeps the documented whole-document fallback. Existing
full-string rendering and complete-document title/footnote context are unchanged.

`AdmonitionHTML.renderer(base, alertTitles:calloutTitles:)` lives in the
`GMSetzer` convenience product. It returns an ordinary `HTMLRenderer` with
contextual hooks. Alerts use `<aside>` plus a generated title. Plain callouts
use `<aside>`; foldable callouts use `<details>` and a first `<summary>`, with
`open` only for `+`. Classes/data attributes expose type/style; no stylesheet,
icons, script or external resource is installed. Title dictionaries localise
generated plain-text titles; custom title Markdown retains normal parsing.

The base renderer's URL/raw-HTML/comment policy, GFM tag filter, source anchors
and other hooks remain active. Custom title rendering uses the current composed
renderer and shared tree index, so math hooks and numbered footnote calls work
inside titles as well as bodies. For footnotes, use
`FootnotesHTMLRenderer(renderer: AdmonitionHTML.renderer(base))`. Title source
containers are suppressed after their inlines have rendered in the title.
Source text and generated attributes are escaped; caller-returned HTML retains
the existing hook trust boundary. Hand-built invalid typed payloads fall back
to normal rendering.

Plain `HTMLRenderer` retains its custom-container fallback and displays children
without admonition wrappers/generated titles/folding. Native analysis treats
custom bodies as opaque; the source-order outline still includes body headings.
Library tests do not establish app themes, native disclosure controls, editor
colours or device acceptance.

## Custom extensions

Callbacks must be deterministic and side-effect free: paragraph interruption
may probe a rule before consuming a block. `BlockContext.line(at:)` projects
through active prefixes and ends at a container boundary or EOF.
`SourceLine.physicalRange` retains the entire physical line, `range` and
`contentRange` address the remaining view, and `virtualIndentation` records
residual spaces from a partial tab. Configuration fingerprints must include
parser/implementation versions; a profile hash does not identify callback code.

### Configuration and dispatch

`ExtensionDescriptor` lives in `SetzerSyntax`: identifier, version, owned node
kinds and an option schema. `MarkdownExtension` supplies the parser callbacks;
renderer hooks remain in `SetzerHTML`. A caller catalog can share the same
descriptor without introducing a renderer dependency into the parser.

The parser resolves registrations once at initialization. Configuration issues
have no source range and live in `MarkdownParser.configurationIssues`;
`validated()` rejects them with `ConfigurationError`. Tolerant parsing retains
valid registrations/defaults, skips unavailable or invalid registrations and
rejects invalid option values. Unknown options are ignored after reporting;
a valid default survives an invalid supplied value. Invalid configuration never
becomes an editor underline at `0..<0`.

Extension and rule identifiers use nonempty ASCII components separated by dots; component bytes
are letters, digits, underscores or hyphens. `core` is reserved. Short rule IDs
are qualified once with the extension ID; fully qualified IDs must belong to
that namespace. Custom kinds must be declared and owned. Duplicate selections,
implementations, rule IDs and claimed kinds are configuration issues.

Core and custom rules use one resolved phase registry. The default opening
phase is custom rules (descending priority, then profile order), quote, list.
The default leaf phase is indented code, fence, ATX, thematic break, HTML, then
paragraph fallback. `Profile.disabledRules` uses qualified IDs;
`Profile.ruleOrder` places specified rules first **within their phase**, keeping
unspecified order stable. Phase boundaries, open-container matching and lazy
continuation remain core-owned; paragraph fallback cannot be removed. Setext
and reference definitions have stable enable/disable IDs, but are continuation/
finish rules and cannot be moved by `ruleOrder`. Transform order is profile
order. Unknown, disabled or non-orderable IDs in `ruleOrder` are reported.
Disabling a core rule also disables its paragraph-interruption behavior.

### Parsed custom containers, diagnostics and tokens

A `BlockMatch` consumes a positive bounded number of physical lines. The
callback implements enter/continue/finish by inspecting projected `line(at:)`
views; nil marks EOF or an enclosing quote/item boundary. Optional `children`
are ordered suffix projections of those same physical lines. The core parses
these views over the **same original bytes**, then imports the validated tree
and remaps token owners. No reconstructed Markdown or byte-offset rebasing is
used. `droppingASCII` and `droppingIndentation` retain line endings, physical
columns and residual tab spaces. `droppingBytes` additionally handles
byte-counted Unicode/invalid-UTF-8 prefixes without tabs; the callback chooses
the syntax boundary. Child validation is linear in consumed lines.

Custom parsing adds bounded recursive calls around the iterative core driver.
The combined custom/core container depth is capped by `ParserLimits` (default
128, maximum 256); overflow retains projected literal text and reports the
nesting limit. This is not a claim that arbitrary extension callbacks terminate:
callbacks are trusted compiled-in code and may themselves trap or loop.

Match tokens must use the descriptor namespace; the core assigns their owner.
Match diagnostics use `extensionFinding` with the exact extension owner and
must stay inside the match. Consumption, payload, segments, child order, tokens
and diagnostics are validated **before** builder mutation. Invalid matches fall
back to ordinary parsing with `invalidExtensionResult(qualifiedRuleID)`.

### Original document start

`BlockContext.isDocumentStart` is true only on the original first physical
line, outside containers and projected child parsers. It is a context signal,
not a whitespace/fence recognizer. The [front-matter implementation](#front-matter)
uses it to reject metadata inside quotes, lists or a custom wrapper that
projects the original first line without stripping bytes. This additive
context property does not change existing rule selection or precedence.

### Transform and renderer boundaries

`BlockContext.isBlockQuoteStart` identifies a new immediate core quote on its
first physical line with no children. Alert/callout header rules use this signal
to reserve only the marker line before paragraph/setext/table recognition;
normal body parsing starts on the following line. Wrapping removes the internal
header before inlines. See [Admonitions](#alerts-and-callouts) for grammar, temporary
header kinds, overlap precedence and phase-disable behavior.

`BlockTransform` runs once after block parsing and before inline resolution
when registered in `transforms`. It returns a validated `Document` with identical source bytes and the
same syntax-collection mode. Introduced custom kinds must be declared by its
descriptor; introduced tokens must use its namespace. Existing foreign nodes
and tokens may be retained. Rebuilding may remap a foreign token to a new
validated owner while retaining its role/range. A multiset check rejects new
foreign spellings and counts exceeding the input; own-namespace annotations
remain extension-controlled. A thrown or invalid result preserves the previous
tree and records an invalid runtime extension result. This is distinct from configuration validation. A transform must update semantic text and provenance
together; the alert probe removes its marker from the first text projection.

`ContextualHTMLRendererHook` receives snapshot-bound node index, node, parent,
ancestors and built-in tight-item state. It takes precedence over a legacy hook;
a nil result tries the legacy hook and then normal rendering. A parent index
is built once per render only when contextual hooks are registered. Wrappers
continue to use built-in list child scheduling. Hook HTML remains trusted.

`postInlineTransforms` is a callable phase, with the same source,
namespace and collection-mode validation as pre-inline transforms. Selected
features must still test their own syntax and renderer policies. GFM
features are core built-ins selected by `BuiltinExtension` identifiers, not
`MarkdownExtension` implementations; a supplied implementation with such an
identifier is a configuration issue ([GFM](#gfm)).

### Inline controller

`InlineRule`, `InlineContext`, `InlineMatch`, `DelimiterRequest` and opaque
`DelimiterHandle` replace the removed internal draft. Core and custom rules
run through one cursor/controller. Escapes, code spans and ordinary link structure are
protected entry points; custom triggers then run by explicit `ruleOrder`,
priority and profile order, before core emphasis and text. Consumed code,
link destinations/titles and raw HTML are never redispatched to callbacks.
Core protected entry points cannot be reordered or disabled through this API.
The footnote step adds an explicit `allowsBracketSyntax` opt-in for complete
custom matches at `[` outside open link/image brackets. Existing rules default
to false; bracket matches cannot open/close delimiter handles. Unknown labels
decline before mutation and keep ordinary core bracket parsing.
Trigger membership uses a byte set; the parser does not hash a rule dictionary
for every ordinary text byte. Literal decoding avoids temporary byte arrays
when no escapes/entities/NUL or code-span line-ending normalization is needed.

Callback coordinates refer to a projected leaf `input` (UTF-8 with LF line
endings), not a guessed contiguous range in the original snapshot. `source`
retains the original bytes and `originalRanges(for:)` maps input ranges back
across CRLF and removed container prefixes. Callback token ranges and optional
child ranges use input coordinates; the core converts them to source tokens.

`InlineRule(..., prepare:)` builds a `Sendable` matcher once per snapshot,
after block transforms and before inline traversal. Nested controllers reuse
it, avoiding per-call scans for document-wide definitions. Each subsequent
parse prepares a fresh matcher. Existing `match:` registrations are unchanged;
prepared-rule callbacks have the same compiled-code trust boundary.

Matches must consume a positive bounded number of bytes and declare an owned
custom inline kind. Children/tokens must remain inside the match; children
must be a strictly smaller range. Invalid results report an infrastructure
`invalidExtensionResult` before node/stack mutation and permit literal fallback.
Custom leaf fallback text uses the projected spelling, including replacement
UTF-8/NUL decoding. Existing pre-inline tokens on replaced text are retained
with the containing paragraph/heading as owner.

Custom delimiter callbacks request open/close of an entire run. Flanking,
width, rule identity, current bracket scope and a live eligible handle are
checked by the controller. Identity-bound handles from another parse or rule
cannot close an opener. Unmatched custom delimiters remain literal. Partial
run consumption is deliberately not supported by this contract.
Core emphasis uses the CommonMark delimiter stack, rule of three and
openers-bottom bounds; nodes/stack entries are spliced iteratively. Scratch
storage is reused within one parse, with all stack/handle/protected state reset
between leaves. Declined custom trigger runs cache their end positions.

Complete custom matches may ask the same controller to parse child input.
Those calls have `maximumInlineExtensionDepth` (default 16, maximum 32),
separate from block depth. Overflow emits retained literal children and a
resource diagnostic. Core code/emphasis/link parsing does not recurse.
Callbacks are trusted compiled code: the library cannot interrupt their traps,
loops or arbitrary work. Building eligible custom-handle arrays also has a
cost; selected callbacks must be measured, not assumed free.

## Analysis and suggested fixes

The additive lint catalogue/configuration/document/workspace/fix APIs have been
available since 1.1; the [original plan](Releases/DevelopmentRoadmapHistory.md#11--comprehensive-native-markdown-linting)
records their design. Existing `NativeAnalyzer` behaviour and the three-rule
`NativeRule` enum remain supported unchanged. File/network acquisition and
editor underlines remain consumer-owned.

`LintRuleCatalog.builtIn` contains
168 native rule IDs and the three legacy IDs. `LintRuleDescriptor`
describes localized names/explanations, category, tags, scope, severity, typed
options/defaults, required host facts/extensions, fixes and qualified references.
Its original lookup describes native behavior; `descriptor(for:profile:)` returns
metadata for the explicitly selected behavior. Foreign parity belongs to the
named `LintForeignRuleReference.profile`; native feature coverage alone proves
no foreign equivalence. Unknown/unverified aliases remain configuration issues.

`LintConfigurationReader` reads caller-supplied native JSON/JSONC or explicitly
imported markdownlint JSON/JSONC/YAML-subset bytes. `extends` references remain
host-resolved. `LintConfigurationCompiler` applies ordered layers, presets,
selectors and per-path overrides. `.recommended` selects 12 native checks,
`.consistent` 20, and `.markdownlint` the 53-rule compatibility profile. The API
default remains `.off`. `LintEffectiveRule.profile`, stable configuration
identities and setting origins make effective behavior inspectable. Invalid
parts produce localized issues in the configuration bytes while valid parts
still apply. [Host settings helpers](#host-settings-support) support differences,
resets and canonical native-file persistence, including qualified profile selectors.
Nullable options expose `.null`/`.oneOf`; constrained strings expose
`LintOptionKind.stringPattern`, with whole-value validation through `accepts(_:)`.

All enabled rules share one lazy `LintWalk`; they never reparse or read external
state. Findings are deterministically ordered by location, rule and discriminator.
`LintRunControl` caps findings at 10,000 per document (lower limits are allowed)
and polls cancellation. Limits, cancellation and skipped rules stay explicit in
`completeness` and `skippedRules`. Legacy findings/messages/fixes remain unchanged.
Each rule supplies English/German templates for names, options, findings and fix
explanations. Missing or invalid translation arguments fall back to the message's
default text; changing language never reruns analysis.



### Recommended native rules

**Unreleased, WP10.** Compile a preset and pass the same parser selections in
the context; declaring an extension does not reparse the document:

```swift
let configuration = LintConfigurationCompiler.compile([
    LintConfigurationLayer(origin: "host", preset: .recommended)
]).configuration
let document = MarkdownParser(profile: .gfm).parse(source)
var context = LintContext()
context.dialect = .gfm
context.extensions = Set(Profile.gfm.extensions.map(\.identifier))
let report = try LintAnalyzer.analyze(document, context: context,
                                      configuration: configuration)
```

The following IDs have the `gmsetzer.lint.` prefix and default warning severity.
Since WP09a every MD number is an accepted alias; see
[markdownlint aliases](#markdownlint-aliases) for what was compared.
The legacy three-rule API keeps its original semantics.

| ID / reference | Defaults, example and exclusions | Advisory fix |
| --- | --- | --- |
| `heading-increment` / MD001 | The first heading is unrestricted; `## A` followed by `#### B` skips a level. `front_matter_title` defaults to `^\s*title\s*[:=]`; a matching line of selected front matter, compared case-insensitively, implies an initial level one. Empty disables inference. | ATX marker correction, review required; no setext rewrite |
| `trailing-spaces` / MD009 | `br_spaces: 2`, `code_blocks: false`, `list_item_empty_lines: false`, `strict: false`. A single trailing space warns; exactly two spaces are allowed unless strict mode requires an actual hard break. Code and opaque blocks are excluded by default. | Safe trimming when Markdown meaning is preserved; hard-break removal/code/HTML changes require review |
| `duplicate-heading` / MD024 | `siblings_only: false`. `# Harbor` and `## Harbor` duplicate; case, inner whitespace and source markup remain distinct. With sibling scope, compare headings under the same enclosing heading. | None; prior heading supplied as a related location |
| `empty-link` / MD042 | `[chart]()` or `[chart](#)` warns, including resolved reference links. Images and raw HTML links are excluded. | None |
| `image-alt-text` / MD045 | `![](/map.png)` and HTML `img` without nonempty `alt` warn. Whitespace is nonempty; `aria-hidden="true"` HTML images are excluded. HTML comments/raw-text elements are protected. | None |
| `link-fragments` / MD051 | `ignore_case: false`, `ignored_pattern: ""`. `[chart](#missing)` warns. Heading slugs, duplicate suffixes, `{#custom-id}`, HTML `id` / `a name`, `#top` and `#L12C2-L14C6` are recognised. External links/images are excluded. | A unique case-only inline-destination correction requires review and `linkRewrite` consent; references have no rewrite |
| `undefined-reference` / MD052 | `ignored_labels: ["x"]`, `shortcut_syntax: false`. `[chart][missing]` and `[missing][]` warn; ambiguous `[missing]` is opt-in. Code/escaped brackets/resolved inline destinations are protected. | None |
| `unused-definition` / MD053 | `ignored_definitions: ["//"]`. Unused `[route]: /map` and later duplicate definitions warn; the finding covers the definition without its line ending. Full, collapsed, shortcut and nested image references keep their definitions. | Removal is safe only for root definitions isolated by blank lines or document edges; adjacent/nested removals need review; a BOM is retained |
| `table-column-count` / MD056 | In parsed GFM tables, each source row must match the header column count, including cells the parser pads or discards. Escaped pipes do not delimit cells. Extra cells are marked from the pipe before the first surplus cell to the row end; missing cells mark the row's last character. Unparsed table-like text is excluded. | None |
| `descriptive-link-text` / MD059 | `prohibited_texts: ["click here", "here", "link", "more"]`. `[here](/map)`, `[Click-here!](/map)` and `[**more**](/map)` warn. The link text's source is lowercased and every character other than a letter or number separates words, so markup, punctuation and spacing are ignored; prohibited texts are normalised the same way. Character references stay as written. Links whose text contains code, HTML or an image, autolinks and raw HTML links are not judged. The finding covers the link text. | None |
| `footnote-undefined` | Requires `footnotes`; `[^missing]` warns when no matching definition exists. Selected footnote bodies are checked; other custom syntax remains opaque. | None |
| `frontmatter-duplicate-key` | Requires `frontmatter`; repeated mapping keys in the same path warn. The established key-only YAML/TOML profile remains supported; WP19 adds typed YAML flow mappings and nested sequences. | Existing duplicate-line removal requires review; expanded grammar has related locations without removal proposals |

Regex options use Swift's regex grammar, validated by the compiler; invalid
patterns are configuration issues. `ignored_pattern` matches the decoded
fragment **without** its leading `#`. The native heading-slug profile lowercases
Unicode letters/numbers/marks, retains `_`/`-`, drops other punctuation and maps
each ASCII space/tab to `-`; duplicate suffixes follow source order. IDs compare
encoded Unicode scalars, without canonical-equivalence normalisation. Reference
labels reuse the parser's full Unicode folding and ASCII whitespace policy.

The metadata rule is a declared mapping subset, not a YAML/TOML validator.
Aliases/anchors/tags, tab-indented YAML keys, TOML array tables,
multiline TOML strings and complex/unsupported quoted-key escapes cause an
`unsupported-syntax` skip with `incomplete-context`. Braces in quoted scalar
values/comments are ordinary text. No key is silently sorted or deduplicated.
The two extension rules are silently inapplicable when selected by the preset
without their extension; explicitly enabling them then produces a skip.
The newer [metadata rules](#front-matter-and-schema-rules) use the typed subset
below; the original key-only reader remains a fallback for previously accepted
inputs, including repeated TOML section declarations.

All findings/fixes have English/German messages and original-byte locations.
Always check `completeness`; cancellation or the 10,000-finding cap leaves a
partial report. Safe edits retain expected original bytes and must still be
applied against the supplied snapshot. Analysis performs no I/O or reparse.

### Core whitespace rules

**Unreleased, WP11a.** Six rules for tabs, blank lines, line endings,
indentation and spacing. None is in `.recommended`; `.consistent` adds
`final-newline`. All have the `gmsetzer.lint.` prefix, default warning severity
and the `whitespace` tag. MD010, MD012 and MD047 are accepted aliases; see [markdownlint aliases](#markdownlint-aliases).

| ID / reference | Defaults, example and exclusions | Advisory fix |
| --- | --- | --- |
| `hard-tabs` / MD010 | `code_blocks: true` (`false` also skips code spans), `ignore_code_languages: []` (fenced info word, ASCII case-insensitive), `spaces_per_tab: 1` (any non-negative number; a replacement over 4096 bytes is not proposed). Each run of tabs is one finding: `Harbor⇥Sound`. Opaque extension content such as front matter is excluded. | Replace the run with spaces: safe inside Markdown text; indentation, the tab after a list or quote marker, code (blocks and spans) and HTML need review |
| `multiple-blank-lines` / MD012 | `maximum: 1`. Each blank line beyond the maximum is one finding, also at the document start or end; whitespace-only lines are blank, and the empty line after a final line ending counts, so `Harbor⏎⏎` already has two. Lines inside code blocks and opaque content such as front matter are excluded; HTML blocks are checked. | Remove the line, safe; for the empty last line the ending of the last permitted blank line is removed; inside HTML blocks review is required |
| `final-newline` / MD047 | A document whose last line has content must end with LF, CRLF or CR; a last line of only spaces or tabs is accepted. The finding covers the last line. Extra blank lines at the end belong to `multiple-blank-lines`. | Append the document's first line ending (LF if none), safe outside opaque content |
| `line-ending-style` | `style: "consistent"` (follow the first line ending), `"lf"` or `"crlf"`. Each differing line ending is one finding; a lone CR differs from LF and CRLF. | Replace the line ending, safe outside opaque content |
| `indentation-character` | `style: "consistent"` (the first indented line decides), `"spaces"` or `"tabs"`; `code_blocks: false`. Only leading whitespace of non-blank lines counts. Tab style allows fewer than four alignment spaces after the tabs. HTML and opaque content are excluded. | Rewrite the run with the same tab-stop-4 width, safe outside code; in code it needs review |
| `multiple-consecutive-spaces` | Two or more spaces between non-space characters inside Markdown text nodes, also in headings, link text and table cells. Indentation, line ends and hard breaks, code, HTML, link destinations/titles and table padding are excluded. | Replace with one space, safe |

A safe whitespace fix keeps the document structure and its displayed text:
the rendered HTML is unchanged except for whitespace that browsers collapse
outside preformatted content. Code content is never changed by a safe fix.

### Text hygiene rules

**Unreleased, WP11b.** Nine opt-in rules for typography, encoding and
document integrity. None is in a preset and none has a foreign alias.
Every proposed edit changes visible text or bytes, so all fixes are
review-required; the encoding/integrity rules that cannot know the intended
text offer no fix. "Markdown text" means parsed text nodes outside autolinks,
so code, HTML, link destinations, markers and indentation are excluded.

| ID | Defaults, example and exclusions | Advisory fix |
| --- | --- | --- |
| `character-spacing` | `no_space_before: ",.;:!?)]’”"`, `no_space_after: "([‘“"`, `fullwidth: true` (no whitespace around fullwidth forms and CJK punctuation), `dashes: false` (en/em dash). `Harbor , Sound` warns. Whitespace at a line start is indentation. | Remove the whitespace run, review |
| `cjk-latin-spacing` | A Han, Hiragana, Katakana or Hangul letter touching an ASCII letter or digit inside one text span: `日本語english`. Punctuation, fullwidth forms and node boundaries (code spans, emphasis, links) are not checked. | Insert one space, review |
| `ellipsis-character` | Exactly three dots: `Wait...`. Longer runs, an escaped first dot and autolinks are excluded. | Replace with `…`, review |
| `hyphenated-line-break` | A letter, `-` or U+2010 and a soft line break followed by a lowercase letter: `pre-⏎sent`. Hard breaks, `--` and code are excluded. | Join the words, review (real compounds exist) |
| `invalid-utf8` | Each maximal invalid UTF-8 subpart (Unicode Table 3-7), anywhere in the bytes; the message names the bytes, e.g. `0xE2 0x82`. | None; bytes are never rewritten |
| `invisible-characters` | `strict: false`, `allowed: []` (`U+XXXX`; other entries are ignored). Controls other than tab and line endings always warn. Format and default-ignorable characters warn at a line start or end, next to whitespace or next to another invisible character; inside a word they are left alone. A variation selector after a visible base and a joiner inside an emoji are presentation. The byte-order mark at offset 0 is excluded; code and front matter are checked. | Remove the character, review |
| `mojibake` | `ignored: []` (exact source sequences), `code_blocks: false`. Scalars that, read back as Windows-1252 bytes (Latin-1 for its five undefined bytes), form a valid multi-byte UTF-8 sequence: `CafÃ©`, `â€“`. Adjacent sequences form one finding. This is a heuristic; legitimate text can match. | Replace with the decoded text, review |
| `merge-conflict-markers` | Seven or more `<` at a line start, alone or followed by a space or tab, opens a conflict and always warns; `\|`-base, `=`-separator and `>`-close markers warn only inside an open conflict, so a setext underline is not a marker. Code and front matter are checked. | None |
| `unclosed-html-comment` | An HTML comment block without `-->` (it then hides the rest of its container) and a literal `<!--` in Markdown text (which is then published). `<!-->` and `<!--->` are closed; escaped openers and code are excluded. | None; the closing position is the author's decision |

### Length rules

**Unreleased, WP12.** Two opt-in rules; neither is in a preset and neither
offers a fix. Lengths count **visible characters** (owner decision, 4 December
2026): extended grapheme clusters of the decoded text, so `é` counts once
whether it is stored precomposed or as `e` plus a combining accent, and a
joined emoji counts once. A tab and each maximal invalid UTF-8 subpart count
as one character; a line ending and a leading byte-order mark do not count.
Display width in a consumer's font is not measured; a column mode for wide
CJK characters is deferred.

| ID | Defaults, example and exclusions |
| --- | --- |
| `line-length` | `line_length: 80`; `heading_line_length` and `code_block_line_length` default to 0, which uses `line_length`; `code_blocks`, `tables`, `headings: true` include those lines; `strict`, `stern: false`. By default a line is reported only when it has a space or tab at or after its limit-th character, so long words and URLs pass; `stern` reports a long line with a space or tab anywhere; `strict` reports every long line. Reference definitions and front matter are exempt; lines whose inline content is only bracketed links or images, possibly inside emphasis, are exempt unless `strict`. Code block lines include their fences. The finding covers the characters after the limit. |
| `heading-length` | `maximum: 60` characters of heading text: markup, link destinations and the closing sequence do not count. The finding covers the heading without its line ending. |

Native `line-length` counts graphemes and protects decoded-source boundaries.
The qualified `markdownlint/MD013` selector instead selects UTF-16 counting,
reference-definition/link exemptions and the foreign option defaults. An omitted
heading/code limit inherits `line_length`; an explicit value remains independent.
See [the compatibility profile](#markdownlint-aliases).

### Heading spacing rules

**Unreleased, WP13a.** Six rules with the `gmsetzer.lint.` prefix and default
warning severity. None is in `.recommended` or `.consistent`; the four verified
mappings MD019, MD021, MD022 and MD023 join `.markdownlint`. Tabs count as
whitespace separators. The three 1.0 rules and parser behaviour are unchanged.

| ID / reference | Defaults, example and exclusions | Advisory fix |
| --- | --- | --- |
| `atx-heading-missing-space` / MD018 | `#Harbor` at a physical line start warns; a leading BOM is ignored. Indented or container-prefixed lines, empty markers and lines ending in a hash belong outside this check. Code blocks/spans, HTML and opaque extension content are excluded. | Insert a space after the opening run, review required |
| `atx-heading-multiple-spaces` / MD019 | Parsed open ATX headings with more than one separator: `#  Harbor`, including empty headings. Extra indentation and container prefixes do not count as opening separators. | Replace the separator run with one space, safe |
| `closed-atx-heading-missing-space` / MD020 | A suspected closed heading at a physical line start with either separator missing: `#Harbor#`, `# Harbor#`. The same protected regions and prefix exclusions as MD018 apply; escaped terminal hashes are excluded. Both missing sides produce one finding. | Insert the missing separator(s), review required |
| `closed-atx-heading-multiple-spaces` / MD021 | Parsed headings with a recognised closing run: `#  Harbor  #` produces one finding for each extra separator run. Whitespace after the closing hashes does not count. | Replace each separator run with one space, safe; empty closed headings can offer the same edit for both findings |
| `blank-lines-around-headings` / MD022 | `include_front_matter: false`, `lines_above: 1`, `lines_below: 1`. Require at least that many blank lines on either side of parsed ATX and setext headings, except at document boundaries. Each side can be an integer or a list for levels 1–6; omitted levels use 1, 0 requires no blank lines and -1 disables that side. Empty quote-marker lines count as blank. Selected front matter is ignored unless `include_front_matter` is true. Each deficient side is one finding, with the heading's first line as its source range. | None |
| `heading-indentation` / MD023 | Parsed headings have no extra indentation after required list/quote prefixes: `> # Harbor` passes, `>   # Harbor` warns. For setext headings only the first text line is checked. Four leading spaces that parse as code are not headings. | Remove only the extra indentation, safe |

Findings use original UTF-8 bytes, including nested container prefixes and all
three line-ending forms. MD019/MD021 mark the separator characters beyond the
first; MD023 marks the extra indentation. Suspected malformed spellings remain
literal Markdown until the caller explicitly applies a review-required fix.

The independently authored 102-case corpus is compared with markdownlint 0.42.2:
98 cases match, four deliberately differ. Native MD018/MD020 checks protect
multiline code spans; MD020 also recognises even backslash runs and marks the
complete Unicode scalar before closing hashes rather than splitting an emoji's
UTF-16 pair. WP24 implements those differences in the separately selected foreign profile;
the native IDs retain their behavior. The other four mappings are verified for options
and findings, not fixes. See the [executed receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json).

### Heading style and structure rules

**Unreleased, WP13b.** Five rules with the `gmsetzer.lint.` prefix and default
warning severity. `heading-style` joins `.consistent`; none joins
`.recommended`. All five mappings (MD003, MD025, MD026, MD036, MD041) are
verified and join `.markdownlint`. The three 1.0 rules, `heading-increment` and
parser behaviour are unchanged.

| ID / reference | Defaults, example and exclusions | Advisory fix |
| --- | --- | --- |
| `heading-style` / MD003 | `style: consistent`; also `atx`, `atx_closed`, `setext`, `setext_with_atx`, `setext_with_atx_closed`. A heading spanning its underline is setext; an ATX heading with a closing run after whitespace is closed, including empty `# #`; `# Harbor \#` and `# Harbor#` stay open. `consistent` requires exactly the first heading's style, so a setext document also flags `### Bay`. The `setext_with_atx` styles require setext for levels 1–2 and open or closed ATX from level 3. Every parsed heading counts, including those in quotes and lists. | None |
| `single-top-level-heading` / MD025 | `level: 1`, `front_matter_title: ^\s*title\s*[:=]`. Applies when the first top-level block (after front matter and HTML blocks holding only comments) is a heading of `level`, or when selected front matter has a matching title line (ignoring case); then every further heading of that level warns, nested ones included. Preamble text, a quote or an HTML `<h1>` first leaves the rule inactive. An empty pattern disables the title inference. | None |
| `heading-trailing-punctuation` / MD026 | `punctuation: .,;:!。，；：！`; `?` is allowed by default and an empty string allows everything. The last content line of ATX and setext headings is checked from its source, so `# Harbor\.` warns while `` # Harbor `x.` `` does not. A final `&name;`, `&#digits;` or `&#xhex;` reference is never punctuation. The range covers the run of marks and any whitespace before it, in complete Unicode scalars. | Remove that run, review required |
| `emphasis-as-heading` / MD036 | `punctuation: .,;:!?。，；：！？`. A top-level, single-line paragraph whose whole line is one emphasis or strong span of plain text warns: `**Harbor**`. Nested inlines, escapes and character references, text beside it, indentation or trailing spaces, containers and text ending in a mark are exempt; trailing HTML comments are tolerated. | None |
| `first-line-heading` / MD041 | `allow_preamble: false`, `front_matter_title` as above, `level: 1`. The first top-level block, skipping front matter and comment-only HTML blocks, must be a heading of `level` or an HTML block starting with that `<h1>`–`<h6>` tag (any case, attributes allowed). A matching front-matter title satisfies the rule; empty documents pass. With `allow_preamble`, the first top-level heading or HTML heading block is checked instead, nested headings are ignored and a document without one passes. The finding marks the first line of the offending block. | None |

The independently authored 114-case corpus is compared with markdownlint
0.42.2 and every case matches. MD026 is compared by line, UTF-16 column and
length; the other four rules are compared by line because the reference gives no
range. Front-matter title cases need the `frontmatter` extension. Options and
findings are verified, fixes are not compared. See the
[executed receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json).

### List rules

**Unreleased, WP14.** Fifteen opt-in rules share cached facts from parsed lists;
no syntax-token collection or reparse is needed. The parser and the three legacy
rules are unchanged. `unordered-list-marker` and `ordered-list-prefix` join
`.consistent`; none of these rules joins `.recommended`.

All rules address original UTF-8 bytes, including BOM, Unicode and LF/CRLF/CR.
Code, HTML and opaque extension contents do not become lists. Checkbox checks
read literal `[ ]`, `[x]` and `[X]` at the start of parsed paragraph items,
including quoted items; they do not enable task-list grammar. An escaped box,
a code span or indented code is excluded. No foreign parity is claimed for the
nine rules without a markdownlint reference.

When a document contains lists inside selected footnote definitions,
`list-indent-consistency`, `unordered-list-indent`, `list-content-indent`,
`top-level-list-indent` and `blank-lines-around-lists` report
`unsupported-syntax` through `skippedRules`, with `incomplete-context`, before
emitting findings. Those definition projections lack per-line column origins;
raw physical columns would cause false warnings. Other list checks still run.

| Canonical suffix / reference | Defaults and scope | Advisory fix |
| --- | --- | --- |
| `unordered-list-marker` / MD004 | `style: consistent`; also `asterisk`, `plus`, `dash`, `sublist`. Consistent follows the first bullet in the document. Sublist retains one marker per list depth, distinct from its parent; a repeated parent marker expects the next marker in the `*`, `-`, `+` cycle. | Replace marker, review required: changing it can merge adjacent lists |
| `list-indent-consistency` / MD005 | Align siblings at the first marker's left edge. Ordered markers may instead align at the right edge; the first differing marker selects one alignment for the whole list. | None |
| `unordered-list-indent` / MD007 | `indent: 2`, `start_indented: false`, `start_indent: 2`; the latter applies only when start indentation is enabled. Check bullet lists only when all their list ancestors are unordered. Explicit quote prefixes are structural; tabs use four-column physical stops. Large option products saturate at `Int.max`. | None |
| `ordered-list-prefix` / MD029 | `style: one_or_ordered`; also `one`, `ordered`, `zero`. Each list starts at 1, or at 0 when its first number is 0. With inference, a second marker of 1 selects repeated ones, except for a zero-started sequence. Values ignore leading zeroes. | Replace digits, preserving existing zero padding, review required |
| `list-marker-space` / MD030 | `ul_single`, `ol_single`, `ul_multi`, `ol_multi` each default to 1 column. Loose lists and lists with any multiline item use multi throughout; nested lists count as multiline content. Empty markers are exempt. Tabs expand at physical stops; quote prefixes do not count as gap columns. | Replace gap with spaces, review required; no allocation above 4096 spaces |
| `blank-lines-around-lists` / MD032 | Require blank lines before and after each outermost list, except at document boundaries or selected front matter. Quote-only lines count as blank; nested lists need no internal separator. Lazy continuation belongs to the list. Each missing side marks the boundary line, so a one-line list can have two findings. | None |
| `checkbox-character` | `style: consistent`; also `lowercase`, `uppercase`. Follow the first checked box's case; unchecked boxes do not establish case. | Replace checked character, review required |
| `checkbox-content-indent` | `spaces: 1` column after a checkbox. Boxes without following content are exempt; tabs use physical stops. | Replace gap, review required; no allocation above 4096 spaces |
| `duplicate-list-markers` | Report a child list starting on its parent's marker line, or a repeated literal checkbox. Such nesting can be intentional. | Remove the repeated marker and following gap, review required |
| `empty-list-item` | Report items with no blocks or with only a literal task checkbox. A nested list, code block, reference definition or continuation is content. | None |
| `list-content-indent` | `allow_lazy: true`. Direct paragraph continuation and later paragraph lines align to the item's content column; legal under-indentation is allowed by default. Nested blocks, code and the first line's checkbox spacing are excluded. | None |
| `list-item-spacing` | `style: consistent`; also `compact`, `spaced`. Each list's first sibling gap establishes consistency. Spaced requires at least one blank line; blanks inside an item do not establish sibling spacing. | None |
| `non-markdown-bullet` | Literal `•`, `‣`, `◦`, `⁃` at a paragraph line start followed by whitespace, including container projections. Escapes, code and HTML are excluded. | Replace symbol with `-`, review required |
| `ordered-list-delimiter` | `style: consistent`; also `dot`, `parenthesis`. Follow the first ordered delimiter across lists and nesting. | Replace delimiter, review required |
| `top-level-list-indent` | Outermost lists have no extra indentation after enclosing quote prefixes; nested lists are exempt. | None |

Every offered correction needs review; none is advertised as preserving list
structure or rendered meaning. The 187 own cases include tight/loose/nested/empty
lists, tasks, tabs, source projections, literal exclusions and large options.
Ninety-five cases execute against pinned markdownlint 0.42.2: 89 match normalised
findings; six retain differences in tab geometry (one has the same location
but different measured indentation). MD004, MD029 and MD032 are accepted;
WP24 provides their character-based geometry in the separate foreign profile.
Native tab-stop geometry stays unchanged.
Fix parity has not been compared. See the [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json).

### Quote and inline style rules

**Unreleased, WP15.** Fifteen opt-in rules cover quotes, emphasis, strikethrough,
thematic breaks, hard breaks and conservative typography. `emphasis-marker` and
`strong-marker` join `.consistent`; `.recommended` keeps twelve members. These
checks use the existing parse and original UTF-8 bytes; no parser grammar is
enabled or changed. Quote depth is counted with interval endpoints, rather
than an ancestor array per line, so deeply nested lazy continuations retain
linear fact storage. Explicit prefix scans are bounded by parsed quote depth;
`>` inside quoted code cannot become an extra quote owner.

| Canonical suffix / reference | Defaults and scope | Advisory fix |
| --- | --- | --- |
| `blockquote-indentation` / MD027 | `list_items: true`. At most one whitespace column after an explicit quote marker before nonempty content. Code/HTML and required list-continuation padding are excluded. `false` also excludes list opening lines. Tabs use physical four-column stops. | Replace the gap, review required |
| `blank-line-in-blockquote` / MD028 | Each blank line separating adjacent sibling quotes warns, including nested quotes. A text or HTML-comment sibling separates them; marked blank lines within one quote pass. | None |
| `thematic-break-style` / MD035 | `style: consistent`; an empty string also infers the first spelling. An explicit string sets exact spelling. Leading indentation is ignored; trailing whitespace counts. Setext underlines and code do not count as thematic breaks. | Replace spelling only when the target is valid thematic-break syntax and at most 4096 bytes; review required |
| `space-in-emphasis` / MD037 | Detect paired unparsed single/double `*` or `_` runs with internal spaces/tabs in contiguous literal text on one line. Require nonblank content; do not pair across code, parsed markup or line boundaries. | Remove both inner gaps together, review required |
| `emphasis-marker` / MD049 | `style: consistent`; also `asterisk`, `underscore`. Infer from the first parsed emphasis. Asterisks remain required when either outer boundary touches a Unicode letter or number. Strong style is independent. | Replace opening and closing markers together, review required |
| `strong-marker` / MD050 | Same style options and Unicode word-boundary policy as emphasis, with an independent first occurrence and double markers. | Replace both markers together, review required |
| `strikethrough-marker` | `style: consistent`; also `single`, `double`. Follow the first parsed GFM strikethrough width; grammar selection remains the caller's responsibility. | Replace both tilde runs together, review required |
| `ambiguous-emphasis` | Unconsumed runs of at least three `*` or `_` in literal visible inline text. Valid parsed nested emphasis, escaped runs, code and autolink URLs are excluded. This is a conservative authoring hint, not a claim that the parser is nondeterministic. | None |
| `hard-break-spaces` | `spaces: 2` (minimum 2). Report only parsed space-based hard breaks above that count; backslash breaks and ordinary trailing spaces are exempt. Large configured maxima do not allocate replacements. | Trim to the configured count, safe: the existing hard break remains |
| `line-continuation-break` | `style: spaces`; also `backslash`. Each soft break within paragraph content needs a hard break; headings and existing hard breaks are excluded. Existing trailing whitespace is replaced, retaining original CR/LF/CRLF. | Propose a hard break, review required because rendering changes |
| `excessive-emphasis` | `maximum_percentage: 50`, `minimum_characters: 20`. Count non-whitespace Unicode scalars in parsed paragraph text; emphasis/strong descendants count once, including nested spans. Code and markup are excluded. Compare strictly above the threshold, with overflow-safe integer arithmetic. This is a defined metric, not linguistic evaluation. | None |
| `quote-and-dash-style` | `style: ascii`; also `typographic`. ASCII flags curly quotes U+2018–U+201F and en/em dashes in visible text, suggesting straight quotes or one hyphen. Typographic only flags isolated same-line pairs of straight quotes and spaced runs of two/three hyphens, suggesting curly pairs or en/em dashes. Apostrophes inside words, escapes and autolink URLs are excluded from typographic inference. | Replace characters; typographic quote pairs form one proposal, review required |
| `blockquote-lazy-continuation` | Every paragraph content line has all enclosing explicit quote markers. Legal lazy continuation produces one finding per physical line, without changing parsing. Code is excluded. | None |
| `blank-lines-around-blockquotes` | Require blank lines at sibling boundaries of outermost quotes; nested quotes and document/parent edges are exempt. A selected front-matter block is not a missing separator. Lazy text remains quote content. | None |
| `blank-lines-around-thematic-breaks` | Require blank lines at sibling boundaries of parsed thematic breaks, including containers. Document/parent edges and selected front matter are exempt. | None |

Marker-style violations produce two findings, one at each original delimiter;
each offers the same complete paired edit, retaining projected prefixes,
BOM/Unicode and line endings. Every edit needs review except trimming excess
spaces from an already parsed hard break. Low-level edits bind the exact edited
bytes; the [batch planner](#batch-fix-planning-and-fix-all) additionally checks the
complete snapshot.

`blockquote-indentation` and `blockquote-lazy-continuation` explicitly report
`unsupported-syntax` / `incomplete-context` when the document contains quotes
inside selected footnote definitions, whose projections lack per-line prefix
origins. They emit no findings from a guessed physical-column model. Other
quote/inline rules remain available there.

The 173 independently authored cases include 85 pinned markdownlint executions:
78 match normalised findings and seven deliberately differ. MD035 is accepted.
MD027 protects empty quote lines; MD028 also checks nested sibling separators;
MD037 requires nonblank, same-line literal content and does not pair across
code; MD049/MD050 use Unicode intraword boundaries. Those five aliases stay
blocked, with separate option/finding/fix parity. The quote-tab case is native
only: pinned markdownlint rejects its own MD027 range for that input. No other
foreign-reference parity or upstream fix parity is claimed. See the
[receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json).

### Code, HTML and extension rules

**Unreleased, WP16.** Fifteen opt-in rules cover parsed code, HTML and supported
extension boundaries. `code-block-style` and `code-fence-marker` complete the
eight additions in `.consistent`; `.recommended` keeps twelve members. Shared
code facts use original source segments to distinguish fences from indented
code, including partly consumed tabs and quoted/list projections. Contents
remain opaque except to the explicitly selected code rules below. No code,
shell command, HTML or TeX is executed.

| Canonical suffix / reference | Defaults and scope | Advisory fix |
| --- | --- | --- |
| `shell-prompt-without-output` / MD014 | Every nonblank content line of a parsed code block must start with `$`, whitespace and further content. Any other nonblank line counts as output and exempts the block. The language label is irrelevant. | Remove each prompt and its first whitespace separator, review required |
| `blank-lines-around-fences` / MD031 | `list_items: true`. Require blank lines at sibling boundaries; document/parent edges and selected front matter are exempt. `false` excludes fences in list items. | None |
| `inline-html` / MD033 | `allowed_elements: []`, `table_allowed_elements: []`; names ignore ASCII case. Check parsed opening tags; table allowances require containment in a parsed table. Comments, attributes and raw-text bodies are protected. | None |
| `space-in-code-span` / MD038 | Excess ASCII edge spaces in parsed code spans. One space on each side and all-space content are preserved, including normalised line endings. Retain padding needed for a literal backtick at an edge. | Remove excess spaces with a complete paired edit when needed, review required because visible code can change |
| `fenced-code-language` / MD040 | `allowed_languages: []` allows any language; names are case-sensitive. `language_only: false`; when true, reject extra info words, ignoring surrounding whitespace. Native `default_language: ""` offers no guess. | Fill a missing language only with an explicitly configured, allowed ASCII language token of at most 4096 bytes; review required |
| `code-block-style` / MD046 | `style: consistent`; also `fenced`, `indented`. The first parsed regular code block establishes consistency; opaque extension blocks do not. | None |
| `code-fence-marker` / MD048 | `style: consistent`; also `backtick`, `tilde`. Follow the first fence marker. | Change opening and closing markers together, extending past body delimiter runs where necessary, up to 4096 bytes. No proposal for an unclosed block or backticks in an info string when switching to backticks; review required |
| `unclosed-code-fence` | Require an explicit closing fence, also at parent boundaries. CommonMark's implicit closure remains valid parser syntax. | None |
| `nested-code-fence` | Conservative warning for a body line with info that starts with at least the outer fence's number of matching markers within the three-column fence indentation limit; a later closer could terminate the outer block early. Tab-ambiguous candidates are excluded. | None |
| `markdown-in-html` | Standalone Markdown-looking lines in parsed block-tag/complete-tag HTML blocks: heading/list/quote prefixes, paired strong markers or a Markdown link. Tags, attributes, comments and script/style/textarea/title/pre bodies are excluded. No second Markdown parse. | None |
| `toc-directive-literal` | `directives: ["[TOC]", "[[TOC]]", "[[_TOC_]]", "{:toc}"]`, ignoring ASCII case. Match an entire trimmed paragraph source line outside code, HTML, custom nodes and resolved links. | None; no TOC is generated |
| `callout-type` | Requires selected `callouts`. `allowed_types` defaults to all 27 built-in styles and aliases, ignoring ASCII case. Unknown types remain legal parser syntax. | None |
| `blank-lines-around-math` | Requires selected `math`. Check parsed display/fenced blocks at sibling boundaries, with parent/document/front-matter exemptions. | None |
| `math-block-delimiter-lines` | Requires selected `math`. Warn on parsed single-line dollar display blocks; inline and fenced math are excluded. | None |
| `flavor-compatibility` | `target: commonmark`; also `gfm`. `allowed_extensions: []` can allow `table`, `tasklist`, `strikethrough`, `autolink`, `frontmatter`, `footnotes`, `math`, `alerts`, `callouts`. Report known parsed features unavailable in that target. Standard angle autolinks belong to CommonMark. | None; this is a feature check, not a renderer-fidelity guarantee |

Declared MDX, JSX, directives, Quarto, Slidev, Dataview or Obsidian inline-tag
grammars in `LintContext` make these WP16 rules skip with `unsupported-syntax`
and `incomplete-context`. A parsed fence with braced info, such as
`{python label}`, likewise makes the WP16 family skip: foreign attributes and
executable chunks are not interpreted as language words. Callers must declare
foreign grammars; the rules do not infer them from arbitrary prose. Unknown
callout/math payload shapes also skip explicitly rather than passing silently.

The shared HTML facts now preserve script/style/textarea/title raw-text state
across separate inline HTML nodes in source order. Tag-like text inside those
bodies does not become an image or opening-element finding. Markdown-in-HTML
groups tags by owning block once, avoiding a scan of all tags for every block.
This changes raw-text handling shared with the existing HTML image/link checks.

The 183 independently authored cases include 90 pinned markdownlint executions:
88 match normalised findings and two retain the raw-text protection difference
for MD033. MD014, MD031, MD038, MD046 and MD048 are accepted. MD033's option
profile is verified but findings differ. MD040's upstream-option findings match;
its extra native `default_language` makes option parity differ, so that alias
also stays blocked. Every upstream option is exercised; fixes have not been
compared. All new fixes require review and retain exact edited-byte
preconditions. See the [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json).

### Link, reference and image rules

**Unreleased, WP17.** Seventeen opt-in rules cover parsed links, images,
reference definitions and literal URLs; no preset changes. Shared link facts
only locate the source spelling of nodes the parser already recognised; they
never recognise a new link, resolve a destination or open a network
connection. Reference labels match as CommonMark requires: Unicode case
folding and whitespace collapsing, with escapes and entities compared as
written, so `[a&amp;b]` and `[a&b]` are different labels.

| Canonical suffix / reference | Defaults and scope | Advisory fix |
| --- | --- | --- |
| `bare-url` / MD034 | HTTP(S), `www.` and email addresses in parsed autolinks or literal text. Code, HTML, link/image contents and possible reference labels are protected; other schemes such as `ftp://` are out of profile. | Wrap HTTP(S) and email addresses in angle brackets, review required |
| `reversed-link` / MD011 | Same-line literal `(text)[destination]` pairs without nested brackets or parentheses; footnote-like labels, parsed links, code and HTML are excluded. | Swap both bracket pairs when the target has no whitespace or backslash, review required |
| `link-text-whitespace` / MD039 | ASCII edge whitespace inside parsed link text; images and autolinks are excluded. | Remove both gaps together, review required |
| `link-image-style` / MD054 | `autolink`, `inline`, `full`, `collapsed`, `shortcut`, `url_inline`, all `true`. Bare GFM URLs belong to `bare-url`; `url_inline` covers absolute HTTP(S) links whose text equals their destination and which have no title. | None |
| `shortcut-reference` | Resolved shortcut reference links and images; unresolved literal brackets do not count. | None |
| `unneeded-full-reference` | A resolved full reference whose source label and explicit reference normalise to the same label. | Remove the repeated reference label (`[x][x]` to `[x][]`), review required |
| `link-title-style` | `style: consistent`; also `double`, `single`, `parenthesis`. Link, image and definition titles; consistency follows the first title delimiter. | Change both delimiters when the title contains neither new delimiter, review required |
| `link-destination-whitespace` | Leading or trailing whitespace in decoded link, image and definition destinations, including percent-encoded UTF-8. Reference links are reported once, at their definition. | Trim literal ASCII edge whitespace, review required |
| `link-confusables` | `characters`: a finite list of delimiter lookalikes, invisible and bidi controls and Cyrillic lookalikes; an empty list disables findings. Checks decoded, percent-decoded destinations, reporting reference links at their definition. Not a complete Unicode confusables, IDNA or phishing check. | None |
| `reference-like-url` | An inline destination that normalises to an existing definition label. | None |
| `definition-case` | Decoded definition labels use lowercase Unicode spelling. | Lowercase a contiguous plain label when CommonMark label identity is kept, review required |
| `definition-spacing` | Decoded definition labels have no edge or repeated whitespace. | Collapse a contiguous plain label when CommonMark label identity is kept, review required |
| `definition-sort` | Adjacent sibling definitions sort by the UTF-8 bytes of their normalised labels; other siblings split groups. | None; definitions are never moved |
| `duplicate-definition` | Later definitions of the same label, with the first as a related location. First-definition resolution is unchanged. | None |
| `duplicate-defined-url` | Distinct labels with the same decoded destination bytes; case, percent spelling and Unicode normalisation stay distinct. | None |
| `final-definition` | After a definition, only further sibling definitions, a heading or the container end may follow. | None; nothing is moved |
| `heading-anchor-collision` | Repeated unsuffixed bases in the native GitHub-style slug profile; other renderers' anchor policies are not inferred. | None |

Declared MDX, JSX, directives, Quarto, Slidev, Dataview or Obsidian inline-tag
grammars make these rules skip with `unsupported-syntax` and
`incomplete-context`, as for the code and HTML rules.

The 221 independently authored cases include 82 pinned markdownlint
executions: 81 match normalised findings. MD034, MD039 and MD054 are accepted.
The native MD011-related behavior remains distinct: a resolved shortcut reference such as `[map]` in
`(Harbor)[map]` is a real link, so the text before it is not reversed syntax,
while markdownlint matches the bracket pattern textually. Every upstream option
is exercised; fixes have not been compared. See the
[receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json).

### Table and footnote rules

**Unreleased, WP18.** Thirteen opt-in rules cover parsed GFM tables and
footnotes; no preset changes. Table rules read each row's physical line: the
header row, the delimiter row (which is not a tree node) and the body rows,
including lazy rows that GFM adds to a table without a blank line. Unescaped
pipes divide cells; `\|` is content. The five footnote rules need the
`footnotes` extension and are skipped with `missing-extension` without it.

| Canonical suffix / reference | Defaults and scope | Advisory fix |
| --- | --- | --- |
| `blank-lines-around-tables` / MD058 | A blank line, inside the same quote markers, between a table and the lines before and after it. Lazy text after a table belongs to it; document edges, front matter and whole-line HTML comments are exempt. | Insert a blank line that repeats quote markers and the line ending, review required; none when a list marker shares the table's line |
| `table-pipe-style` / MD055 | `style: consistent` takes the first table's header row for the document; also `leading_only`, `trailing_only`, `leading_and_trailing`, `no_leading_or_trailing` and `per_table` (each table's header row). Reports the first or last character of each row that differs. | None |
| `table-column-style` / MD060 | `style: any` accepts a table that is aligned, compact or tight and otherwise reports the closest style; `aligned_delimiter: false`. Aligned pipes share the header pipes' display columns up to the table's right edge, where wide East Asian characters and emoji presentation sequences count two columns and tabs, controls and nonspacing/enclosing marks none. Compact cells have one space of padding and tight cells none; edges without a pipe are not padded. | Insert, shorten or remove padding, safe; none for alignment or where removing a space would escape a pipe |
| `hidden-table-cell` | Body cells beyond the header width, which GFM drops. | None |
| `orphaned-table-rows` | Paragraph lines that start and end with an unescaped pipe: rows without header and delimiter row, or rows cut off from their table by a blank line. | None |
| `table-header-formatting` | Emphasis, strong emphasis and strikethrough in header cells. | Keep the formatted text and drop its markers, review required |
| `table-indentation` | Rows that do not start at their container's content edge; a delimiter row is checked when it repeats the header row's container prefix. | Remove the indentation, review required |
| `table-sort` | `column: 1`, `order: ascending` (or `descending`). Two decimal numbers compare numerically, other cells by Unicode-lowercased scalar order; missing cells are empty. | None; rows are never moved |
| `footnote-unused` | Footnote definitions whose normalised label no reference uses. | None |
| `empty-footnote-definition` | Footnote definitions without content. | None |
| `footnote-definition-order` | Used definitions follow the order of their first references; unused and repeated definitions are ignored. | None; definitions are never moved |
| `footnote-label-sequence` | Numeric labels count 1, 2, 3 in the order of their first references; named labels are neither checked nor counted. | None; nothing is renumbered |
| `footnote-after-punctuation` | A reference directly before `.`, `,`, `;`, `:`, `!` or `?`. | Move the punctuation before the whole run of adjacent references, review required; none after other punctuation |

Declared foreign grammars make these rules skip with `unsupported-syntax` and
`incomplete-context`, as for the link rules. The punctuation rule also explicitly
skips source-free footnote references supplied by a programmatic tree, so
following adjacent references always moves backwards through nonempty ranges.
Alignment groups valid UTF-8 by extended grapheme cluster, including joined
emoji, keycaps and skin-tone sequences. Nonspacing/enclosing marks contribute
no width; spacing vowel signs retain their columns. Malformed bytes are counted
individually without changing their source coordinates.

The 112 independently authored cases include 84 pinned markdownlint
executions, and all 84 match the normalised findings with their ranges. MD055,
MD058 and MD060 are accepted. Every upstream option is exercised; fixes have
not been compared. See the [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json).

### Front matter and schema rules

**Unreleased, WP19.** Thirteen opt-in rules require the `frontmatter` parser
extension and matching `LintContext.extensions`; no preset changes. All IDs
have the `gmsetzer.lint.` prefix. The parser and HTML renderer still retain
opaque front matter; these analysis rules decode a bounded data view without
changing the Markdown tree. Unsupported or duplicate data makes these rules
skip with `unsupported-syntax` and `incomplete-context`, rather than treating
it as an empty mapping. `frontmatter-duplicate-key` separately reports duplicates.
Declared foreign grammars are unsupported, as for the table rules.

| Canonical suffix | Defaults and scope | Advisory fix |
| --- | --- | --- |
| `blank-line-after-frontmatter` | Blank line before following Markdown; EOF exempt. | Insert the original line ending, review required |
| `frontmatter-blank-lines` | `maximum: 0` blank lines at each metadata edge; interior lines and comments are retained. The tail of a final YAML block scalar is protected. | Remove excess edge lines, review required |
| `frontmatter-key-order` | `keys: []`, `order: []`, `case_sensitive: true`. Priority names first, then UTF-8 lexical order within each selected mapping; optional locale-free Unicode lowercase. | None; keys are never moved |
| `frontmatter-array-order` | `keys: []`, `order: ascending`, `case_sensitive: false`. Scalar arrays sort null, booleans, numbers, strings, then by value; integers compare exactly. `descending` reverses the order. Selected collection elements are unsupported. | None; values are never moved |
| `frontmatter-array-style` | `keys: []`, `style: consistent` follows the first selected nonempty array; also `flow` or YAML `block`. Empty arrays remain flow; TOML has no block arrays. | Bounded value-preserving proposals when source layout/comments permit, review required |
| `frontmatter-duplicate-array-value` | `keys: []`. Typed equality ignores object member order, source annotations and integral numeric spelling; decoded string/key bytes remain distinct. | None; values are never deduplicated |
| `frontmatter-required-fields` | `fields: ["title"]`, `allow_empty: false`, `defaults: []`. Missing, null, whitespace-only string and empty collection values warn; false and zero are nonempty. | Only explicit `{field, value}` string defaults; no invented values or nested containers, review required |
| `frontmatter-tag-format` | `keys: ["tags"]`, `style: no_hash`; also `hash`. Fields must be strings or string arrays. Multiple leading hashes normalise to zero or one; a hash-only value gets no empty-tag proposal. | Quote the corrected decoded string, review required |
| `frontmatter-value-escaping` | `keys: []`, `style: consistent`; also `plain`, `single`, `double`. Follow the first selected string's spelling; block scalars are protected. Quotes required for type/syntax remain; TOML strings remain quoted. | Change scalar spelling, review required |
| `frontmatter-title` | `key: title`; exact `LintContext.expectedTitle`, without filename/heading inference. | Replace a simple scalar or insert a root YAML field; pure case changes require `caseChange`, review required |
| `frontmatter-title-alias` | `key: aliases`, `case_sensitive: true`. String/list contains `expectedTitle`; optional Unicode lowercase comparison. | Retain aliases and add the supplied title, review required |
| `frontmatter-timestamp` | `key: updated`; exact `LintContext.expectedTimestamp`. The host supplies already formatted text; no clock/timezone conversion. | Replace a simple scalar or insert a root YAML field; `clockEdit` consent, review required |
| `document-schema` | `LintContext.schema` validates the instance described below. | None |

`keys: []` selects every value; nonempty `keys` selects exactly the named nodes,
not their descendants. A literal name such as `a.b` names a root key. A leading
`/` selects a strict JSON Pointer (`~0` for `~`, `~1` for `/`); `$` selects the
root. Arrays use canonical decimal indices. Missing selected nodes are ignored;
required/title/timestamp rules instead report missing fields. Invalid selectors
and duplicate priority/default paths are explicit unsupported settings. Missing
host facts are skips; empty supplied titles/timestamps are unsupported.

All proposals require review, retain expected source bytes and are limited to
4096 replacement bytes. Block scalar replacements, automatic reorder/deduplication,
implicit nested-container creation and insertion into existing TOML are withheld.
Missing metadata may receive a new YAML block only from an explicit host value
or configured default; BOM and line endings are preserved. Comments outside an
edited range remain verbatim; collection edits containing comments are withheld.

The document-schema instance retains all headings even when the schema does
not declare a `headings` property. A count preflight stops before title
projection when the root, array and heading objects alone necessarily exceed
the unchanged 10,000-data-node allowance (3,333 headings). Metadata can consume
additional nodes. Passing this preflight still requires full instance validation,
including the unchanged 65,536-byte, depth and work limits; it does not establish
that a large document is supported. Whole-instance enum/agreement observations
are preserved.

Heading text construction shares the remaining UTF-8 output allowance across
all titles after reserving the known root/member names. Each decoded text/code
fragment or break-space is checked before appending; exceeding the allowance
returns the existing unsupported limit outcome, never truncated schema data.
HTML and custom subtrees are omitted exactly as in the original plain-text
projection; link/image children retain their text. Original source spelling is
not a byte-limit substitute: entity-heavy titles or long ignored tags may fit
when their decoded text does. Traversal checks cancellation per visited node
and keeps only a depth-sized sibling stack. The existing tree/semantic strings
are not copied wholesale. Metadata's own key/value bytes still count in the
unchanged full validator after heading projection. This bounds accumulated title
output without adding a separate numeric AST-visit limit or certifying the
complete instance as valid.

#### Typed metadata subset

`LintMetadataReader.read(document, limits:isCancelled:)` distinguishes absent
metadata (`isPresent == false`) from present but unsupported data (`metadata ==
nil` with issues). Successful `LintMetadata` contains ordered typed members,
decoded values, spelling styles and original UTF-8 ranges. `member(named:)`
matches exact UTF-8 bytes, without Unicode normalisation. Public value equality
also retains exact string/key bytes and source/style annotations; rule/schema
semantic equality deliberately ignores the latter annotations.

The YAML subset includes space-indented mappings/sequences, flow collections,
one-line quoted/plain scalars, comments and literal/folded block scalars with
chomping. Plain values use the existing core null/boolean/finite decimal,
octal/hex integer and floating-point reader; integral floats normalise to
integers. Anchors, aliases, tags, merges, directives, complex keys, multiple
documents, multiline plain/quoted scalars, explicit block indentation indicators
and more-indented folded content are rejected. Raw controls, malformed UTF-8
and non-finite/out-of-range recognised numbers are errors. This is a declared
subset, rather than a complete YAML implementation.

The TOML subset includes ordinary tables, dotted/quoted keys, single-line
basic/literal strings, booleans, finite decimal numbers and recursive arrays
with multiline whitespace/comments. Repeated table declarations, inline/array
tables, multiline strings, temporal literals and radix/underscore numbers are
unsupported. Quote timestamp text explicitly. Integral TOML floats retain their
number type. Full TOML compatibility is not claimed.

`LintDataLimits` defaults cap input at 65,536 bytes, depth 32, 10,000 nodes,
1,000 data issues and 100,000 schema checks. Callers may lower these caps;
negative values clamp to zero and larger values to the defaults. Metadata
issues include code, literal path, current/prior ranges and English/German
messages. Cancelled or over-limit work never returns valid clean data.
Reader/compiler failures retain one status issue even when the finding allowance
is zero; schema validation instead exposes its independent `stopReason`.

#### Native schema subset

`LintSchema.read(LintValue, limits:)` compiles the immutable `gmsetzer.schema.v1`
dialect. It rejects the entire definition on unknown keywords or invalid data;
it never loads a schema, resolves a reference or executes a plugin. It supports:

- Optional `$schema: "gmsetzer.schema.v1"`; `type` as one name or a nonempty
  list of `null`, `boolean`, `integer`, `number`, `string`, `array`, `object`.
  `number` accepts integers; `integer` requires the stored integer type.
- `properties`, string-list `required`, boolean `additionalProperties` (default
  true) and `items` for nested objects/sequences. Constraints apply to their
  corresponding data type; declare `type` to reject other types.
- Nonempty `enum`, finite `minimum`/`maximum`, nonnegative integer
  `minLength`/`maxLength` and `minItems`/`maxItems`; reversed bounds are invalid.
  String lengths count extended grapheme clusters, array lengths count items.
- Exact UTF-8 `literal` and bounded `glob` (at most 256 bytes): `*` spans
  graphemes and `?` consumes one; other characters match literal bytes.
  Character classes and backslash escaping are unsupported.
- `agreements: [{left: ["path", "segments"], right: ["other"]}]` compares
  present values within an object, using literal member names/canonical array
  indices and semantic equality. Missing either side fails the agreement.

This is neither full JSON Schema nor CUE. `validate(typedNode, limits:isCancelled:)`
can be used independently of Markdown and returns `isComplete`, `stopReason`,
`issues` and `isValid`. Programmatic duplicate/non-finite data, work limits and
cancellation cannot produce a valid result, even with zero finding allowance.
Integer bounds beyond Double's precision remain exact; enum/agreement object
order is irrelevant, but decoded string/key bytes are not normalised.

The `document-schema` rule validates a derived root object with `metadata`
(omitted when absent) and `headings` (an ordered array of `{level, text}`).
Heading text is the existing plain-text projection; each derived value points
to the original heading range. No filename or application-specific kind is
inferred. The same compiled schema can validate a caller's own typed kind data.

The data limits apply to that complete derived instance, rather than Markdown
file size. A 5 MB file with one short heading and a large ordinary paragraph can
fit; with the default profile, 3,333 headings exceed the 10,000-node limit even
in a much smaller file (two root/array nodes plus three per heading, before
metadata). The standard profile's shared 65,536-byte allowance includes decoded
heading titles and member names. A permissive schema does not bypass these
limits or omit unselected headings.

For a larger complete instance, explicitly select
`context.schemaValidationProfile = .largeDocument`. Independent typed data uses
`schema.validate(data, profile: .largeDocument)`. The default is `.standard`;
the existing `validate(data, limits:)` overload retains its clamped limits.

| Validation profile | Decoded data bytes | Data nodes | Validation checks |
| --- | ---: | ---: | ---: |
| `.standard` | 65,536 | 10,000 | 100,000 |
| `.largeDocument` | 1,048,576 (1 MiB) | 100,000 | 1,000,000 |

Both profiles retain depth 32, at most 1,000 issues, cancellation and full-instance
validation, including unselected fields, enum and agreements. Heading construction
uses the selected instance allowance before allocating title output. Metadata
reading and schema compilation keep their separate `LintDataLimits`; choosing a
larger validation profile does not make oversized front matter or schemas valid.
These are resource ceilings, not a guarantee for every file of a given size.
Other rule limits, finding retention and workspace projection budgets remain
independent. The retained native 5 MB overload input remains partial with its
original default context; explicit schema-only validation can use the larger
profile without changing that control or its source bytes.

```swift
let definition = LintValue.object(LintObject([
    ("type", .string("object")),
    ("required", .array([.string("metadata")])),
    ("properties", .object(LintObject([
        ("metadata", .object(LintObject([
            ("type", .string("object")),
            ("required", .array([.string("title")]))
        ])!))
    ])!))
])!)
let compiled = LintSchema.read(definition)
var context = LintContext()
context.extensions = ["frontmatter"]
context.expectedTitle = "Harbor"
context.expectedTimestamp = "2026-12-06T12:00:00Z"
context.schema = compiled.schema // Check compiled.issues before analysis.
// Enable gmsetzer.lint.document-schema and other desired rules explicitly.
```

The independently authored metadata corpus and typed API tests establish this
native contract. They do not establish parity with mdsmith, Obsidian, remark,
JSON Schema or CUE; those foreign mappings remain unverified.

### Document structure and metric rules

**Unreleased, WP20.** Seventeen opt-in rules cover the remaining packet G checks. Defaults do
not add rules to any preset. These checks use the parsed tree and a shared,
bounded decoded prose view; metadata, code, HTML, images, autolinks and opaque
inline regions are protected. Ordinary link labels remain prose. Enabling
`proper-names` code/HTML options explicitly adds those raw node bodies.
Declared foreign grammars cause an `unsupported-syntax` / `incomplete-context`
skip. Always inspect completeness when work, context or a declared profile is
unsupported.

| Canonical suffix | Defaults and scope | Advisory fix |
| --- | --- | --- |
| `required-headings` | `headings: []`, `match_case: false`. Exact ordered `# Title` entries compare heading levels and decoded titles; `*` accepts zero or more headings and `+` exactly one. Empty requirements disable the check. | None; missing headings are not invented |
| `empty-section` | `include_subsections: true`. A heading needs a body block before the next heading at its level or above. Nested body content counts; heading-only trees, references and comments do not. Code, tables, images, thematic breaks and opaque blocks count. Body presence uses an independent structural index, without decoded paragraph projection. | None |
| `section-required-content` | `headings: []` selects all sections; `required: []`, `patterns: []`, `match_case: false`, `include_subsections: true`. Each literal/glob must match a single body prose block; all heading titles are excluded. Section selection uses literal decoded titles. | None |
| `max-file-length` | `maximum: 1000` physical source lines, including metadata/code/blanks. Empty input and BOM alone have zero lines; the final line ending creates no extra line. | None |
| `max-section-length` | `maximum_lines: 200`, `maximum_words: 2000`, `include_subsections: true`; zero disables a limit. The owning heading is excluded. Source lines include blank/code lines; prose words exclude all headings and protected regions. | None |
| `paragraph-structure` | `maximum_words: 150`, `maximum_sentences: 6`; zero disables a limit. Count decoded paragraph prose only. | None |
| `paragraph-readability` | `minimum: 60`, `minimum_words: 10`, `language: en`. Explicit English Flesch estimate using the formula/heuristic below; shorter paragraphs are exempt. | None |
| `paragraph-conciseness` | `minimum: 50`, `minimum_words: 10`, `stop_words`: the descriptor's small explicit English list. Estimate lexical density from words outside that list; shorter paragraphs are exempt. | None |
| `table-readability` | `maximum_columns: 8`, `maximum_rows: 30` body rows, `maximum_cell_length: 80`; zero disables a limit. Cell lengths count displayed extended grapheme clusters, including code and image alternative text. Hidden cells belong to `hidden-table-cell`. | None |
| `proper-names` | `names: []`, `lexicon: ""`, `code_blocks: false`, `html_elements: false`. Compare explicit required spellings with locale-free scalar lowercase and word boundaries. Raw HTML opt-in includes attributes; no dictionary is bundled. | Correct exact contiguous literal spelling outside links, review required and `caseChange` consent |
| `forbidden-terms` | `terms: []`, `lexicon: ""`, `match_case: false`, `whole_words: true`, `replacements: []`. Explicit `{term, replacement}` pairs add their terms; all dictionaries/replacements come from configuration or the host. | Only an explicit replacement at a contiguous literal outside links; review required. Pure case edits require `caseChange`, multiline edits `reflow` |
| `forbidden-paragraph-starts` | `prefixes: []`, `match_case: false`, `whole_words: true`. Match at the first non-whitespace decoded paragraph scalar; protected regions remain barriers. Headings are exempt. | None |
| `term-occurrence` | `terms: []`, `lexicon: ""`, `match_case: false`, `whole_words: true`, `minimum: 0`, `maximum: 1`, `scope: document` (also `section`, `paragraph`). Overlapping occurrences count; literals never span blocks. Section scope includes descendants and excludes its own heading; the preamble has no section scope. | None |
| `word-repetition` | `maximum: 3`, `minimum_length: 3` graphemes, `ignore: []`. Count scalar-lowercased words independently in each paragraph; every occurrence beyond the maximum warns with the first as a related location. No stemming or linguistic word classification. | None |
| `token-budget` | `maximum: 8192`, `mode: tokenizer`, `bytes_per_token: 4`. Consume the host's named `LintTokenizer` over the complete original byte snapshot. Explicit `estimate` mode uses byte counts instead. | None |
| `blank-lines-around-paragraphs` | `list_items: false`. Exactly one blank source line between paragraphs and adjacent sibling blocks. Document/container edges and front matter are exempt; list-item paragraphs are opt-in. | Insert/remove blank lines while retaining quote prefixes, BOM and EOL spelling; review required and `reflow` consent |
| `paragraph-indentation` | Continuation lines have no indentation beyond required list/quote/footnote prefixes. Footnotes keep four continuation columns, including nested definitions and core list/quote combinations. Physical four-column tab stops are measured; list task boxes do not increase continuation padding. Unknown custom subtrees remain opaque. | Remove excess whitespace while preserving container prefixes; partial-tab proposals withheld; review required and `reflow` consent |

For footnote paragraphs, container prefixes are replayed from the parsed ancestor
chain in original source columns, with cached list padding and definition
openings. Lazy list/quote continuations remain valid. A tab can supply both
structural and excess columns: the excess is reported, but an edit is withheld
when preserving the structural part would split that byte. The original BOM,
labels, line endings and non-whitespace bytes stay outside edits. Unverified
definition geometry returns `unsupported-syntax` rather than guessed corrections;
unknown host-defined subtrees remain outside the rule's traversal. This paragraph rule does not remove the separate footnote
limitations of the dedicated list/quote indentation rules.

Section ranges/titles and body-block starts are cached separately from decoded
prose metrics. `empty-section` therefore remains available after paragraph
projection fails; cached structure never bypasses the separate prose limits.
Prose metrics still require valid structural facts for their section data. The structural
index keeps the 100,000-heading and 100,000-body-block ceilings, bounds heading
source/title projection to 1,000,000 bytes and charges its preparation to the
existing 2,000,000-step metric budget, including a reserved step per section query.
Decoded section titles use the same bounded plain-text projector as schema
headings: the remaining title allowance is checked before each append, including
for host-built trees whose semantic strings exceed their source ranges. Each
visited title node consumes preparation budget and checks cancellation before
continuing. The callbacks run synchronously and are not retained.
Prose metrics retain the 100,000 combined
projection-root and 1,000,000-byte aggregate projection limits. The index is
constructed inside analysis; no loading/indexing work is moved to callers.

The prose segmentation profile is Unicode scalar based: letters, numeric
scalars, marks and underscores form words; ASCII/curly apostrophes join a word
only between word scalars. CJK runs form one word, rather than dictionary-based
segmentation. `.`, `!`, `?`, `。`, `！`, `？` terminate pending sentences;
decimal dots do not terminate a sentence, but still separate word runs.
Abbreviations, meaning and language are not inferred. Case-insensitive matching
lowercases each scalar independently and retains expansions' original ranges;
it is neither full case folding nor Unicode normalisation. Entire expansions
must match, so half of a lowercased scalar is never a separate occurrence.

Formatting markers do not split prose words. Soft/hard breaks contribute a
space; code, HTML, images, autolinks and opaque inline content create barriers.
Literal matches cannot cross these barriers. Globs match a whole single prose
block, with `*` spanning scalars and `?` consuming one scalar; there are no
character classes, escapes or regex execution. For instance, `*required*` finds
a block containing the literal text. Required section content excludes heading
titles; occurrence section scopes can also count descendant heading titles.

English Flesch Reading Ease uses
`206.835 - 1.015 * words / sentences - 84.6 * syllables / words`, as described
by [Microsoft Support](https://support.microsoft.com/en-us/word/get-your-document-s-readability-and-level-statistics-in-microsoft-word).
The independent native syllable estimate counts ASCII `a e i o u y` vowel runs,
subtracts one final `e` run when more than one exists except after `l`, and uses
at least one syllable per word. Curly apostrophes are allowed; non-ASCII word
scalars decline the estimate explicitly. Numbers/underscores do not contribute
vowel runs. `language: en` is the caller's assumption; there is no language
detection, pronunciation model or parity claim with Word or other lint tools.
Scores are reported to one decimal place with their word/sentence/estimated
syllable inputs. This formula does not establish comprehension or writing quality.

Conciseness is a separately named lexical-density estimate:
`100 * words not in stop_words / words`. The exact list is configurable and
case comparison uses the same scalar policy. It is not a semantic redundancy
score. Table readability likewise names structural counts and limits, without
a linguistic claim.

Token-budget's default descriptor requires a tokenizer. The host supplies its
name and trusted compiled closure; the library loads no model/tokenizer and
does not interrupt the closure. Cancellation is checked before and after the
call; empty names and negative counts are unsupported results. The supplied
snapshot includes BOM, metadata, Markdown and original line endings. Explicit
`estimate` mode uses `ceil(original UTF-8 bytes / bytes_per_token)`, labels the
finding `estimate:utf8-bytes/N` and never represents it as a model count.
Zero bytes estimate zero tokens, and integer arithmetic avoids overflow.

The existing `catalog.availability(of:in:)` keeps its signature and evaluates
defaults. The additive `availability(of:in:options:)` accepts validated effective
options, so settings can advertise estimate mode without a host tokenizer:

```swift
let layer = LintConfigurationLayer(origin: "host", assignments: [
    LintRuleAssignment(selector: LintRuleID.tokenBudget.rawValue,
        setting: LintRuleSetting(enabled: true,
            options: LintObject([("mode", .string("estimate")),
                                 ("maximum", .integer(4096))])!))
])
let compiled = LintConfigurationCompiler.compile([layer])
let context = LintContext()
let effective = compiled.configuration.effectiveRules(for: nil)[0]
let availability = LintRuleCatalog.builtIn.availability(
    of: effective.id, in: context, options: effective.options)
```

Named `lexicon` options append exactly `LintContext.lexicons[name]`; missing
named lists skip explicitly. Unspecified lists mean no term/name requirements.
Ambiguous names, duplicate folded literal patterns, malformed heading/glob syntax and
reversed occurrence bounds are unsupported settings, rather than guessed policy.
Every proposal retains original-byte preconditions and is at most 4096 bytes.
Entities/escapes and matches spanning formatting, line breaks or link labels
receive findings without a source rewrite. Invalid UTF-8 subparts keep their
original ranges; unaffected valid text retains exact byte locations.
Raw HTML opt-in also produces findings without spelling proposals, protecting
attribute/resource targets from generic case edits.

One cached prose/outline pass supports section prefix sums and binary searches;
a multi-pattern scalar automaton searches each selected text once per rule.
The native metric profile caps combined prose projection at 1,000,000 bytes,
prose/body blocks at 100,000, configured pattern/selection/ignore lists at 256
entries and 16,384 combined bytes, replacement pairs at 256, and globs at 256
bytes each. A rule has 2,000,000 matching/query steps and 100,000 matches across
its blocks. Stop/cancellation never becomes a clean pass. The host tokenizer
closure is trusted work outside those matching limits. Raw file-line, token,
table and paragraph-layout rules do not need the cached prose projection.

The 153 own rule fixtures plus typed/projection/budget tests establish the
native profile. WP24 separately implements the MD043 pattern language and the
MD044 source-spelling/variant policy; `.markdownlint` now selects all 53 frozen rules.
No mdsmith, remark, rumdl or Obsidian parity is claimed for this packet.

### Workspace and filename rules

**Unreleased, WP21.** `LintWorkspaceAnalyzer` consumes a `LintWorkspaceSnapshot`
of existing parses, logical keys and optional host facts. It never loads a path,
requests a URL, reparses, renders or changes source. Single-document filename
rules also run through `LintAnalyzer` when `LintContext.key` is supplied.
This packet does not extend presets or the foreign profile; these twelve
native rules make no foreign parity claim.

```swift
let configuration = LintConfigurationCompiler.compile([
    LintConfigurationLayer(origin: "host", assignments: [
        LintRuleAssignment(selector: LintRuleID.crossFileLinks.rawValue,
                           setting: LintRuleSetting(enabled: true))
    ])
]).configuration
let snapshot = LintWorkspaceSnapshot(documents: [
    LintWorkspaceDocument(key: LintDocumentKey(path: "index.md")!,
        document: MarkdownParser().parse("[Guide](docs/guide.md#start)\n")),
    LintWorkspaceDocument(key: LintDocumentKey(path: "docs/guide.md")!,
        document: MarkdownParser().parse("# Start\n"))
], isComplete: true)
let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration)
// report.crossDocumentFindings is empty; dependencies contains the link edge.
```

A key normalizes empty and `.` segments, rejecting absolute keys, `..`, NUL
and backslash. ASCII slash bytes delimit segments even beside combining marks.
Key equality, hashing and ordering use exact UTF-8 bytes: case and canonically
equivalent Unicode spellings remain distinct. A snapshot rejects duplicate keys,
conflicting resource/receipt facts, a document context naming another key and
navigation locations outside their source snapshot or inside a scalar, malformed
UTF-8 subpart or CRLF. Identical repeated facts are permitted. These are host
input errors (`LintWorkspaceError` or diagnostic validation errors).

Path-override globs use the same exact literal spelling: an NFC literal does
not match an NFD key, and ASCII case stays distinct. ASCII `/` always separates
segments, including beside combining marks. Within a segment, `*` spans zero or
more Unicode scalars and `?` consumes exactly one scalar; a whole `**` segment
spans zero or more path segments. Thus `?.md` matches `é.md` (U+00E9), while
`??.md` matches `é.md` (U+0065 U+0301). Neither wildcard crosses `/`.
Override, containing layer and compiled configuration equality/hashing retain
these pattern distinctions, so input-model caches also keep NFC/NFD distinct.
Compare or store the UTF-8 bytes of a serialized `identity` to preserve exact
Unicode spelling; Swift `String` equality uses canonical equivalence.

Hosts must align the spelling of document keys, resource facts and decoded link
paths. This includes case-insensitive and Unicode-normalisation-insensitive
volumes: normalising inventory keys alone does not normalise paths parsed from
source. When the host cannot align those spellings, it should supply explicit
`.unknown` facts at the exact queried targets, or use a partial inventory,
instead of relying on closed-inventory absence. GMSetzer does not search for
similar spellings or infer file-system equivalence.

`isComplete: true` declares a closed resource inventory: an absent key is
missing. With `false`, absent keys are unknown and the aggregate report is
incomplete. Explicit `unknown`, `inaccessible`, `excluded` or future resource
statuses remain unknown even in a closed snapshot. Directory facts extend those
states to descendants; exact supplied children take precedence. Supplied parses
establish file presence. A present resource without a parse can establish
existence, but cannot establish fragment validity. No directory-index, extension,
HTML-to-Markdown, case or Unicode-normalization guess is made.

Relative links resolve against the source key's parent; a leading slash refers
to the logical workspace root. Query text is ignored for local lookup. Path and
fragment separators are split before percent decoding; encoded path separators,
malformed encoding, invalid UTF-8, controls, backslashes, root escapes and a
root-only target are unsupported, explicitly making that rule incomplete.
Parsed Markdown links, resolved references and images participate, including
same-document fragments; raw HTML links and code are excluded. Scheme-bearing
and protocol-relative URLs are external to local lookup. Empty fragments need
only a present target. Special `top`/line anchors are not invented.

`LintSlugPolicy.native` reuses GMSetzer's locale-free lowercase letter/number/
mark/underscore/dash profile; ASCII spaces/tabs become dashes. A host may supply
a named deterministic `@Sendable (String) -> String?` base-slug callback.
Duplicate bases receive numeric suffixes in source order, avoiding collisions
with earlier literal bases. Returning nil or a base over 4096 bytes declines a
heading grammar: missing-anchor claims then remain incomplete, while known
anchors can still pass. HTML `id`, `<a name>` and the existing small `{#id}`
heading grammar also supply exact anchors. Callbacks are trusted compiled work;
there is no claim of renderer or GitHub parity or hard callback time limits.

| Native ID suffix | Scope, defaults and contract |
| --- | --- |
| `allowed-directories` | Document key. `directories: []` disables the check; `.` means root, other entries are normalized relative directories. `recursive: true` accepts descendants. |
| `file-extension` | Document key. `extensions: ["md"]`, exact case-sensitive final suffixes without dots or slashes; empty suffix lists are unsupported. |
| `file-name-articles` | Document key. `articles: ["a", "an", "the"]`; locale-free lowercase comparison followed by ASCII space, dash or underscore. No language detection. |
| `file-name-characters` | Document key. Nonempty stem accepts ASCII letters/digits/dot/underscore/dash. `unicode: false`; true additionally accepts Unicode letter/number/mark categories. |
| `file-name-consecutive-dashes` | Document key. No adjacent ASCII dashes in the stem. |
| `file-name-mixed-case` | Document key. `style: "lowercase"`; also `uppercase` and `either` (one uniform case). Scalar case conversion, no locale. |
| `file-name-outer-dashes` | Document key. Stem cannot start or end with ASCII dash. |
| `cross-file-links` | Workspace. Resolve local paths and fragments against supplied resources/parses. Missing targets are findings; unknown targets are skips/incompleteness. |
| `cross-file-duplicate-content` | Workspace. `minimum_bytes: 80` after collapsing ASCII whitespace in decoded prose-only paragraphs. Paragraphs containing code, images, HTML, autolinks or opaque inline regions are excluded; headings and code blocks are excluded. Case and Unicode spelling stay exact. Each occurrence points to the first occurrence in another document; repeats within one document alone do not count. |
| `cross-file-unique-frontmatter` | Workspace/frontmatter extension context. `fields: ["id"]` (empty disables comparison), distinct exact keys or JSON Pointers, compared independently across all supplied documents. Missing fields are ignored; null participates; object order and integral numeric spelling do not affect semantic equality. Unsupported metadata or missing target extension context prevents a complete comparison. |
| `external-link-status` | Workspace. HTTP(S) links/images use an exact destination-to-`LintLinkReceipt` mapping, including any query/fragment. The supplied outcome is authoritative; optional status code is explanatory. Client/server/transport failures are findings; absent, `notChecked` or future outcomes are incomplete. Local destinations are ignored without path decoding. No network or receipt-age inference. |
| `site-navigation-targets` | Workspace. Optional typed `navigation` entries pair a `LintLocation` with a destination relative to that location's document key. Nil means unsupplied; an empty list means no entries. Local destinations use the cross-file link policy. No MkDocs/configuration parsing is implied. |

Filename stems exclude the final dot and suffix. Filename findings have document
locations and no text edits. All twelve rules offer no fixes; file moves and link
rewrites require host policy and later batch planning. Per-path settings apply to
the source document; disabling a target's checks does not remove its parse from
resolution or equality comparisons. Inline directives and `maximumFindings`
apply jointly to document and workspace findings. Dependencies remain available
when a finding is suppressed and include unresolved local targets, for host move/
rename tools; they describe inspected references, not a complete project graph.

`WorkspaceLintReport.documents` is sorted by exact key and contains document-only
findings plus every rule skip/directive issue. `crossDocumentFindings` retains the
same per-source location/rule/discriminator order, with related locations bound
to their document keys by emission identity, including byte-distinct canonical
Unicode spellings at the same source location. Related cross-file locations are companion values, never
mislabelled same-document diagnostic ranges. Dependencies sort by source key,
source range, kind and target key. Cancellation/limits retain partial results;
aggregate completeness preserves the strongest document stop reason. A partial
inventory is also identified in `codedIssues` and the legacy `issues` strings.

`WorkspaceLintReport.codedIssues` contains `LintWorkspaceIssue` values with a
stable `LintWorkspaceIssueCode` and a `DiagnosticMessage`. All preflight/indexing
cancellation messages, snapshot-wide limits and the partial-inventory message
use keys under `gmsetzer.lint.workspace.issue.`. `LintWorkspaceError` exposes a
stable `LintWorkspaceErrorCode` and `message` under
`gmsetzer.lint.workspace.error.` for duplicate/mismatched document keys,
conflicting resources/receipts, missing navigation sources and invalid
navigation/include/generated-region ranges or overlaps. Invalid diagnostic
locations can still throw the existing diagnostic validation errors.

Pass each `message` to `LintMessages.text(for:languageTag:)` for English/German
text without rerunning analysis. Document arguments retain the exact supplied
key. Codes and message keys are language-independent; branch on codes rather
than matching displayed text. Unknown languages/keys or missing template
arguments retain `defaultText`. The legacy `issues` and error `detail` accesses
preserve their English strings exactly, as projections of the new messages:

```swift
let texts = report.codedIssues.map {
    LintMessages.text(for: $0.message, languageTag: "de")
}
// report.issues == report.codedIssues.map(\.message.defaultText)
// error.detail == error.message.defaultText for LintWorkspaceError
```

Rule skips remain in each document report's `skippedRules`. Every
`LintSkippedRule.message` has a stable key and keeps the existing `detail`
verbatim as `defaultText`. `LintMessages.text(for:languageTag:)` supplies
English/German text without rerunning analysis. Prerequisite, unknown-rule and
deferred suppression-audit messages use `gmsetzer.lint.skip.reason.*` keys;
requirement, extension, scope and completeness identifiers remain arguments.
Unsupported-input messages use `gmsetzer.lint.skip.unsupported.*` keys with
structured path, grammar, lexicon or status arguments. Paths retain their exact
Unicode spelling. Existing typed metadata messages keep their original keys and
arguments instead of being wrapped as English text. Cached workspace failures
retain the same message on subsequent checks. Unknown keys/languages or missing
arguments fall back to `defaultText`. Skip reasons, completeness and findings
are unchanged.

```swift
let skippedTexts = report.documents.flatMap { document in
    document.report.skippedRules.map {
        LintMessages.text(for: $0.message, languageTag: "de")
    }
}
```

Workspace controls clamp to 10,000 documents and 256 MiB supplied document source;
preflight additionally caps 1,000,000 AST nodes, 4096-byte keys/fact destinations,
100,000 facts per resource/receipt/navigation collection and 16 MiB combined fact
spellings. Indexes cap 100,000 combined derived entries and 16 MiB derived bytes;
paragraph comparison caps 100,000 visited paragraphs/1,000,000 projected bytes (including excluded inline barriers), anchor indexes
100,000 entries/1,000,000 bytes per target, and metadata comparison 256 attempted distinct selectors/
1,000,000 equality bytes per selector. Failed shared indexes are remembered.
Configured string lists cap 256 entries/16,384 bytes. Exceeding preflight limits
returns `workspaceLimitReached`; a declined rule index returns an unsupported
skip and incomplete context. These WP21 rules do not compare supplied `generatedContent`; the workspace
preflight and WP22 generators below now account for it. These limits are not a hard total-memory or
time guarantee for host callbacks or pre-existing parses.

### Remaining heading and generated-content rules

**Unreleased, WP22.** The ten rules below complete the 168 planned native rule
IDs. This is implementation coverage; 1.1 fix planning, reference acceptance,
platform/performance gates and release approval remain separate. This packet does not extend presets or the foreign profile. No foreign parity, file move,
automatic rewrite or renderer compatibility is claimed by this packet.

| Native ID suffix | Explicit native profile and defaults |
| --- | --- |
| `file-name-heading` | Requires `LintContext.key`. The first top-level heading matches the filename stem (last suffix removed) and `level: 1`. `separators: true` converts ASCII dash/underscore to spaces and collapses ASCII whitespace; `match_case: false` uses locale-free scalar lowercase. Exact Unicode spelling stays distinct. Missing title is document-level; an empty filename stem is unsupported. |
| `first-heading-level` | First top-level parsed heading uses `level: 1`, including setext headings. Preamble is allowed; nested headings are not the document title. `required: false`; true also reports an absent heading at document level. No front-matter title inference. |
| `heading-after-thematic-break` | A heading immediately follows a thematic-break sibling in the same parsed container. Blank lines are trivia; comments and other parsed siblings interrupt adjacency. Code and setext underlines are not mistaken for breaks. |
| `heading-capitalization` | `style: "sentence"` requires the first cased scalar to be uppercase. `title` requires the first cased scalar of every Unicode word; remaining letters are preserved. `lowercase`/`uppercase` compare full words against scalar case conversion. `exceptions: []` contains exact exempt words; an exempt first word still occupies the first sentence position. Decoded heading text includes code text/image alt text; no locale, language detection or linguistic title-case claim. |
| `heading-formatting` | Reports each outermost forbidden emphasis/strong/strikethrough/code/link/image/raw-HTML node inside a heading. `allowed: []` accepts those named kinds (`html` for raw HTML). Allowed containers are still traversed; opaque extensions are excluded. Escaped/entity punctuation alone is not formatting. |
| `heading-like-paragraph` | The first projected paragraph line begins with at least seven literal ASCII hashes, followed by whitespace or line end. Quotes/list prefixes are projected away. Escaped/entity hashes, inline/fenced/indented code and continuation lines are excluded. Findings cover the exact hash run. |
| `toc-sync` | Checks declared TOC bodies against the current heading list. `minimum_level: 2`, `maximum_level: 6`, `required: false`. All parsed headings outside generated bodies participate, including nested containers. No region is required unless explicitly requested. |
| `catalog-sync` | Workspace rule. Declared catalog bodies match an ordered list of links to supplied documents, using each input's first top-level heading outside generated bodies as its title. Missing parses/titles are incomplete; empty input lists generate an empty body. |
| `include-sync` | Workspace rule. Declared include bodies equal a single supplied document's exact source or an explicitly selected input range. Bytes, malformed UTF-8 and line endings are preserved. No recursive expansion or file loading. |
| `build-section-sync` | Workspace rule. Declared build bodies equal supplied `generatedContent` bytes. Each declared input must have a current full-snapshot identity captured by the host when it produced output. Absent output/inputs/identities and stale receipts are incomplete. Nothing is executed and no clock is read. |

Every rule offers findings without fixes. Meaning-changing heading edits,
generated link rewrites and build output replacement remain host review choices.
Per-path settings, severities, inline suppressions and finding limits apply as
usual, and dependencies remain available for inspected suppressed workspace
findings. Missing context never becomes an invented successful comparison.

`LintContext.generatedRegions` is an optional authoritative array of
`LintGeneratedRegion` values. Each value carries a kind (`toc`, `catalog`,
`include`, `build`), exact body range, ordered input keys, optional include
`inputRange`, optional build `contentKey` and build `inputSnapshots`.
Empty ranges are allowed at addressable source boundaries; overlapping ranges,
repeated insertion points, scalar/malformed-subpart/CRLF interiors and out-of-source
ranges are rejected. TOC regions take no external inputs. Catalog regions take
keys only; includes need exactly one key; builds need an output key and identities
for precisely their declared inputs. Repeated input keys are unsupported.

For the three workspace generators, nil means region declarations were not
supplied (`missingRequirement: generated-content`); an empty array explicitly
declares no generated bodies. The document-only TOC rule can run without a key
or workspace. When regions are nil, it recognizes these exact standalone comment
lines in root-level parsed HTML, excluding code, attributes, processing
instructions, declarations, CDATA and raw-text elements:

```markdown
<!-- gmsetzer:toc:start -->
- [Start](#start)
<!-- gmsetzer:toc:end -->

## Start
```

The body starts after the opening marker's line ending and ends at the closing
line's start; markers are never body bytes. Unpaired, reversed or nested native
markers make the rule incomplete. An explicitly supplied array, including `[]`,
disables marker discovery. Foreign TOC directives/markers are not interpreted.

The canonical TOC is an unordered Markdown list, with two spaces per level above
`minimum_level`. Catalog entries preserve supplied input order. Labels collapse
ASCII whitespace and escape Markdown punctuation; empty/control-bearing titles
are unsupported. Destinations percent-encode non-unreserved UTF-8 bytes; catalog
paths are relative to the owning document's parent. TOC anchors reuse
`LintSlugPolicy.native`, or the workspace's caller-selected policy, with duplicate
suffixes; generated bodies are excluded to avoid self-reference. A declined slug
prevents a complete generated comparison. Existing local fragment rules retain
their established semantics. This is a declared native format, not a generic TOC
renderer. Output uses the owning source's first physical line-ending spelling,
or LF when none exists, with one final ending for a nonempty list and no extra
blank lines. Comparison is exact; includes and build bytes are never normalized.

```swift
let inputKey = LintDocumentKey(path: "parts/note.md")!
let outputKey = LintDocumentKey(path: "build/note.txt")!
let input = MarkdownParser().parse("# Input\n")
var context = LintContext()
context.generatedRegions = [LintGeneratedRegion(
    kind: .build, range: SourceRange(0, 4), inputs: [inputKey],
    contentKey: outputKey,
    inputSnapshots: [inputKey: LintSnapshotIdentity(input.source)])]
let hostDocument = LintWorkspaceDocument(key: LintDocumentKey(path: "index.md")!,
    document: MarkdownParser().parse("old\n"), context: context)
// Supply hostDocument, the input parse and generatedContent[outputKey] in one
// LintWorkspaceSnapshot; opt into LintRuleID.buildSectionSync to compare them.
```

`LintSnapshotIdentity` retains source byte count and a 64-byte SHA-512 digest,
without retaining the source. The same identity binds WP23 fix plans. The
implementation uses standard-library integer operations,
independently written from [FIPS 180-4](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.180-4.pdf);
constants are derived from fractional prime roots. It is a snapshot fingerprint,
with no NIST module-validation claim. Own byte fixtures exercise padding/block
boundaries and malformed data against Python's standard-library digest as a
black box. Current input identities are cached per workspace run. Build receipts
establish correspondence to declared inputs and supplied output only; the library
cannot establish whether a host declared every real build dependency.

Limits: 1000 generated bodies per document; 100,000 supplied bodies/input
references per workspace (including build receipt identity-key visits); source plus generated output share the existing
workspace byte limit (default 256 MiB). Generated keys join the 4096-byte key and
16 MiB fact-spelling limits. Individual bodies, expected output and TOC/catalog
output cap at 1,000,000 bytes; labels cap at 16,384 bytes. Each generator rule
compares at most 16 MiB per document and visits 100,000 explicit inputs; an
exhausted comparison budget stops the rule before later include copies. Native
marker scanning caps 1,000,000 projected HTML bytes and 10,000 comments. The
heading-like profile caps 100,000 paragraphs/1,000,000 projected bytes, heading
capitalization caps 1,000,000 decoded bytes, and configurable lists retain the
256-entry/16,384-byte allowance. Exceeding a rule limit is an unsupported skip
with incomplete context; workspace preflight limits use `workspaceLimitReached`.
These are bounded library passes, not hard time limits for trusted callbacks.

### Batch fix planning and fix-all

**Unreleased, WP23.** `SetzerAnalysis.LintFixPlanner` combines explicitly selected
advisory fixes from supplied documents. It performs no parsing or I/O.
`GMSetzer.MarkdownLint` owns parsing for single-document lint/fix-all runs; the
analysis target keeps its syntax-only dependency. No rule IDs, presets or foreign
aliases change in this packet.

```swift
import GMSetzer

let configuration = LintConfigurationCompiler.compile([
    .init(origin: "host", assignments: [
        .init(selector: LintRuleID.trailingSpaces.rawValue,
              setting: .init(enabled: true))
    ])
]).configuration
let key = LintDocumentKey(path: "notes/a.md")!
let bytes = Array("Text \n".utf8)
var context = LintContext()
context.key = key
let report = try MarkdownLint.lint(bytes: bytes, context: context,
                                  configuration: configuration)
let selections = report.findings.filter { !$0.fixes.isEmpty }.map {
    LintFixSelection(document: key, snapshot: LintSnapshotIdentity(report.source),
                     finding: $0, fixIndex: 0)
}
let plan = LintFixPlanner.plan(selections)
// Add selections and snapshots for other documents to the same plan.
let snapshots: [LintDocumentKey?: [UInt8]] = [key: bytes]
if plan.isApplicable {
    let proposed = try plan.applying(to: snapshots)
    print(String(decoding: proposed[key]!, as: UTF8.self))
    // The host commits proposed through its normal editor/file transaction.
}
let result = try MarkdownLint.fixAll(bytes: bytes, context: context,
    configuration: configuration, maximumRounds: 10)
// result.report owns result.source; inspect stopReason and issue as well.
```

A selection chooses one `fixIndex`; alternatives are not separate edits to apply
together. Each `SuggestedFix` is an indivisible transaction. The planner sorts
by exact document key and source position, removes identical edit transactions,
and reports every competing transaction pair with one collision witness. Two
nonempty adjacent replacements may coexist. Insertions at the same offset or at
replacement boundaries collide. Every part of a conflicted transaction is
excluded; unrelated targets remain available for preview, but **any conflict
blocks application of the entire plan**. Re-plan explicit choices to resolve it.
`nil` is one anonymous document key, never several anonymous documents.

`LintFixPolicy()` permits only known `safe` fixes requiring no additional consent.
`allowReviewRequired` and the `consent` set are independent grants; allowing
review does not grant `reflow`, `keyReorder`, `caseChange`, `linkRewrite` or
`clockEdit`. Skips explain review, missing consent, conflict, duplicate, no-op,
invalid selection, unsupported safety or mixed snapshot identities. Invalid or
mixed-version selections make the whole plan incomplete. Policy exclusions,
duplicates and no-ops alone do not. Unknown safety classifications are declined.

`validate` checks **every target** before `applying` constructs any output: whole
source byte count/SHA-512, scalar/malformed-subpart and CRLF boundaries, exact
expected edit bytes, and total resulting target bytes. A change outside an edit
is stale too. Extra snapshots are preserved and do not join the target byte
budget. No snapshot dictionary is mutated. `isApplicable` describes planning;
validation can still fail for missing/stale sources, bad boundaries or output
growth. Complete-source identity cannot replace a host's final revision check
and atomic editor/filesystem commit.

Planning caps are 10,000 selections, 100,000 edits and 32 MiB of
expected/replacement bytes in unique eligible transactions, 10,000 conflict
pairs, and 2,000,000 interval comparisons. Identical transactions in one document
consume the unique edit/byte allowances once; policy checks still precede
duplicate classification. Transactions later excluded by conflicts still count
against those allowances.

A separate work preflight caps the selected edit inputs at 200,000 edits and
64 MiB of expected/replacement bytes before sorting or duplicate hashing.
It includes duplicate, no-op and policy-excluded transactions with a valid fix
index. Exceeding either work cap returns `fixLimitReached` before selection
processing, with `processedSelections == 0` and no targets. Cancellation is
polled during that preflight. Run-control
source/document limits can lower the 256 MiB/10,000-document defaults; keys cap
at 4096 UTF-8 bytes. `selectionCount`, `processedSelections`, `completeness` and
`skipped` describe bounded work; an exhausted plan is never applicable. Run
control also offers cooperative cancellation. These are bounded passes, not
hard total-memory/time guarantees for trusted parser/rule/context callbacks.

The facade validates parser configuration; the caller still supplies matching
`context.dialect` and `context.extensions`. `lint` parses once; runtime parser
diagnostics throw `MarkdownLintError`. `fixAll` first analyzes the original,
selects the first policy-permitted alternative per finding, then re-parses and
re-analyzes each candidate once, caching accepted results. At most ten source
transformations are accepted (`maximumRounds` clamps to 0...10), with at most
N+1 parses/analyses for N attempted candidates. There is no per-finding parse.

The three existing overloads use the default stop-on-conflict policy. Two
additional overloads, with fixed context or `contextForSnapshot:`, require an
explicit `conflictPolicy`. `.stop` and unknown future values retain the default.
With `.deferConflicting`, a complete round plan containing conflicts defers every
whole transaction involved in any conflict, including all its otherwise
independent edits. It re-plans only the nonconflicting target selections and
applies that fresh plan through normal atomic validation. It never picks a
conflict winner or applies part of an inapplicable plan. At most two planning
passes run per analyzed source snapshot; all normal budgets still apply.

```swift
let result = try MarkdownLint.fixAll(bytes: bytes, context: context,
    configuration: configuration, conflictPolicy: .deferConflicting)
```

An empty nonconflicting remainder stops with `.conflict`. After an accepted
round, the fresh analysis generates selections for the new snapshot, so deferred
findings can become fixable or disappear. `LintFixRound.deferredFixes` counts
whole conflicting transactions in that round's `before` snapshot, rather than
conflict pairs or a cumulative total of findings. Review/consent policy,
cancellation, source/context checks, round/repeated-state limits and candidate
validation remain in force. Only fixes in the replanned remainder determine
whether the safe-only semantic guard applies.

Safe-only rounds compare tree structure and semantic payloads before acceptance:
ASCII prose whitespace is collapsed, with block-edge prose whitespace ignored;
code, raw HTML, link destinations/titles, source-spelled reference definitions
and custom node source/payloads remain exact. This conservative guard can decline
a labelled-safe fix in opaque content. It does not render HTML or prove arbitrary
extension behavior. Rounds containing explicitly permitted review-required fixes
may change meaning and do not use that equality guard. Parser diagnostics,
malformed directives or incomplete candidate analysis prevent acceptance.

A fixed context containing `pasteFragment` or nonempty `generatedRegions` cannot
be reused after edits. Use the `contextForSnapshot:` overload to recompute ranges
and other source-dependent facts for each input/candidate; return `nil` to
decline. The logical document key must remain unchanged. Other changing host
facts should also use this callback. No callback runs after the facade returns.

Results retain accepted `source`, `history`, its fresh optional `report`, and an
explicit stop: `converged`, `noApplicableFixes`, `roundLimit`, `repeatedState`,
`conflict` or `incomplete`. Preflight can return no report. A rejected candidate
never replaces accepted source/report: `issue.snapshot` binds its diagnostic
ranges, and `rejectedReport` separately owns an incomplete candidate analysis.
`lastPlan` always belongs to returned source and may reconstruct a declined
candidate if validation permits. During deferral it can be the replanned
nonconflicting remainder; a `.conflict` stop retains the original conflicting
plan for the returned snapshot. Cancellation, source/output limits, unavailable
context, parser failures and semantic changes are explicit issues. Inspect
findings even after a normal stop; only `converged` means no enabled findings
remain. This single-document facade does not re-run workspace analysis; hosts
must refresh dependent workspace reports after committing proposed changes.

All `MarkdownLint.fixAll` overloads propagate validation errors:

| Error type | Trigger |
| --- | --- |
| `ConfigurationError` | Invalid parser configuration, checked before the run. |
| `DiagnosticError` | Malformed rule findings or fixes. A wrong expected-byte count throws `invalidEdit` during fix construction; an out-of-snapshot edit throws `invalidEdit` during analysis; mismatched expected bytes throw `staleEdit` during analysis. |
| `LintWorkspaceError` | Invalid host-supplied generated regions or source ranges reached during analysis. |
| `LintFixPlanError` | Plan-application validation failures other than `outputLimitReached`. A faulty rule edit splitting a Unicode scalar, malformed UTF-8 subpart or CRLF can throw `invalidBoundary`. |

`outputLimitReached` returns an incomplete result with a `sourceLimit` issue.
Conflicting or incomplete plans stop before application. Fix-all binds its plan
to the source it just analyzed: missing/stale snapshots are not expected in this
pipeline, and stale edit bytes are checked before planning. Direct callers of
`LintFixPlan.applying` must still handle its complete validation error set.
The boundary tests use deliberately faulty internal rules; they do not establish
a boundary defect in a built-in rule.

A thrown error returns no `LintFixAllResult` or accepted-round history. The
caller-supplied bytes remain untouched; all proposed transformations are values,
and the facade performs no editor/file writes. `MarkdownLintError` belongs to
the single-pass `lint` facade's runtime parser/cancellation/source-limit errors;
fix-all represents those conditions in its result issues.

The [WP23b acceptance receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/review-corrections/acceptance.json)
records full Debug/Release runs at `75fde6a`: 592 tests each on macOS arm64 /
Swift 6.4.2 and Linux x86_64 / Swift 6.4.3, plus DocC/API and repository-tool
checks. This is correction-package evidence; WP25 platform/performance and
WP26 release gates remain separate.

### markdownlint aliases

**Unreleased, WP24.** `.markdownlint` enables all 53 active rules frozen at
markdownlint 0.42.2, revision `92992da11c2da77f8c4261378563098f3dc77f80`.
A qualified selector such as `markdownlint/MD013`, or a bare rule/name/tag in an
imported markdownlint layer, selects this behavior. A canonical
`gmsetzer.lint.*` selector selects native behavior even in an imported layer.
`LintEffectiveRule.profile` exposes the selection, and configuration identities,
path overrides, differences, reset helpers and the native writer preserve it.
`LintRuleCatalog.descriptor(for:profile:)` returns the selected profile's options,
defaults and English/German explanations; the original descriptor overload
continues to describe native behavior.

The independently implemented profile keeps the native rules' IDs but uses
foreign source/default semantics where required: character-based tab geometry,
UTF-16 line lengths, lexical heading/emphasis checks, raw-text HTML tag checks,
lowercase-only reference labels, and MD043/MD044's own pattern/name policies.
Native CommonMark label folding still matches `STRASSE` with `Straße`;
MD052 in the foreign profile reports that mismatch. MD047 marks the last scalar
and MD053 the complete first source line. All findings retain valid UTF-8 byte
boundaries. Reference UTF-16 ranges that split a surrogate are expanded to the
complete scalar, and a stripped BOM is restored before comparison.

MD043 accepts `headings: null` (disabled), an empty array (no headings), literal
`# Title` entries, `%` regex entries, `*`/`+`/`?`, and paired `^`/`^^`/etc. loops.
Loops stop at 1,000 repetitions; bounded native matching still reports unsupported
patterns explicitly. MD044 accepts capitalization variants, defaults both
`code_blocks` and `html_elements` to true, and checks raw source spellings.
The native-only `lexicon` and MD040's `default_language` option are absent from
the foreign schema. Regex options use Swift's regex grammar; JavaScript-only
constructs outside that grammar remain explicit configuration/context issues.
Rules consume the supplied snapshot and never reparse it or enable parser
extensions. Hosts select the appropriate GFM/front-matter/footnote/math grammar;
foreign grammars such as MDX remain outside the declared profile.

`Scripts/compare_markdownlint_profile.mjs` executes our own retained cases against
the pinned black-box program. The [receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/markdownlint-profile/profile-receipt.json)
records all 53 rules, every published option field and normalized source ranges:
1,336 successful comparisons, with no finding/range differences. Three oracle
failures remain explicit: MD027 rejects its own quote-tab range; extreme integer
options make MD007/MD030 throw `Invalid string length`. These are not clean passes.
The Swift regression fixture runs without Node. Earlier native alias comparisons
remain historical evidence in [alias-acceptance.json](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/alias-acceptance.json).
Fix parity is unverified; proposals retain GMSetzer's safety/consent policies.

### markdownlint import

**Unreleased, WP09.** A host that finds a `.markdownlint.json`, `.jsonc`,
`.yaml` or `.yml` file passes its bytes with `profile: .markdownlint` and the
matching format; GMSetzer never searches the file system:

```swift
let read = LintConfigurationReader.read(LintConfigurationSource(
    origin: ".markdownlint.yaml", bytes: bytes, format: .yamlSubset, profile: .markdownlint))
// read.extends lists an unresolved `extends` path for the host to load first.
let configuration = LintConfigurationCompiler.compile([read.layer].compactMap { $0 }).configuration
```

The file keeps markdownlint's meaning, checked against the pinned release with
26 whole configurations, 9 `extends` chains and 28 comment cases, including
severities:

- `default` applies first, wherever it is written; then rule numbers, rule
  names and markdownlint tags apply in written order, ignoring case. A tag
  means markdownlint's membership (`whitespace` is MD009, MD010, MD012 and
  more), never the native tag of the same name.
- Duplicate JSON/JSONC keys keep the last value at the key's original position,
  including inside option objects. Replacement objects are not merged. Each
  later key still produces a `duplicateKey` issue at its source range. Native
  JSON/JSONC deliberately keeps the first value with the same issue; the YAML
  subset also keeps the first value and reports duplicates.
- A value is `true`, `false`, `null` (off), `"error"`, `"warning"` or an object
  of options with optional `enabled` and `severity`. Each value replaces the
  rule's whole setting, so a later `true` returns its options to their
  defaults. Options on a tag or `default` are reported and ignored.
- A file without `extends` is complete: it starts from `.markdownlint` (the
  53-rule compatibility profile) or, with `default: false`, from no rules. A file with
  `extends` is applied as a layer after the file it extends; only its own keys
  change settings.
- Severity follows markdownlint: an enabled rule is an error unless
  `"warning"` is given for it, so `default: "warning"` followed by
  `MD009: true` makes MD009 an error again. Implicit `default`, tags and option
  objects behave alike. Canonical native selectors and native presets keep their default
  (warning); a host that prefers quieter imports adds its own layer.
- All 53 frozen rules are available. Unknown keys report `unknownRule`;
  markdownlint ignores those silently. An incomplete custom catalogue can still
  report `unavailableRule` for an enabled frozen rule.
- The layer sets the markdownlint directive policy.

`extends` chains differ in two documented cases, because markdownlint first
merges the files' keys into one object (`{...extended, ...nearer}`) and then
resolves it, while GMSetzer applies one layer per file: a `default` in the
nearer file also precedes the extended file's rule keys there (so
`default: false` keeps the extended file's `MD009: true` on), and a key that
the nearer file repeats keeps the extended file's position there. Both cases
are pinned by tests that require the difference to persist until it is
resolved.

The YAML subset covers one document with block and flow mappings and
sequences, plain and quoted one-line scalars, `|`/`>` block scalars and
comments, typed by the YAML 1.2 core schema. Spaces and tabs after `:` or
before scalar/flow values after `-` separate tokens; they are not value content.
Tabs inside quoted scalar content remain literal. Block indentation, including
compact block collections after `-`, remains space-only. These distinctions follow
[YAML 1.2.2 separation rules](https://yaml.org/spec/1.2.2/#62-separation-spaces).
More-indented content in folded (`>`) scalars, including lines containing only
excess spaces, is reported as `unsupportedConstruct` instead of silently folded.
Ordinary folded scalars with default, strip (`-`) or keep (`+`) chomping remain
supported, as do literal (`|`) scalars with more-indented content.
Anchors, aliases, tags, merge keys, complex keys, several documents and scalars spanning lines are
reported as `unsupportedConstruct` with their position; nothing executable is
read.

Inline comments in the markdownlint policy follow markdownlint's line model:
`markdownlint-disable`/`-enable` with rule numbers, names or tags separated by
spaces (none means all rules) change the state from their own line on;
`-disable-line` and `-disable-next-line` affect one line; `-disable-file` and
`-enable-file` set the initial state of every line in written order, so a
later `enable` can lift a `disable-file`; `capture` saves the state and
`restore` returns to it (or to the initial state). A finding is suppressed
when its first line is disabled. Unknown names are reported but the rest of
the comment applies; rules without a native equivalent are skipped. Native
`gmsetzer-` comments keep working beside them. Differences, all reported as
directive issues: `markdownlint-configure-file` is not supported yet; an
`enable` that names a rule the configuration leaves disabled cannot start it;
an `enable` or `enable-file` without names lifts suppressions but never
starts a rule the configuration leaves disabled, while markdownlint starts every
rule (a retained configuration divergence shows MD041);
comments spanning lines are ignored, as markdownlint does, but reported. Only
comments the parser recognises apply, while markdownlint also reads comment
text inside code, escapes and front matter.

### Host settings support

**Unreleased, WP09b.** A settings screen in which every rule can be switched
and tuned stays in the consuming application; GMSetzer supplies its data and
operations without UI types. The screen is driven by the catalogue, so later
rule packages need no settings work.

- **Global switches.** `LintConfiguration.off` runs no rule and reads no
  directive; a host toggles between it and its compiled configuration. The
  layer key `fixes` (`LintFixOffer`: `all`, the default, `safe` or `none`)
  filters the proposals findings carry without changing the findings; the
  nearest layer that sets it wins and it is part of `identity`. Consents that
  single fixes need are granted when fixes are applied. `directives: disabled`
  switches inline comments off.
- **Rules and availability.** `LintRuleCatalog.builtIn.descriptors` lists every
  rule with category, tags and English/German texts.
  `availability(of:in:)` answers whether a rule can run for a context and,
  if not, gives the same reason and detail an analysis reports in
  `skippedRules` (missing extension, missing requirement, workspace scope), so a
  screen can show the rule as unavailable instead of hiding it.
- **Typed option controls.** `LintOptionKind.control` (`LintOptionControl`:
  boolean, integer, number, choice, string, string list, regular expression,
  list, object, one-of) with `integerRange`, `numberRange`, `choices`, `element`,
  `fields` and `alternatives` describes the control; `accepts(_:)` validates input before compiling.
  `LintOptionControl` is open: an unknown control needs a fallback such as a
  JSON text field. Every built-in option has a default that its kind accepts
  and an English and German explanation. `LintOptionKind.oneOf(_:)` accepts a
  value matching at least one alternative; MD022 uses an integer or a list of
  integers, with each alternative exposing its own control.
- **Differences and reset.** `configuration.differences(from:for:)` lists the
  rules whose enabled state, severity or options differ from a baseline, such
  as a preset compiled alone. `layer.resetting(_:to:catalog:)` resets one rule,
  the rules of a tag or all rules: `.inherited` removes the layer's influence,
  so the preset or the layers below decide; `.ruleDefaults` keeps whether the
  rule is enabled and restores its default severity and options. The result is
  exact for every document key, in path overrides too; an assignment that also
  selects other rules is split into canonical per-rule assignments.
- **Validation.** Compiler issues carry `selector`, `rule` and `option` besides
  code, range and localized text, so a screen can mark the field.
- **Persisting.** `LintConfigurationWriter.write(_:extends:)` writes a native
  layer as canonical `.gmsetzerlint.json`: fixed key order (`extends`,
  `preset`, `directives`, `fixes`, `rules`, `overrides`), assignments in layer
  order, two-space indentation and the shortest value form. Reading the bytes
  gives the same layer apart from origin and ranges. Comments of a hand-written
  file are not kept, and a number with an integral value reads back as an
  integer. A layer in another profile, with a selector repeated in one rule
  list, with a path override without patterns or with a non-finite number is
  not written; the result carries an issue instead of bytes.

```swift
var host = LintConfigurationLayer(origin: "host", preset: .recommended)
host.assignments.append(LintRuleAssignment(selector: "gmsetzer.lint.hard-tabs",
    setting: LintRuleSetting(enabled: true, options: LintObject([("spaces_per_tab", .integer(4))])!)))
let changed = LintConfigurationCompiler.compile([host]).configuration
    .differences(from: LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "preset",
        preset: .recommended)]).configuration, for: nil)   // hard-tabs
host = host.resetting([LintRuleID("gmsetzer.lint.hard-tabs")!])  // back to the preset
let file = LintConfigurationWriter.write(host).bytes             // .gmsetzerlint.json
```

### Native inline directives (1.1 development, WP08)

Configure rules through `LintConfigurationCompiler` first. Eligible HTML comments
may suppress findings of those rules; they never activate a disabled rule:

```markdown
<!-- gmsetzer-disable gmsetzer.trailing-whitespace -->
This region may contain trailing whitespace.
<!-- gmsetzer-enable gmsetzer.trailing-whitespace -->

<!-- gmsetzer-disable-next-line whitespace -->
Only the next physical line is excluded.
```

- Commands: `gmsetzer-disable`, `gmsetzer-enable`, `gmsetzer-disable-line`,
  `gmsetzer-disable-next-line`, `gmsetzer-disable-file`.
- Optional selectors are separated by whitespace or commas: canonical rule IDs,
  catalogue tags, or qualified foreign aliases with a verified mapping. Native
  names are case-sensitive. No selectors means every catalogued rule. Empty
  comma fields, unknown commands/selectors, ambiguous bare foreign names and
  unverified mappings reject the entire comment and change no scope.
- Region disable starts after its comment, enable ends the region before its
  comment. Repeating disable replaces the selected rule's previous region.
  Line commands target the closing delimiter's physical line or its next line.
  File commands apply to earlier and later source and document-level findings;
  region enable does not undo a file command. A range must fit wholly inside
  one scope; adjacent scopes are not joined. Zero-width locations exclude the
  ending boundary except at EOF, where even an empty final line is addressable.
- Only parser-recognised HTML comments apply. Code, escaped/entity text, raw
  script/style/textarea/title content, quoted attributes, PI, CDATA and opaque
  custom subtrees are excluded. Multiline comments inside lists and blockquotes
  retain the exact original UTF-8/CRLF positions.
- `LintReport.directiveIssues` carries invalid/unsupported directive messages
  separately, in document coordinates, with `LintMessages` English/German
  lookup. These issues are never suppressed or mixed into `diagnosticReport`.
  `.complete` still means all enabled runnable rules completed, not that there
  are no directive issues.
- Processing is bounded by `LintRunControl.maximumDirectives` (default/maximum
  10,000). Limit overflow reports `.directiveLimitReached`, with no rules run
  under a partial map. Suppressed candidates do not consume the finding limit.
- `gmsetzer.lint.unused-suppression` is an explicit opt-in rule with no automatic
  removal fix. It reports disable comments that suppressed no finding from an
  enabled rule. It runs only after a complete ordinary-rule run, does not count
  its own findings as usage, and lets overlapping applicable scopes share usage.
  If ordinary analysis or directive preparation is incomplete before this rule
  starts, `skippedRules` records `.incompleteRun` (`incomplete-run`); its `detail`
  is the run's `LintCompleteness.rawValue`. This includes missing/unsupported
  context, finding limits, cancellation and directive limits. A disabled rule
  gets no entry, and an existing prerequisite skip is not duplicated. Ordinary
  findings and the run's completeness are preserved.
  It is not in the native presets and claims no foreign parity yet.
- `.disabled` ignores all comments. Off mode produces no directive issues.
  `.markdownlint` permits native directives and markdownlint's comments (WP09,
  see [markdownlint import](#markdownlint-import)).

The planned collection is named **GMSetzer Lint**. New rules use stable,
descriptive IDs such as `gmsetzer.lint.heading-increment`, with separately
localisable display names. Qualified foreign references such as
`markdownlint/MD001` become configuration aliases only for validated mappings
and declared profiles. Existing 1.0 identifiers keep their meaning.

`SetzerAnalysis` depends only on `SetzerSyntax`; it never reparses, renders or
accesses files/UI/network. `NativeAnalyzer.analyze` takes an existing document,
`MarkdownDialect` identity (default `.commonMark`; `.gfm` and custom
non-empty identifiers are possible) and a typed configuration. Rules default to
an empty set. Provider: `gmsetzer.native`, version `GMSetzerVersion.current`
(prepared release identity `1.0.0`). Findings are style warnings. Analysis walks the tree
once per rule family, keeps protected ranges in source order without sorting,
validates suppression bounds with the constant-size boundary check (no position
index) and matches suppressions per rule with a sorted cursor.

| Rule | Scope and example | Advisory fix |
| --- | --- | --- |
| `gmsetzer.heading-level` | Global source-order heading sequence; initial level at most 1, subsequent level at most previous + 1. `# A` then `### B` warns on B | None; changing intended hierarchy is ambiguous |
| `gmsetzer.duplicate-heading` | Repeated decoded heading text, whitespace collapsed; case-sensitive, byte-exact Unicode identity. `# A *one*` then `# A one` warns with related first heading | None |
| `gmsetzer.trailing-whitespace` | Space/tab suffixes in paragraph/heading trivia; skips code, HTML, references, unknown custom contexts and semantic hard breaks. `text SPACE TAB` warns | Remove exact original whitespace |

Headings inside unknown custom containers are excluded. Empty list-marker
whitespace is outside the prose rule: removing it could change Markdown meaning.
Heading findings address the whole offending heading, not an invented marker.
Explicit `NativeSuppression(rule:range:)` values suppress only fully contained
primary findings of that rule. Suppression does not change heading history.
Ranges must follow the source boundary policy. No inline comment directive,
markdownlint compatibility or broader lint catalogue is claimed.

The `NativeAnalysisMessages.text(for:languageTag:)` lookup, shipped in 0.5.0, supplies
English/German text for these findings and the whitespace fix title. English
defaults remain unchanged; heading findings additionally supply the integer
`maximumLevel` argument. Locale selection and display stay with the consumer.
See the [stable message catalogue](#native-message-catalogue) for exact keys,
argument schemas, v0.4.0 compatibility and fallback behavior.

Configuration identities are deterministic, independent of Set ordering and
process hashing. Invalid suppressions throw provider errors, never document
findings; an empty dialect identifier cannot be constructed. CommonMark literal fallbacks remain valid.

### Portable diagnostic and edit values

`DocumentDiagnostic` carries a provider/code, category/severity, message key,
structured arguments/default text, primary location, related locations and
optional advisory fixes. A location is an original `SourceRange`, physical-line
start or explicit document scope. Empty source ranges are caret/insertion
locations; consumers must not widen them to neighboring characters.

Native finding/fix keys and argument schemas are documented in the
[message catalogue](#native-message-catalogue). An optional Foundation-free
English/German lookup is available;
the consumer still chooses its language and owns presentation. Analysis
results retain English defaults and do not depend on a process locale.

`DiagnosticReport` owns the exact source bytes and records provider version,
dialect and configuration identity. It validates findings against that source.
Ordering is source offset (document first), descending severity, code/message
key, then stable emission order. Node indices and finding indices are local to
this result, never identities across edits. Consumers choose their own revision
or content identity outside the library; there is no required session-ID or
revision type.

`SuggestedEdit` stores original-byte ranges, expected bytes and replacement
bytes, preserving malformed UTF-8. `SuggestedFix` sorts edits and rejects invalid
expected lengths, overlap and ambiguous insertion boundaries. All expected
bytes are checked before `applying(to:)` returns a replacement snapshot. It
never mutates an editor, filesystem or application model.

Matching only edited substrings is not a full revision precondition. A consumer
must ensure that the source/configuration used for a chosen fix is still current.
An interactive application applies edits through its own atomic undo/composition-
safe path; a command-line consumer can use the pure byte operation directly.
Platform editing APIs may impose stricter grapheme boundaries. Such consumers
reject unsupported edits rather than rounding or silently widening a range.

### Consumer adapter guidance

A consumer can wrap a result with its own immutable revision/content identity,
parser/provider versions, dialect and configuration fingerprint. It rejects late
results after text/configuration changes. UTF-16 conversion must use the same
original byte snapshot: scalar, replacement-subpart, surrogate and CRLF interiors
are rejected, never rounded. This preserves intended locations after emoji,
combining text, RTL/CJK, malformed bytes or stripped container prefixes.

Interactive consumers schedule parsing off their input path, apply temporary
syntax/diagnostic decorations without text or undo mutations, defer conflicting
updates during marked-text composition, and compose overlapping syntax/search/
diagnostic presentation deterministically. Selection and IME retain priority.
Accessible navigation exposes message and severity as well as color. Fixes are
explicit user choices. These are consumer responsibilities, not UI implementations
or platform types supplied by GMSetzer.

## Native message catalogue

### Presentation without reanalysis

```swift
import GMSetzer

let document = MarkdownParser().parse("# Start\n\n### Next\n")
let report = try NativeAnalyzer.analyze(document,
    configuration: NativeAnalysisConfiguration(rules: [.headingLevel]))
if let finding = report.findings.first {
    let text = NativeAnalysisMessages.text(for: finding.message, languageTag: "de-DE")
    // Überschrift überspringt eine Ebene (höchstens Ebene 2 erwartet).
}
```

Call the same function on `fix.message` for a suggested fix title. Choosing a
language does not parse again, modify a finding/fix, change source ranges or
apply an edit. It is not an analysis configuration option and does not change
`NativeAnalysisConfiguration.identity`. The caller owns locale preferences,
UI updates and any cache of presented strings; include the selected language
in such a presentation cache.

There is no `Locale.current`, global language setting, resource bundle,
Foundation import or runtime dependency. Lookup uses the case-insensitive
primary BCP 47 language subtag: `en`, `en-US`, `EN-gb` select English; `de`,
`de-DE`, `DE-ch` select German. Regions do not select separate translations.
The function is not a complete language-tag validator or locale negotiation
service. Empty/unsupported language identifiers and underscore-style identifiers
such as `de_DE` return the message's exact `defaultText`.

### Stable key and argument catalogue

These keys and the names, types and meaning of required arguments form the
consumer translation contract. Additional keys/arguments may be added; an
existing key or required argument must not be repurposed. Display wording may
improve without changing finding identity or meaning. Argument values are
portable `SyntaxValue` values, not text extracted from an English sentence.

| Message key | Required arguments | English text / `defaultText` | German text |
| --- | --- | --- | --- |
| `gmsetzer.heading-level` | `maximumLevel`: `.integer`, 1…6; highest allowed level at this heading, previous heading level + 1, initially 1 | Heading skips a level (expected at most {maximumLevel}). | Überschrift überspringt eine Ebene (höchstens Ebene {maximumLevel} erwartet). |
| `gmsetzer.duplicate-heading` | None | Heading repeats an earlier heading. | Überschrift wiederholt eine frühere Überschrift. |
| `gmsetzer.trailing-whitespace` | None | Trailing whitespace has no Markdown meaning. | Leerraum am Zeilenende hat keine Markdown-Bedeutung. |
| `gmsetzer.remove-trailing-whitespace` | None; suggested fix title | Remove trailing whitespace. | Leerraum am Zeilenende entfernen. |

The braces above document interpolation; the API returns the final plain
string.
Unknown keys, missing `maximumLevel`, a non-integer value or a value outside
1…6 return the original `defaultText`. Additional arguments are ignored. Old
v0.4.0 heading messages have no structured maximum and therefore keep their
original English text; the lookup does not infer numbers by parsing it.
Other providers' keys are not translated by this catalogue. Lookup never
changes a message key, arguments, the original English fallback, severity,
locations, related locations, fixes or report stamps.
