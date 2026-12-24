# Document transformations — unreleased 1.5

WP15.1–2 merged into `main` via PR #103 (`521cba5`); not published.
PR #105 integrated the architecture corrections from PR #104 into `main`
as `606f3e4`. They remain unpublished.
Import `SetzerMarkdown` or the `GMSetzer` umbrella. The published release remains
1.4.0. WP15.1 supplies whole-document semantic copying, preflight, independent
execution, provenance and budgets. WP15.2 adds scoped heading-level changes.
WP15.3–4 and integrated branch acceptance merged into `main` through
[PR #106](https://github.com/kerker00/GMSetzer/pull/106) as `24cd13c`; unpublished.
They add destination mapping and ordered combination under the
[delivery plan](Plans/release-1.5-document-transformations.md).

## Plan, inspect and execute

```swift
import GMSetzer

let input = DocumentServices(MarkdownParser(profile: .gfm).parse("# Title\n\nBody.\n"))
let transformer = DocumentTransformer()
let preparation = transformer.prepare(input)
if let plan = preparation.value {
    // Inspect preparation.report before executing this immutable plan.
    let result = transformer.execute(plan, on: input)
    if let output = result.value {
        let generatedDocument = output.document
        let generatedView = output.services
        let provenance = output.origins
        // The caller owns rendering, serialization and any file transaction.
    }
}
```

`transformer.copy(input)` composes the same preparation and execution contract.
Only `complete` returns a value; `refused`, `limited` and `cancelled` return nil.
Planning never exposes a partially admitted plan. Execution never exposes a
partial tree or provenance table. Each execution creates a fresh `DocumentServices`
owner; repeating a plan gives equivalent content with different generated handles.

The plan freezes the input view, options and limits. Execution requires that
exact view or a value copy of it. A new view over identical bytes, a changed
snapshot and the generated result view are all foreign. Execution uses plan
settings even if invoked through a differently configured transformer.

## Adjust heading levels — WP15.2

```swift
let preparation = transformer.prepare(input, headings: .shift(by: 1))
if let plan = preparation.value {
    // Complete typed edits remain available even with zero retained diagnostics.
    for edit in plan.headingEdits {
        print(edit.originalLevel, edit.level)
    }
    let result = transformer.execute(plan, on: input)
}

// A convenience operation applies a simultaneous mapping of original levels.
let result = transformer.adjustHeadings(input, using: .mapping([1: 2, 2: 3]))

if let section = input.sections().value?.sections.first {
    let scoped = transformer.adjustHeadings(input, using: .shift(by: 1),
        scope: .section(startingAt: section.heading, includeSubsections: true))
}
```

`HeadingLevelChange.shift(by:)` admits deltas -5...5; every selected target must
still lie in 1...6. For example, shifting H6 by +1 refuses the entire plan, without
clamping or returning earlier edits as a usable plan. Extreme integers refuse as
invalid configuration. `mapping` admits at most six keys, with keys and targets in
1...6; absent keys retain their original level. Mappings apply simultaneously:
`[1: 2, 2: 3]` makes an original H1 into H2, not H3. A zero shift, empty map,
identity mapping or heading-free scope completes with no heading edits. Invalid
configuration refuses even for an empty document. A mapping may intentionally
change hierarchy; no inferred repair, reordering or synthetic headings occur.

| Scope | Meaning |
| --- | --- |
| `.document` (default) | Every eligible heading in the supplied snapshot |
| `.subtree(handle)` | An owned node and its descendants; selecting just a heading changes only that heading |
| `.section(startingAt: handle, includeSubsections: true)` | A heading and following siblings until the next equal/lower-level sibling heading |
| `.section(startingAt: handle, includeSubsections: false)` | The heading and following siblings until any next sibling heading |

Scopes are resolved from the original tree before any edit. A section never
escapes its immediate structural container, including nested quotes, list items,
alerts, callouts and footnotes. Headings in descendant containers do not terminate
the enclosing section; eligible headings inside selected body blocks are also
adjusted. This works with generated source-free documents and non-preorder flat
storage; no original byte range is used to infer membership.

Only native alert/callout/footnote body containers opt into traversal of custom
content for heading edits. Other custom subtrees (including opaque math, metadata
and callout titles) remain unchanged. Selecting an opaque node itself is a no-op;
a handle below an opaque barrier refuses. Existing HTML, code, math, custom
attributes and heading-like strings are never parsed for hidden headings.
Retention options still apply to the entire output, including content outside
the requested edit scope. Foreign/stale handles refuse; a section must start at
an owned eligible heading.

Each complete plan exposes `headingEdits` in original preorder, with old owned
handles, original levels and validated targets. Only actual changes appear;
ordinary copy plans expose an empty list. Execution uses these frozen edits,
preserves all other content/topology and returns the full source-free document
with the same complete per-node origin table as copying. Inline heading content,
links (including fragments), images and section order stay unchanged. Heading
levels may change the resulting outline hierarchy; slugs and links are not
invented or rewritten. Writer normalization remains a separate verified step.

## Map decoded link/image destinations — WP15.3

```swift
let prepared = transformer.prepare(input, destinations: { context in
    // Trusted synchronous code, called once per eligible node during planning.
    switch context.kind {
    case .link:
        guard context.destination.hasPrefix("/docs/") else { return .keep }
        return .replace("https://example.test" + context.destination)
    case .image: return .keep
    }
})
if let plan = prepared.value {
    let completeEdits = plan.destinationEdits
    let result = transformer.execute(plan, on: input)
}

let mapped = transformer.mapDestinations(input,
    policy: DestinationURIPolicy(allowsRelativeDestinations: false)) { _ in .keep }
```

`DocumentTransformScope` selects the document, an owned subtree or a section with
original sibling/container boundaries. Selection edits the whole retained snapshot;
it does not extract content. Opaque HTML/custom payload strings and children below
opaque barriers are not mapping candidates. Native Markdown body containers remain
eligible; other custom wrappers, including callout titles, remain opaque for this
operation, matching the existing structural scope boundary. Invalid or foreign selections refuse before the mapper runs.

The complete original payload and retention policies are admitted before caller
code runs. Each eligible decoded destination is checked against `DestinationURIPolicy`
before its callback; every `.replace` value is size-admitted and checked again.
Default link schemes are HTTP/HTTPS/mailto/tel; images admit HTTP/HTTPS. Relative
references, fragments and network-path references are allowed by default. Callers
can disable all relative destinations and explicitly choose absolute schemes with
`HTMLURLScheme`; each scheme set has at most 256 names of at most 128 UTF-8 bytes.
ASCII controls, DEL and backslashes always refuse. This is scheme admission,
not full URL validation, origin authorization or resource existence checking.

Resolved reference links participate as typed links. Titles, children, order and
all unselected nodes remain unchanged. The callback sees the existing single-pass
decoded string; there is no second entity/percent decoding, base-URL resolution,
download, path discovery or write. `.keep`, `.replace` and `.refuse` are explicit;
refusal or any later error prevents the entire plan. Actual byte-spelling changes
appear in complete `destinationEdits`, even when diagnostics are truncated.
Execution uses frozen replacements and never calls the mapper again. A callback
is trusted caller code; its allocation, side effects and running time cannot be
rolled back or interrupted by the library. It should be pure and bounded.

## Combine ordered content — WP15.4

```swift
let other = DocumentServices(MarkdownParser(profile: .gfm).parse("## Appendix\n"))
let preparation = transformer.prepareCombination([
    DocumentCombinationInput(input), DocumentCombinationInput(other)
], options: DocumentCombinationOptions(metadata: .refuseMultiple))
if let plan = preparation.value {
    let renames = plan.footnoteRenames
    let result = transformer.execute(plan, on: [input, other])
}

let combined = transformer.combine([.init(input), .init(other)],
    options: .init(metadata: .select(input: 0), fragments: .preserve))
// select(input: 0) requires exactly one root metadata block in that input.
```

Input slots define body order. Each slot can select a document, standalone block
subtree or original container-scoped section with `DocumentTransformScope`.
Inline nodes, isolated list items and table rows/cells refuse as document roots.
An empty input list creates an empty source-free document. Repeated views copy
content intentionally and have distinct slot namespaces. Execution requires the
exact views in the same order, including repeated slots. A plan freezes all
semantic payloads, collision repairs, options and limits.

Typed footnote references close transitive dependencies outside the selection in
bounded discovery order. Shared/cyclic definitions are included once per input;
references still bind to their originating definitions. Duplicate definitions in
one input under parser label equivalence refuse, even outside the selection.
Missing selected references, invalid typed labels and footnotes under opaque
custom ancestors refuse (native Markdown bodies and structured callout titles
remain eligible). If a required ancestor encloses selected content,
refuse rather than duplicate or silently widen that scope.

Reserve every original normalized definition label before assigning replacements.
The first copied definition keeps its label. Later collisions receive fresh ASCII
`gms-<one-based-input>-<positive-attempt>` names, skipping occupied candidates.
All corresponding typed definitions and calls change together. Parser full case
folding applies without NFC/NFD normalization or escape/entity decoding; footnote
labels retain the existing writer grammar (nonempty, no ASCII whitespace/control,
valid bracket escapes, at most 999 scalars / 3,996 UTF-8 bytes). Original derived
number/occurrence attributes are removed; `Footnotes.Index` derives combined
numbering. Execution verifies every resulting reference against its expected
originating definition, not merely equal rendered HTML. Complete `footnoteRenames`
remain available independently of diagnostic retention.

`CombinationMetadataPolicy.refuseMultiple` keeps at most one selected root metadata
block and hoists it first. Multiple blocks refuse. `.omit` explicitly removes all
selected metadata; `.select(input:)` chooses the sole root metadata block from that
zero-based slot, even outside its content scope, and omits the others. Chosen data
is materialized verbatim, without a YAML/TOML decoder or object merge. Explicitly
omitted leaf metadata need not decode successfully; selected metadata with children
refuses. Omission/selection has explicit report entries.

`CombinationFragmentPolicy.preserve` reports each typed fragment-only destination
and keeps it verbatim; `.refuseInternal` refuses it. No slug scheme, heading ID,
explicit-ID repair or hidden HTML/custom rewrite is inferred. Apply a destination
mapping first when the caller knows the intended target. Other destinations are
preserved; combination does not grant URI safety. Differing input rendering
policies require an explicit `renderingPolicy`; nil requires all policies equal.

`CombinedDocument.origins` maps every non-root generated node to an original
handle and zero-based input slot in output preorder. The synthesized root has no
invented single origin; `sourceRoots` records every original document root in
slot order. This differs deliberately from single-input `TransformedDocument`,
whose root has one origin. Generated ranges/source/tokens stay empty. Some
source-projection queries cannot describe source-free text; inspect semantic node
data with `walk` or write and reparse before asking source-coordinate queries.

The independently compiled [public consumer](../Tools/ReleaseConsumer/main.swift)
shows HTML import → heading adjustment → destination mapping → combination,
plus cyclic footnotes and explicit metadata choice. It uses public products only.

## Ownership, semantics and source

Every `Document` input is already structurally validated and immutable. Preflight
additionally admits source/node limits, requires no parse diagnostics, walks
linked-tree preorder, checks depth and aggregate payload/work, and enforces
retention policy. The generated tree is validated again before publication.
Non-preorder flat storage is supported; child/sibling relationships are preserved.

The output has an empty source buffer, empty node ranges, no contributing source
segments, no syntax tokens and no original-source diagnostics. Rendering policy,
semantic payloads, native extension data and custom leaf fallbacks are retained,
except for the explicitly requested edits or combination policies described above.
Source-backed YAML/TOML front matter becomes explicit verbatim `format`/`content`
attributes. Invalid UTF-8 metadata refuses with its original metadata-node handle
rather than replacement-decoding it. Both original-byte and generated-content
forms pass their content-size admission before materialization.
Existing source-free metadata stays verbatim. No YAML/TOML decoder is introduced.

`origins` contains exactly one old/new handle pair per generated node, including
root, in linked-tree preorder. Use the retained input view to obtain old source
ranges; generated handles belong exclusively to `output.services`. No generated
Markdown offsets or imported HTML/page coordinates are fabricated.

Native footnotes (including existing number/occurrence attributes), opaque TeX,
alerts, callouts and callout titles are preserved apart from requested edits.
Single-input operations retain the whole document; dependency extraction and
collision repair belong to combination, not copying or scoped edits. Metadata
selection/omission is explicit; no YAML/TOML object merge is performed.
Both footnote HTML presentation APIs identify calls by node index, so empty
generated ranges do not collapse distinct references, IDs or backlinks.
Preservation does not certify that an arbitrary generated extension payload is
serializable as Markdown. The writer separately verifies output with matching
extension flags and semantic reparsing. Copying leaves decoded link/image
destinations unchanged, including unsafe schemes already in the input, and supplies
no new URI approval. Destination rewriting and its URI policy belong to WP15.3.

## Explicit opaque-content policy

Native ownership comes from the shared descriptor-derived `NativeExtensions`
registry; declared editable body kinds remain separate from opaque payloads.
Raw HTML and unknown custom kinds refuse by default. Callers can explicitly retain
either category:

```swift
let transformer = DocumentTransformer(options: .init(
    rawHTML: .retain, unknownCustomNodes: .retain))
```

Retention preserves payloads, children and fallbacks without interpreting hidden
links/headings or sanitizing HTML. It records a `retained` decision per opaque
node. Source-dependent third-party behavior must be handled by the caller: original
bytes are not retained as generated provenance. Native front matter receives the
specific materialization described above. No rendering permission is granted by
retaining HTML; existing renderer trust controls still apply.

## Reports and limits

Transform reports are separate from conversion-loss reports. Extensible actions
are `normalized`, `changed`, `retained` and `refused`. Heading plans emit one
`changed` decision per actual level change; ordinary copying emits none. These
are planning decisions, not a claim that an incomplete operation published edits.
Single-input findings use input preorder. Combination records dependency discovery
in slot order first, then copy traversal order (chosen metadata first), followed
by any terminal failure. The bounded diagnostics array and uncapped `diagnosticCount`
are independent of completion; inspect `diagnosticsComplete` for truncation.
Execution carries the plan's decisions once, adding only an execution failure.

| Code | Meaning |
| --- | --- |
| `transform.heading-level-changed` | An explicit planned heading edit; typed old/new levels are in `plan.headingEdits` |
| `transform.invalid-heading-change` | Shift or mapping configuration is invalid |
| `transform.invalid-heading-scope` | Foreign view handle or non-heading section start; foreign handles are not reported as input origins |
| `transform.opaque-heading-scope` | Selected handle is below an opaque custom barrier |
| `transform.heading-level-range` | A selected heading would leave 1...6 |
| `transform.destination-changed` | Actual destination replacement; complete details in `destinationEdits` |
| `transform.unsafe-destination`, `transform.unsafe-replacement` | Original/replacement URI scheme or spelling refused |
| `transform.destination-refused`, `transform.invalid-uri-policy` | Caller refusal or oversized URI configuration |
| `transform.invalid-destination-scope`, `transform.opaque-destination-scope` | Invalid/opaque selection for destination mapping |
| `transform.invalid-combination-scope`, `transform.opaque-combination-scope` | Invalid/opaque combination selection |
| `combine.footnote-dependency`, `combine.footnote-renamed`, `combine.footnote-numbering` | Dependency inclusion, collision repair or removal of old derived numbering |
| `combine.metadata-selected`, `combine.metadata-omitted`, `combine.fragment-preserved` | Explicit metadata/fragment decisions |
| `combine.foreign-view`, `combine.selection-context`, `combine.rendering-policy` | Wrong ordered input views, non-standalone selection or conflicting render flags |
| `combine.invalid-footnote`, `combine.ambiguous-footnote`, `combine.missing-footnote` | Invalid label, duplicate input definition or missing selected dependency |
| `combine.opaque-footnote`, `combine.overlapping-dependency`, `combine.binding-mismatch` | Unsafe hidden binding, scope widening or failed origin-binding verification |
| `combine.invalid-metadata-selection`, `combine.metadata-selection`, `combine.multiple-metadata` | Invalid input index, missing/nonunique chosen metadata or unresolved conflict |
| `combine.metadata-position`, `combine.invalid-metadata`, `combine.internal-fragment` | Invalid metadata position/shape or explicitly refused fragment |
| `transform.front-matter-materialized` | Representation normalization into verbatim generated metadata |
| `transform.raw-html-retained`, `transform.custom-node-retained` | Explicit opaque retention |
| `transform.foreign-view` | Execution view differs from the admitted owner |
| `transform.invalid-limits` | Invalid configuration; refusal without a trap |
| `transform.incomplete-input` | Parser diagnostics prevent complete transformation |
| `transform.raw-html`, `transform.custom-node` | Content retention was not authorized by options |
| `transform.invalid-payload`, `transform.invalid-tree` | Materialization or structural validation refused |
| `transform.limit.source`, `.nodes`, `.depth`, `.payload`, `.work` | Declared bound reached; each suffix uses the full `transform.limit.` prefix |
| `transform.cancelled` | Cooperative caller cancellation |

Limits apply independently to preparation and execution. Defaults admit 8 MB
original source, 16 MB aggregate logical payload, 200,000 nodes, depth 128,
64 million work units and 256 retained findings. Source/payload/work/diagnostic
caps may be zero; nodes must be positive; depth is 0...256. Invalid values refuse.
Provenance and complete heading/destination/footnote edit lists are bounded by
the admitted node count. Combination counts aggregate full input sources/nodes
(including every input root) and separately caps output nodes including its new root.

Payload accounting includes text/code/HTML, link/image strings, raw reference
definitions, custom kind names, attribute keys/strings, scalar values, container
entries, table alignments, metadata and fallbacks, including source-free inputs.
Tree and attribute nesting have the same configured cap but independent depth
origins. Attribute keys are processed in sorted order with work reserved before
sorting. Scope lookup, section membership and heading planning also consume work
and cancellation checks; they do not bypass whole-document admission. Destination
replacement payloads are charged in addition to original payloads,
including same-spelling replacements. Combination conservatively charges complete
original semantic payloads plus copied/materialized payloads and rename strings;
selection and explicit omission do not bypass admission. Execution reserves that
frozen aggregate charge and independently budgets copying and binding validation.
These are logical budgets, not precise retained/RSS measurements.

Cancellation is checked before work and at traversal, payload, copying and
provenance checkpoints. The synchronous final `Document` validation is bounded by
admitted nodes/payloads, charged beforehand, and polled immediately before/after;
it cannot be interrupted internally. Callbacks and individual admitted decoding/
sorting/validation operations have no wall-clock deadline. No partial result is
returned if cancellation is observed after validation.

## Validation scope

See [the development record](Development.md#15--document-transformation-foundation-feature-branch)
for commands, exact source scope and executed local/CI evidence. Protected specification fixtures and the
frozen 1.0 compatibility baseline remain unchanged. No publication or final-main release qualification is inferred from branch checks.
The published identity remains 1.4.0; tagging, source archives and release publication
remain separate owner-controlled gates.
