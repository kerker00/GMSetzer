# GMSetzer 1.3 — public Markdown writer and HTML input

**Status:** published as [1.3.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.3.0);
WP13.1–3 implemented and qualified, merged into main via
[PR #99](https://github.com/kerker00/GMSetzer/pull/99) as `d285409`. The contained
feature branch is removed and the normal checkout is on main. Owner direction:
23 December 2026. Annotated `v1.3.0` targets `ca7d158`; published at
`2026-12-23T15:52:34Z`. The previous 1.2.0 tag remains unchanged. See the
[release record](../Validation/Release/1.3.0.md) for final main/tag qualification
and verified public archives. This plan supersedes the former roadmap ordering: writing moves from
1.4 to 1.3, HTML input follows it in 1.3, and additional syntax/general tree
transformations were deferred. The subsequent owner-agreed
[1.4 scope](release-1.4-writer-completeness.md) prioritizes subtree output and
writing existing extensions; new syntax and general transformations remain later work.

**Scope refinement:** the owner also requested a plan for structured conversion
reports, strict/best-effort modes, caller-controlled links/images and HTML
fragments. These are required 1.3 scope. Subtree output is a separately gated
optional package; it must not delay the required writer/HTML delivery.

## Implementation map

| Package | Implemented surface |
| --- | --- |
| WP13.1 | `SetzerMarkdown.MarkdownWriter`, reparsing/structural verification, shared `ConversionReport`/modes/limits and `GeneratedDocumentBuilder` |
| WP13.2 | `MarkdownWriterOptions`: indentation, markers/numbering, fences, final LF and preserved soft breaks |
| WP13.3 | `HTMLReader.read`/`markdown`, explicit input modes, separate HTML provenance, RFC 3986 base resolution and safe destination mapping |
| WP13.4 | Explicitly deferred to 1.4; complete-document output is the 1.3 boundary |

The umbrella re-exports the new seventh product. Documentation/API tooling,
Swift Package Index configuration and independent consumer sources include it.
See [public contracts and examples](../MarkdownConversion.md) and
[candidate notes](../Releases/1.3.0.md). Custom extension syntax has explicit
refusal/fallback rather than claimed Markdown support. Prose reflow is excluded
to preserve hard/soft-break semantics. Raw Markdown HTML remains serialized
under the caller's existing trust policy; imported HTML uses mandatory filtering.

## Goal and delivery order

Provide a public, consumer-neutral API for writing a validated AST as normalized
CommonMark/GFM. Reuse it for HTML conversion and future document-import adapters.
GMSetzer owns syntax emission, formatting options and semantic preservation;
consumers own commands and I/O. Implement all code independently from written
contracts and our own fixtures, following the repository provenance rules.

| Order | Package | Acceptance prerequisite |
| --- | --- | --- |
| 1 | WP13.1 — public writer and semantic contract | Node/profile matrix, generated-source ownership, shared reports and strict/best-effort policies defined before implementation |
| 2 | WP13.2 — formatting options | Writer correctness; deterministic option validation and normalized output |
| 3 | WP13.3 — HTML input | Accepted writer; documents/fragments, bounded HTML subset, reports and caller-controlled links/images |
| Optional | WP13.4 — subtree Markdown output | Required packages accepted; self-contained selection/reference contract and focused acceptance |
| Gate | WP13.R — integrated qualification | All three required packages, any included optional package, documentation and independent public-API examples |

HTML import takes priority over new authoring syntax. Define a bounded HTML
subset before implementation; do not make the writer depend on arbitrary HTML,
OCR or browser fidelity. Scope changes require an explicit plan update rather
than silently dropping the HTML package from 1.3 acceptance.

## WP13.1 — public writer and semantic contract

Expose AST-to-Markdown serialization through a public API, available from the
umbrella product and an appropriate lower-level module. Review module placement
before implementation; this plan does not freeze new symbol or product names.
Keep the existing 1.x API source compatible, Foundation out of the core, runtime
dependencies absent and Linux supported. No file/network/process access enters
the library. Reuse the public document/traversal model rather than serializing
private storage or introducing a CLI-specific document representation.

Define the input validation, CommonMark/GFM output profile and supported-node
matrix explicitly. Cover built-in blocks and inlines, references, hard/soft
breaks, code, nested lists, raw HTML and GFM tables/tasks/autolinks/strikethrough.
For every selected extension and custom node, specify supported serialization,
an explicit caller policy or refusal. A CommonMark target must reject GFM-only
semantics unless the caller explicitly selects a documented lossy conversion.
Incomplete or refused output must never be reported as a successful complete
serialization. Define output/work budgets and cancellation behavior.

Validated trees from importers must be writable without original Markdown
spelling or collected syntax tokens. Audit the existing DocumentBuilder/source
contracts: add a compatible generated-tree construction path if needed, rather
than weakening existing original-byte guarantees. Distinguish imported HTML
provenance, generated content and new output coordinates; never invent original
Markdown ranges or reuse stale token positions. General mutation visitors and
source-splice editing are separate work.

Define semantic equivalence before writing tests. Compare ordered document
structure and decoded values: headings, emphasis/code, link/image destinations
and titles, text and hard/soft breaks, list start/tightness/nesting, task states,
table alignments/cells and declared extension payloads. State allowed
normalizations such as reference-to-inline links and heading spelling. Ignore
source offsets, token identities and formatting choices in this comparison.
Do not use equal rendered HTML as the sole oracle; it can hide semantic losses.

**Acceptance:** parse → write → parse preserves the specified semantic model
under the same profile/extension configuration. Own expected fixtures cover
every supported node, escaping, delimiter collisions, code fences, nested
containers, Unicode, empty documents, reference resolution and refusal paths.
Include public-API examples for parsed and generated trees. Exercise the
protected CommonMark/GFM fixtures; classify any excluded round-trip case
explicitly without removing or weakening parser baseline protection.

### Shared conversion reports and modes — required

Design the public result/report contract first in WP13.1 and reuse it in the
HTML reader. Return typed diagnostics with stable machine-readable identifiers,
stage, severity, action (preserved, normalized, simplified, omitted or refused),
reason and document-local node identity or input range when available. Specify
which facts are per-node and which are aggregate counts; unchanged nodes need
not create one diagnostic each. No diagnostic may invent a source range for
generated content. Message wording is not an identifier. JSON/terminal
presentation belongs to adapters.

Use a strict default: unsupported semantic loss refuses a complete conversion.
An explicit best-effort policy permits only documented simplifications or
omissions and reports each loss. Classify harmless normalization separately
from semantic loss. For example, changing a heading marker is normalization;
flattening a table with merged cells loses structure. HTML wrapper removal may
be harmless when all child semantics survive. Security filtering applies in
both modes and is reported; removing unsafe content must never be treated as
lossless success. Strict mode refuses such a loss, while best effort may return
the safely filtered result with diagnostics.

Distinguish complete/lossless-within-contract, complete-with-loss, refused,
cancelled and limited outcomes. These are conceptual states, not frozen enum
names. A partial buffer is never a successful complete result. Bound diagnostic
storage too: aggregate counts and an explicit truncation/completeness indicator
must prevent a capped report from appearing exhaustive. When composing HTML
read and Markdown write, retain stage/ordering and propagate all losses and
incomplete states into the final result.

**Acceptance:** the same unsupported input refuses in strict mode and produces
the documented fallback plus a loss diagnostic in best effort. Own expected
reports cover normalization versus loss, unsupported custom nodes, unsafe
content, missing provenance, diagnostic caps, cancellation and limit refusal.
Repeated runs have deterministic report order. A composed HTML-to-Markdown
result cannot hide a reader loss behind a successful writer result.

## WP13.2 — formatting options

Provide documented defaults and validated options for indentation, unordered
list marker, ordered-list delimiter/numbering, fence character/minimum length
and line wrapping. Specify final newline/blank-line normalization. Options may
change spelling only within the semantic contract; refuse invalid combinations.
Use longer fences and escaping where payloads require them. Keep code, raw HTML,
URLs, tables and significant breaks protected from unsafe wrapping. Define a
preserve-soft-breaks/no-reflow default before offering optional wrapping rules.

**Acceptance:** repeated write/parse/write is byte-stable for a fixed
configuration. Option combinations preserve semantic equivalence, including
list continuation indentation, tight/loose lists, nested quotes, delimiter-like
text and fence-like code. Unsupported or lossy cases produce explicit results.

## WP13.3 — HTML input

Read a tolerant, declared subset of HTML into a validated document tree, then
use the public writer to produce Markdown. Initial scope: headings, paragraphs,
emphasis, links, images, lists, block quotes, code and representable GFM tables.
Define fragment/document handling, character references, whitespace and pre/code
rules, relative URLs without implicit fetching, malformed nesting, and handling
of unsupported table spans or layout-only elements. Reuse existing generated
entity data where appropriate. Optional extensions need separate coverage.

Specify text fallback, omission or refusal per unsupported element, with visible
conversion diagnostics. Scripts/styles/active content and event attributes are
discarded; Markdown destinations follow the existing safe URL policy. Never
fetch images, stylesheets or linked resources. Bound input size, nesting, work
and output; hostile or malformed input must terminate deterministically within
those controls. Define cancellation and partial-result/refusal behavior.

**Acceptance:** HTML rendered by GMSetzer reads back equivalently for the
declared subset (render/read/render); HTML/read/write/parse preserves that
subset's semantics. Independent foreign-HTML fixtures cover entities, malformed
markup, unsafe URLs, unsupported layouts, conversion diagnostics and limits.
Foreign HTML has no general fidelity guarantee; strict mode accepts only the
declared lossless subset and best effort exposes documented losses. Neither
mode promises to reproduce CSS, browser layout or arbitrary source bytes.

### HTML documents and fragments — required

Offer explicit document and fragment entry points or an equivalent input-mode
option. Accept standalone paragraphs, lists, tables and inline runs without
requiring html/body wrappers. Define root construction for mixed block/inline
content, multiple top-level nodes, leading/trailing whitespace and empty input.
Specify deterministic handling/refusal of context-dependent fragments such as
an isolated table row. Do not infer input mode from brittle markup heuristics.
Clipboard acquisition, platform clipboard formats and their byte-offset
envelopes remain adapter responsibilities.

**Acceptance:** equivalent supported document bodies and fragments yield the
same semantic tree/Markdown. Own fixtures cover inline-only and mixed content,
multiple roots, list/table fragments, malformed/context-dependent fragments,
entities, empty input and strict/best-effort outcomes. No browser DOM or UI
framework is needed.

### Link and image policy — required

Let callers provide an optional explicit base URL and a pure destination-mapping
hook for links and images. Freeze URI-reference resolution and validation rules
before implementation, including relative paths, parent segments, fragment-only
and query-only references, scheme-relative references, percent encoding and
Unicode. Preserve relative destinations when no base is supplied. An HTML base
element must not silently override the caller's base; document its handling.
Use standards-based URI rules within the portable dependency constraints.

Define the sequence: decode the HTML attribute, validate the input destination,
resolve against the optional base, invoke the mapper, then validate the final
destination using the existing safety policy and escape it for Markdown.
Unsafe input is refused/filtered before the mapper and mapper output cannot
bypass safety checks. The mapper receives typed link/image context, original
and resolved destinations, title/alt information and available provenance. Its
explicit decisions are keep, replace or refuse; intentional changes remain
visible in the report. Preserve image alt text and titles where representable.
Document that callbacks are a caller trust boundary, outside enforceable work
budgets; they must not perform hidden I/O within the conversion contract.

The library never downloads, copies or embeds resources. Adapters can prepare
a mapping from remote images to local asset paths and pass it to the converter.
Resource discovery/acquisition and later file writes remain adapter work.

**Acceptance:** fixtures cover relative/base URL combinations, Unicode and
encoded paths, fragments/queries, malicious schemes and HTML base elements;
mapper keep/replace/refuse paths, unsafe replacement URLs, deterministic
invocation order and image alt/title preservation. Exercise both modes and
verify that conversion has no network or filesystem dependency.

## WP13.4 — subtree Markdown output (optional)

**Decision:** deferred to 1.4. No partial public selection API is included in
1.3; its requirements below remain the follow-up design, outside this release gate.

Start only after WP13.1–3 acceptance. Decide inclusion before release
qualification; if not ready, defer it explicitly to 1.4 without delaying 1.3.
Rebuild this package's evidence if its implementation changes required output.

Accept a validated document-bound subtree/section selection using the 1.2
ownership/query contracts, not raw byte slicing. Define supported block roots
and ordered section blocks first; arbitrary inline spans are outside this
package. Preserve nested context or explicitly refuse selections that cannot
stand alone. Reject foreign/stale node identifiers and invalid selections.

Make output self-contained: inline resolved reference links/images or emit
needed definitions, and include required footnotes when that extension is
supported. Handle definition collisions, references outside the selection and
unsupported dependencies through the shared modes/report. Never silently omit
a dependency or include unrelated document content. Compare reparsed output
with the declared selected semantic model, not the whole input document.

**Acceptance:** own fixtures cover section/subtree selection, nested containers,
references defined outside the selection, repeated labels, footnote dependencies,
empty selections, invalid ownership and deterministic output. Compile a public
consumer example and retain normalization stability and semantic round trips.

## CLI and future import adapters

GMSetzerCLI owns `mdsetzer format`, Markdown output selection, file discovery,
stdin/stdout, `--check`, preview/diff, exit codes and controlled overwriting.
It adopts a tested published writer tag; CLI milestones remain independent.
Any apply path must retain the CLI's stale-source/race/refusal checks. The core
does not overwrite files or implement terminal previews.

Future scans and image/PDF documents use OCR/layout recognition → validated
tree → Markdown writer. OCR engines, PDF/image decoders, provider integrations,
resource loading and confidence review belong in adapters, outside 1.3. A later
import contract must describe page/region provenance, recognition uncertainty,
reading order, tables and unsupported layout. Keep imported provenance separate
from generated Markdown ranges. Generated-tree acceptance in WP13.1 prepares
this path without selecting an engine or promising a scan-conversion release.

## WP13.R — integrated qualification

Require WP13.1–3 and reviewed additive APIs, public documentation and own
semantic fixtures. Preserve published parser/lint/fix/HTML behavior and every
protected 652 CommonMark and 672 GFM ID without compensating regressions.
Run the relevant macOS/Linux Debug/Release suites, minimum Swift 6.2 checks,
warnings-as-errors DocC catalogs, frozen API/source compatibility checks,
independent consumers and declared Apple-target builds for the release source.
Adapt documentation/API checks if module placement adds a product; do not
silently omit the writer from coverage. Builds do not prove minimum-OS/device
runtime behavior.

The required gate includes shared reports/modes, both HTML input modes and the
link/image policy. Record the explicit include/defer decision for WP13.4; if
included, its public API, semantics and platform checks join the release gate.
No optional feature may remain advertised as delivered without that evidence.

Record actual evidence and remaining limits. The owner requested implementation
through completed qualification and an opened PR; necessary tests, branch pushes
and that PR are authorized by this session. Full benchmarks are not required.
Prepare release
identity, notes and exact-source qualification after acceptance; publication
requires separate owner authorization. No consumer checkout is needed to build,
test or release the library.

## Qualification record — 23 December 2026

Runtime, manifest, consumer and fixture qualification targets `8f0c793`
([CI51356154846](https://github.com/kerker00/GMSetzer/actions/runs/51356154846)).
The earlier `b7ce549` CI run was intentionally cancelled to include the final
generated-custom-fallback input-budget regression; it is not acceptance evidence.
Final descriptive documentation changes preserve the qualified runtime sources.

| Check | Executed scope/result |
| --- | --- |
| Local macOS 27.2.1 arm64, Apple Swift 6.4.2 | At the `b7ce549` full-suite checkpoint, Debug/Release each pass 705 tests (691 + 14 corpus tests), repository tools pass 116 Debug tests, and an independent path-based client passes nine public-API groups. All seven DocC archives and frozen API guard pass. The final `8f0c793` fallback-budget regression and all conversion/spec checks pass 18 focused tests locally. |
| CI Linux x86_64, Swift 6.2.0 | At `8f0c793`, Debug/Release each pass 705 tests in 85 suites; repository tools pass 116 Debug tests. Anonymous-HTTPS clients resolve the exact commit and pass nine public-API groups in each configuration, with runtime identity 1.3.0. |
| CI DocC/API, Apple Swift 6.2.3 | Seven warnings-as-errors catalogs pass; 1,826 source declarations preserve the frozen 1.0 API. All 115 new `SetzerMarkdown` declarations have source comments. |
| CI macOS Intel, Apple Swift 6.2.3 | At `8f0c793`, Debug/Release each pass 705 tests in 85 suites; repository tools pass 116 Debug tests. Anonymous-HTTPS clients resolve the exact commit and pass nine public-API groups in each configuration, with runtime identity 1.3.0. |
| CI Apple deployment builds, Xcode 26.2 / Swift 6.2.3 | All seven Release variants pass for all seven modules: macOS15 ARM64/x86_64, iOS18 ARM64 device and ARM64/x86_64 simulator, visionOS2 ARM64 device/simulator. Build proof only, not minimum-OS/device runtime proof. |

**Integrated result:** all four executed jobs succeed in CI51356154846.
PR #99 merged as `d285409`, with the same tree as accepted `68515a5`. Runtime
Swift sources, Package.swift, tests, consumer and executable tooling remain
byte-identical to qualified `8f0c793`; subsequent changes only reconcile
descriptive documentation. The earlier results retain their exact-source scope;
subsequent exact-main and tagged publication checks are recorded in the
[1.3 release record](../Validation/Release/1.3.0.md).

The protected 652 CommonMark and 672 GFM IDs pass without baseline changes.
An additional writer check exercises all 1,324 examples under the selected full
CommonMark/GFM profiles with structural verification, secondary rendered-output
comparison and byte-stable repeated normalization; no example refuses.
Original GFM parser conformance retains its established per-example selections.
New focused cases include generated/unrepresentable trees, formatting options,
significant raw-HTML EOF linefeeds, strict/best-effort reports and caps, HTML
documents/fragments, entities, whitespace, lists/tasks/tables, hostile attributes,
safe URL resolution/mapping, provenance, limits and cancellation.

Local commands: `swift test`, `swift test -c release`,
`swift test --package-path Tools/SetzerTools`, and the repository `setzer-tools`
`build-docs`/`check-api` commands. Local sandbox execution used isolated SwiftPM
and Clang cache paths; Release dSYM generation required sandbox escalation.
CI was dispatched with `apple_targets=true` and `release_consumer=true`.
The unrelated development-benchmark job is intentionally skipped; no sampling
or new performance verdict is claimed. Raw logs and hashes remain in ignored
`.artifacts/1.3`, not in Git.

No new Linux aarch64, minimum-OS/device runtime or SPI hosting qualification is
claimed. The SPI configuration includes the new catalog, but a future published
tag is still required for hosting/version adoption. Optional WP13.4 remains
deferred. Publication, tagging and merge remain separate owner decisions.
