# Document transformation foundation — unreleased 1.5 / WP15.1

Implemented on `feature/1.5-transform-foundation`; not merged or published.
Import `SetzerMarkdown` or the `GMSetzer` umbrella. The published release remains
1.4.0. This first package supplies whole-document semantic copying, preflight,
independent execution, provenance and budgets. Heading changes, destination
mapping and combination remain WP15.2–4 in the [delivery plan](Plans/release-1.5-document-transformations.md).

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

## Ownership, semantics and source

Every `Document` input is already structurally validated and immutable. Preflight
additionally admits source/node limits, requires no parse diagnostics, walks
linked-tree preorder, checks depth and aggregate payload/work, and enforces
retention policy. The generated tree is validated again before publication.
Non-preorder flat storage is supported; child/sibling relationships are preserved.

The output has an empty source buffer, empty node ranges, no contributing source
segments, no syntax tokens and no original-source diagnostics. Rendering policy,
semantic payloads, native extension data and custom leaf fallbacks are retained.
Source-backed YAML/TOML front matter becomes explicit verbatim `format`/`content`
attributes. Invalid UTF-8 metadata refuses rather than replacement-decoding it.
Existing source-free metadata stays verbatim. No YAML/TOML decoder is introduced.

`origins` contains exactly one old/new handle pair per generated node, including
root, in linked-tree preorder. Use the retained input view to obtain old source
ranges; generated handles belong exclusively to `output.services`. No generated
Markdown offsets or imported HTML/page coordinates are fabricated.

Native footnotes (including existing number/occurrence attributes), opaque TeX,
alerts, callouts and callout titles are copied. This is a whole-document copy:
there is no dependency extraction, collision resolution or metadata merge yet.
Preservation does not certify that an arbitrary generated extension payload is
serializable as Markdown. The writer separately verifies output with matching
extension flags and semantic reparsing. Existing decoded link/image destinations,
including unsafe schemes already in the input, are unchanged; copying supplies
no new URI approval. Destination rewriting and its URI policy belong to WP15.3.

## Explicit opaque-content policy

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
are `normalized`, `changed`, `retained` and `refused`; copying currently emits no
`changed` actions. Findings are deterministic in input preorder followed by any
terminal failure. The bounded diagnostics array and uncapped `diagnosticCount`
are independent of completion; inspect `diagnosticsComplete` for truncation.
Execution carries the plan's decisions once, adding only an execution failure.

| Code | Meaning |
| --- | --- |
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
Every provenance table is bounded by the admitted node count.

Payload accounting includes text/code/HTML, link/image strings, raw reference
definitions, custom kind names, attribute keys/strings, scalar values, container
entries, table alignments, metadata and fallbacks, including source-free inputs.
Tree and attribute nesting have the same configured cap but independent depth
origins. Attribute keys are processed in sorted order with work reserved before
sorting. These are logical budgets, not precise retained/RSS measurements.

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
