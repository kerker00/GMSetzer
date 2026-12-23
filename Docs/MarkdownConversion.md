# Markdown writing and HTML import — 1.3

Merged into main via [PR #99](https://github.com/kerker00/GMSetzer/pull/99)
as `d285409`, now published as [1.3.0](Releases/1.3.0.md). Import
`SetzerMarkdown` directly or use the `GMSetzer` umbrella. The new seventh
library product has only in-package dependencies, uses no Foundation and
performs no file, process or network access.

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

Custom syntax (including optional math, footnotes, front matter and admonitions)
is not claimed to have writer support in 1.3. Strict mode refuses it. Best effort
uses explicit custom leaf text or compatible child content and reports loss;
mixed-role structures that cannot form valid Markdown still refuse. Raw HTML
in an existing Markdown AST is retained verbatim: writing is serialization, not
sanitization. Consumers rendering it must retain their normal HTML trust policy.
Existing Markdown link/image destinations also retain their decoded semantic
values; importing foreign HTML and rendering HTML have separate safe-URL policies.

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
overwriting belong to GMSetzerCLI. Optional subtree/section output (WP13.4) is
deferred to 1.4; 1.3 writes complete validated documents. OCR, image/PDF decoding,
layout recognition and provider integrations remain future adapters feeding the
same generated-tree/writer path. No OCR engine or new authoring syntax is added.
