# Document transformations — unreleased 1.5 / WP15.1–2

WP15.1–2 merged into `main` via PR #103 (`521cba5`); not published.
Architecture corrections from PR #104 merged into the transform branch as
`50a6c70` and await the follow-up merge into `main`.
Import `SetzerMarkdown` or the `GMSetzer` umbrella. The published release remains
1.4.0. WP15.1 supplies whole-document semantic copying, preflight, independent
execution, provenance and budgets. WP15.2 adds scoped heading-level changes.
Destination mapping and combination remain WP15.3–4 in the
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

## Ownership, semantics and source

Every `Document` input is already structurally validated and immutable. Preflight
additionally admits source/node limits, requires no parse diagnostics, walks
linked-tree preorder, checks depth and aggregate payload/work, and enforces
retention policy. The generated tree is validated again before publication.
Non-preorder flat storage is supported; child/sibling relationships are preserved.

The output has an empty source buffer, empty node ranges, no contributing source
segments, no syntax tokens and no original-source diagnostics. Rendering policy,
semantic payloads, native extension data and custom leaf fallbacks are retained,
except for explicitly requested heading-level edits.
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
alerts, callouts and callout titles are preserved apart from requested heading
changes in eligible body containers. Results always contain the whole document;
there is no dependency extraction, collision resolution or metadata merge yet.
Preservation does not certify that an arbitrary generated extension payload is
serializable as Markdown. The writer separately verifies output with matching
extension flags and semantic reparsing. Existing decoded link/image destinations,
including unsafe schemes already in the input, are unchanged; copying supplies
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
are planning decisions, not a claim that an incomplete operation published edits. Findings are deterministic in input preorder followed by any
terminal failure. The bounded diagnostics array and uncapped `diagnosticCount`
are independent of completion; inspect `diagnosticsComplete` for truncation.
Execution carries the plan's decisions once, adding only an execution failure.

| Code | Meaning |
| --- | --- |
| `transform.heading-level-changed` | An explicit planned heading edit; typed old/new levels are in `plan.headingEdits` |
| `transform.invalid-heading-change` | Shift or mapping configuration is invalid |
| `transform.invalid-heading-scope` | Foreign view handle or non-heading section start; foreign handles are not reported as input origins |
| `transform.opaque-heading-scope` | Selected handle is below an opaque custom barrier |
| `transform.heading-level-range` | A selected heading would leave 1...6 |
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
Every provenance table and complete heading-edit list is bounded by the admitted node count.

Payload accounting includes text/code/HTML, link/image strings, raw reference
definitions, custom kind names, attribute keys/strings, scalar values, container
entries, table alignments, metadata and fallbacks, including source-free inputs.
Tree and attribute nesting have the same configured cap but independent depth
origins. Attribute keys are processed in sorted order with work reserved before
sorting. Scope lookup, section membership and heading planning also consume work
and cancellation checks; they do not bypass whole-document admission. These are logical budgets, not precise retained/RSS measurements.

Cancellation is checked before work and at traversal, payload, copying and
provenance checkpoints. The synchronous final `Document` validation is bounded by
admitted nodes/payloads, charged beforehand, and polled immediately before/after;
it cannot be interrupted internally. Callbacks and individual admitted decoding/
sorting/validation operations have no wall-clock deadline. No partial result is
returned if cancellation is observed after validation.

## Validation scope

See [the development record](Development.md#15--document-transformation-foundation-feature-branch)
for commands and actual local evidence. Protected specification fixtures and the
frozen 1.0 compatibility baseline remain unchanged. No 1.5 publication, minimum
Swift qualification, fresh Linux execution, Apple SDK matrix or consumer adoption
is inferred from local tests. Integrated acceptance remains WP15.R.
