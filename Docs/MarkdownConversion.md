# Markdown writing, selections and HTML import

Merged into main via [PR #99](https://github.com/kerker00/GMSetzer/pull/99)
as `d285409`, now published as [1.3.0](Releases/1.3.0.md). Import
`SetzerMarkdown` directly or use the `GMSetzer` umbrella. The new seventh
library product has only in-package dependencies, uses no Foundation and
performs no file, process or network access.


**Published 1.4:** [PR #101](https://github.com/kerker00/GMSetzer/pull/101),
merged as `8d66c13`, adds owned subtree/
section output and opt-in writing of existing front matter, footnotes, math,
alerts and callouts. These additions are in [1.4.0](Releases/1.4.0.md); see the
[release record](Validation/Release/1.4.0.md).

## Write an existing document

```swift
import GMSetzer

let parser = MarkdownParser(profile: .gfm)
let document = parser.parse("# Title\n\n- [x] Done\n")
let writer = MarkdownWriter(options: .init(flavor: .gfm, indentation: 2,
    bullet: .dash, orderedDelimiter: .period, fence: .backtick))
let result = writer.write(document)
if let markdown = result.markdown {
    // Complete output; consumers decide where it goes.
    print(markdown)
}
```

CommonMark is the writer default. GFM output must be explicit for tasks, tables
or strikethrough. Built-in blocks/inlines, links/images, code, references and raw
HTML are supported. Reference links are emitted inline with resolved destination
and title; unused reference definitions are omitted with normalization findings.
Lists retain ordered start, nesting and tightness. Marker spelling, fences and
heading spelling can normalize. Adjacent lists may need an alternate marker to
preserve their boundary. Text is escaped conservatively to avoid new syntax.

Indentation is 2...4 columns, extended as necessary for an ordered marker's
width. Choose unordered marker, ordered delimiter/increment policy, fence
character/minimum length (3...128), and final-newline policy. Longer fences are
chosen when payloads contain the chosen fence; backticks in info strings select
tilde fences. Soft breaks are preserved: no prose reflow or embedded-code
formatter is included. Output normalization is stable when reparsed and written
again with the same options.
Significant trailing linefeeds inside unterminated raw HTML (for example pre)
retain their AST literal count, overriding final-newline spelling policy.
The parser may already have normalized a missing source EOF newline into that
literal; this is semantic serialization rather than original-byte preservation.

Every output is reparsed using the requested CommonMark/GFM grammar and compared
against ordered decoded AST semantics, independent of HTML rendering. Text-node
splitting, source coordinates, reference spelling, list marker spelling and
empty versus absent code info are normalized. Link/image destinations and titles,
heading levels, code literals, hard/soft breaks, list start/tightness/nesting,
task state and table alignments/cells remain significant. Rendering-policy flags
are not AST content and follow the selected output grammar on reparsing.
An unrepresentable generated tree is refused even in best effort; partial or
semantically unverified Markdown is never exposed. For example, a generated
fenced-code literal without its required terminal LF cannot be preserved.

With the unchanged default options, optional/custom syntax still refuses in
strict mode. Best effort uses explicit custom leaf text or compatible children
with loss reports; structures that cannot form verified Markdown still refuse.
Existing extensions can now be explicitly enabled as described below. Raw HTML
in an existing Markdown AST is retained verbatim: writing is serialization, not
sanitization. Consumers rendering it must retain their normal HTML trust policy.
Existing Markdown link/image destinations also retain their decoded semantic
values; importing foreign HTML and rendering HTML have separate safe-URL policies.

## Select a subtree or section — 1.4

```swift
let services = DocumentServices(document)
if let section = services.sections().value?.sections.first {
    let body = writer.write(services, section: section,
        includeHeading: false, includeSubsections: true)
    let headingOnly = writer.write(services, subtree: section.heading)
    let wholeSection = writer.write(services, sectionStartingAt: section.heading)
}
```

Handles must belong to this exact `DocumentServices` view. Copying that view
preserves ownership; a new view over identical bytes, a new parse or a changed
snapshot cannot reuse its handles. A root subtree selects the complete document.
Other subtree roots must be standalone blocks; inlines, individual list items,
table rows and cells refuse with `writer.selection-context`. No arbitrary byte
range becomes an independently valid Markdown selection.

A section consists of its heading and following siblings in the same container,
ending before the next heading of equal/lower level. Excluding subsections stops
before any following heading. Flags independently control heading/subsection inclusion;
an empty body writes an empty string. `sectionStartingAt:` takes an owned heading
handle and works for generated trees and container headings as well. This does
not change `DocumentServices.source(of:)` or invent original byte extraction
ranges for generated/container sections.

Resolved links/images stay inline, requiring no external reference definitions.
Enabled footnotes include their transitively required definitions exactly once,
in first-discovery order, retaining the original label spelling. Shared/cyclic
references terminate; nested dependency roots are deduplicated. A dependency
that encloses the requested subtree refuses (`writer.overlapping-dependency`).
Footnote number/occurrence attributes are derived for the selected scope and
ignored by the semantic comparison; definition content and label bindings are
preserved. Duplicate normalized definition labels anywhere in the input refuse
(`writer.ambiguous-footnote`), as do missing generated references. Definitions
inside selected content stay present, including unused ones. Document metadata
outside the selection is omitted; explicitly selected metadata must lead output.

Selection admission applies source/node limits to the owning snapshot. Ownership,
dependency traversal, copying, emission and verification share one cooperative
work budget. Preparation refuses instead of exposing an incomplete closure.
Findings refer to original node identities/ranges; generated content has no
invented source coordinates. The input snapshot remains unchanged.

## Write existing extensions — 1.4

```swift
let options = MarkdownWriterOptions(flavor: .gfm,
    extensions: [.frontMatter, .footnotes, .math, .alerts, .callouts])
let writer = MarkdownWriter(options: options)
```

Each flag is independent; `.all` selects all five. Unknown bits refuse. The old
initializer and default empty selection remain available. Emission and reparse
use the same built-in implementation/profile selection, without arbitrary
third-party callbacks. These flags enable existing grammars, not new syntax.

| Grammar | Preserved contract | Explicit refusals |
| --- | --- | --- |
| Front matter | YAML/TOML format and verbatim UTF-8 content, including CRLF/NUL | Invalid UTF-8, misplaced metadata, delimiter collisions or generated nonempty content without a final line terminator |
| Footnotes | Raw labels, definition bodies and resolved dependency graph | Duplicate normalized labels, missing targets, invalid label grammar/payloads or enclosing dependencies |
| Math | Inline/display/fenced format and exact opaque TeX | Unrepresentable whitespace/dollar/fence boundaries; generated multiline display without terminal LF or fenced TeX without required LF |
| Alerts | Category and ordered body blocks | Malformed payloads or unrepresentable nesting |
| Callouts | Type, fold, raw custom-title Markdown and its parsed children, ordered body | Invalid type/fold/title topology, multiline titles or inconsistent generated payloads |

Text dollars use numeric entities when math is enabled, keeping them separate
from adjacent math delimiters. Carets are escaped when footnotes are enabled, so
ordinary link labels cannot become footnote references. Digit text after inline math uses
an entity to avoid the existing closing-delimiter digit restriction; decoded
text is unchanged. Code and raw HTML retain their existing literal treatment.
Math fence width grows for payload collisions. Display and fenced math formats
remain distinct. Callouts emit lowercase types, retaining their distinction from
uppercase alert markers when both grammars are enabled. Custom title spelling
stays verbatim because the public callout payload exposes it.

Generated custom nodes use the existing schemas: math `format`/`tex`; footnotes
`label` with optional derived integer `number`/`occurrence`; alerts `type`;
callouts `type`/`fold` and optional `title` plus a `callouts.title` block containing
one paragraph. Normal tree roles/children must be valid. Unknown attributes on
recognized payloads cannot silently disappear. Semantic verification includes
extension attributes/children, opaque literals and footnote definitions, rather
than using HTML equivalence as a surrogate.

`GeneratedDocumentBuilder.appendFrontMatter(format:content:)` supplies a
source-free metadata leaf with explicit `format`/`content` attributes. This
representation is for writing, not original-byte `FrontMatter` source extraction.
Source-backed nodes continue to use original source segments and must not
substitute a generated `content` attribute. Recursive custom attributes and
fallback strings are included in payload/depth/work accounting.


## Document transformations — unreleased 1.5

WP15.1–2 add whole-document copy plans, scoped heading shifts/level mappings,
fresh source-free snapshots and explicit old/new origin handles. They merged
into `main` via PR #103 (`521cba5`) and remain unpublished, without changing the
writer's conversion semantics. PR #105 integrated the architecture corrections
from PR #104 into `main` as `606f3e4`; those changes remain unpublished. Transform reports are separate from
conversion losses. See the [transformation contract](DocumentTransformations.md)
for scopes, retention, ownership, independent phase budgets and complete-only
results. WP15.3–4 and integrated branch acceptance merged through
[PR #106](https://github.com/kerker00/GMSetzer/pull/106) as `24cd13c`, still
unpublished: decoded destination mapping revalidates replacements; ordered
combination reconciles cyclic/shared footnotes and selects/omits conflicting
metadata explicitly. These operations preserve the writer's separate loss policy
and do not add resource access, implicit slug repair or YAML/TOML merging.

## Build without original Markdown

```swift
var builder = GeneratedDocumentBuilder()
let heading = try builder.append(.heading(level: 1))
try builder.append(.text("Imported title"), to: heading)
let document = try builder.build()
let result = MarkdownWriter().write(document)
```

Root zero, payload validation and parent/child topology follow `DocumentBuilder`.
The snapshot has empty source, zero-length ranges and no original-source tokens.
Those empty ranges carry no imported provenance. Keep HTML/page/region source
coordinates separately; existing source-backed APIs retain their exact-byte
contract. General tree mutation, source splicing and stale-selection handling
are not added by this constructor.

## Import HTML documents or fragments

```swift
let reader = HTMLReader(inputMode: .fragment, mode: .strict,
    flavor: .gfm, baseURL: "https://example.test/articles/") { context in
    context.kind == .image ? .replace("assets/picture.png") : .keep
}
let converted = reader.markdown("<p>A <a href='../guide'>guide</a>.</p>")
let imported = reader.read("<h1>Imported</h1><p>Text</p>")
// imported.sourceRanges maps generated node indices to original HTML bytes.
```

Both explicit input modes accept the supported body grammar; document wrappers
are optional and fragments may contain inline runs or multiple block roots.
The subset tokenizer is deterministic and bounded; it is not the HTML browser
tree-construction algorithm. Common omitted p/li closing tags are handled;
unmatched closes or unsupported malformed structures report loss/refusal.
Isolated table rows/cells lack required context and refuse in strict mode.

Supported content includes headings, paragraphs, emphasis/strong/strikethrough,
links/images with titles/alt text, hard breaks, quotes, lists with ordered starts,
leading task checkboxes, code/pre, thematic breaks and GFM tables. Layout wrappers
and plain spans preserve their child content. HTML whitespace collapses across
inline boundaries. Preformatted literals retain LF-normalized text. Language
classes on pre/code become fence info. Entities decode once, including legacy
no-semicolon aliases, attribute exceptions and HTML numeric correction rules.

Representable tables need a header row and consistent column alignments.
Merged cells, per-cell alignment differences, body header cells, missing headers,
uneven rows and unsupported table content require reported simplification or
refusal. Unknown elements flatten their children in best effort. Comments,
unsupported metadata, styles, IDs and unsupported semantic attributes are reported
when removed. The caller's base URL wins; an HTML base element reports omission.
The head container itself is outside body semantics; title/meta/link metadata in
head is ignored, while active content and base elements still report findings.

Scripts, event attributes, active/opaque embedded content and unsafe URLs cannot
reach the generated tree. This also applies inside list items, tables and code.
Strict mode refuses the conversion on such loss; best effort safely omits the
content and reports it. This subset conversion does not promise arbitrary CSS,
browser layout, form behavior or rich-clipboard envelope compatibility.

## Destinations and resource ownership

Input destinations are entity-decoded, stripped of HTML URL edge spaces and
safety-checked, resolved against an
optional absolute caller base URL, then passed to a pure mapping hook and
safety-checked again. Relative references remain relative without a base. URI
resolution follows RFC 3986 component merging/dot removal, including fragment,
query and authority references; percent escapes and Unicode spelling are retained.
ASCII control characters and backslashes are rejected. Default permitted schemes
are the existing HTML defaults: http, https and mailto. Explicit safe-scheme
configuration uses `HTMLURLScheme`; callbacks cannot bypass it.

The callback receives kind, original/resolved destination, title, alt text and
HTML input range. Keep, replace and refuse are explicit decisions. Intentional
replacement is a reported normalization; refusal loses the destination and obeys
the selected mode. Unsafe input never reaches the mapper. Resource downloads,
asset copying, path preparation and file writes remain adapter responsibilities.

## Results, diagnostics and limits

Strict mode is the default. Best effort is explicit and permits only documented
fallbacks. Inspect `status`: complete, completeWithLoss, refused, limited or
cancelled. Only the two complete states expose output/tree. Diagnostics have
stable codes, stage, severity, action, explanatory text and optional input node
or byte range. Text is not an identifier. No finding invents a source range for
generated Markdown content.

`diagnosticCount` and `lossCount` include findings omitted by the diagnostic
storage cap; `diagnosticsComplete` reveals truncation. Findings are deterministic
for a fixed input/configuration/pure callback. Normalization is distinct from
semantic loss. Composed HTML-to-Markdown results retain stages and reader losses
even when the writer succeeds. Original HTML ranges remain on reader findings;
writer findings use its own source-free input/node identity.

`ConversionLimits` bounds input bytes, output bytes/decoded import payload,
nodes, depth, work counters and retained findings. Writer input caps apply to
the original bytes and separately to aggregate semantic string payloads. Invalid
options refuse. Cancellation callbacks are checked at work checkpoints. These
are per-stage cooperative limits, not elapsed-time, exact allocation or peak-RSS
guarantees; reparsing is synchronous and charged by output size. Trusted mapping
and cancellation callbacks must return promptly and are outside enforceable
budgets. The caller controls scheduling. No partial buffer escapes on failure.

## Boundaries

`mdsetzer format`, stdin/stdout, `--check`, previews, diffs, exit codes and safe
overwriting belong to GMSetzerCLI. Version 1.3 writes complete validated
documents; 1.4 adds the selections above. OCR, image/PDF decoding,
layout recognition and provider integrations remain future adapters feeding the
same generated-tree/writer path. No OCR engine or new authoring syntax is added.
