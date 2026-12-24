# GMSetzer 1.5 — validated document transformations

**Status: WP15.1–4, branch acceptance and 1.5.0 release preparation merged; publication gated.**
The owner agreed the sequence on 23 December 2026.
The prerequisites are complete: 1.4.0 is published and bounded WP-R2 merged
through [PR #102](https://github.com/kerker00/GMSetzer/pull/102) as `60e9599`.
WP15.1–2 merged into `main` via PR #103 as `521cba5`, with validation recorded
below and in the development handbook. They are not published. PR #104 merged
architecture corrections into the transform branch as `50a6c70`; PR #105
subsequently integrated that work into `main` as `606f3e4`, still unpublished.
[PR #106](https://github.com/kerker00/GMSetzer/pull/106) merged WP15.3–4 and the
WP15.R branch checks into `main` as `24cd13c`. Final-main release qualification and
publication remain separate; published runtime identity is still 1.4.0.

The owner commissioned 1.5 release preparation on 24 December 2026.
[PR #107](https://github.com/kerker00/GMSetzer/pull/107), merged as `181e205`, sets
candidate runtime identity on `main` to 1.5.0, adds
[versioned notes](../Releases/1.5.0.md) and gives the native macOS qualification
lane 45 minutes including cache save (Linux remains 30 minutes). Branch checks
cover the new identity and release preflight. After merge/documentation cleanup,
require a complete single-attempt exact-main run of all six jobs before tagging.
Final qualification receipts remain outside Git, so recording them does not
invalidate their exact source. A source preparation merge does not publish a tag
or release.

## Goal and boundaries

Provide portable transformations for imported and existing Markdown documents:
adjust heading hierarchies, rewrite link/image destinations, and combine chosen
blocks/sections/documents. Build on 1.2 ownership/services and the verified 1.4
writer. Keep CommonMark/GFM defaults, opt-in extension semantics, 1.x source APIs,
all protected example IDs and the dependency/Foundation-free library boundary.

Transforms return a new validated source-free snapshot. All generated ranges
are empty; old original source is never attributed to changed content. Preserve
explicit mappings to old document/node origins separately. Old handles remain
valid only for their old view and cannot select the new snapshot. Source-splice
editing, general mutable tree access and original-token repair are outside scope.

| Package | Deliverable | Acceptance |
| --- | --- | --- |
| WP15.1 | Shared transform plans, results, provenance and budgets | Preflight ownership/structure/configuration; deterministic reports; no partial tree after refusal, limit or cancellation; immutable inputs and new-view ownership |
| WP15.2 | Heading hierarchy changes in a selected scope | Explicit level delta/target mapping; refuse levels outside 1...6 rather than clamping; retain inline content and section ordering |
| WP15.3 | Link/image destination mapping | Pure typed callback over decoded existing destinations; keep/replace/refuse; caller-selected URI policy; no downloads, resource discovery or file writes |
| WP15.4 | Combine selected content with dependency reconciliation | Explicit input order; bounded footnote closure and deterministic collision renaming with reference rewrites; explicit document-only metadata policy; no silent metadata merge |
| WP15.R | Integrated acceptance and consumer adoption example | Source-free and source-backed inputs; original nodes unchanged; generated provenance explicit; writer/reparse semantic verification; public API/DocC, protected corpora, minimum-Swift native and Apple-build checks |

## Design decisions (WP15.1 foundation and later operation contracts)

- WP15.1 supplies a read-only whole-document copy plan plus a synchronous `copy`
  convenience operation with the same preflight/validation contract. Execution
  checks the admitted services owner and uses the frozen plan options/limits.
  Each phase has an independent budget. WP15.2 extends that plan with preflighted
  heading edits. No public mutable tree or source-splice API is added.
- Transform reports are independent of conversion losses. Extensible actions
  distinguish `normalized`, `changed`, `retained` and `refused`; WP15.1 copy has
  no intentional semantic change. Codes, truncation and ownership are documented
  in the [foundation contract](../DocumentTransformations.md).
- WP15.4 collision naming uses fresh ASCII `gms-<input>-<attempt>` labels,
  with one-based input ordinals and monotonically increasing positive attempts.
  Reserve existing normalized labels first, using the parser's label equivalence;
  skip occupied generated candidates. Short ASCII names require no escaping and
  fit the existing label cap. Repeated/shared/cyclic references bind to their
  originating definitions; ambiguous duplicate definitions within one input
  refuse. This contract merged into `main` through PR #106 (`24cd13c`).
- Metadata selection on combination: refuse multiple document-level front-matter
  inputs by default; an explicit caller choice may select one. No YAML/TOML
  decoder or silent object merge follows from serialization support.
- Internal fragment links and explicit IDs need a declared combination policy.
  Preserve decoded destinations by default; do not silently invent slug rules or
  repair links from inferred headings. Callers may supply an explicit mapping;
  ambiguous identities must be reported or refused under the chosen policy.
- Opaque custom nodes and raw HTML need explicit retain/refuse behavior. Never
  rewrite hidden destinations or heading-like text inside an opaque payload.
- Origin mappings identify old snapshots/nodes, not fabricated Markdown offsets
  in the new output. Imported HTML/page coordinates stay adapter metadata.

## Independent acceptance cases

Cover foreign/stale selections, empty scopes, container boundaries, invalid level
changes, nested lists/callouts/tables, missing or colliding footnote labels,
case-folding/escaping, cyclic dependencies, unknown custom payloads, conflicting
metadata and malicious destinations. Exercise cancellation and every size/work
bound during planning, traversal, mapping, copying and verification. A callback
is trusted synchronous caller code; it cannot bypass structure/URI validation.

Retain source-free metadata, opaque TeX and raw-HTML trust contracts. Do not claim
that unchanged HTML alone proves transformed Markdown equivalence. Verify the
requested semantic change and unchanged content independently before checking
writer normalization stability.

## Import direction

These helpers prepare the cleanup stage for HTML and later PDF/scan adapters.
PDF/image decoding, OCR engines, layout recognition, provider/model integration,
asset acquisition and file transactions stay in separate adapters/consumers.
A later scan plan must cover page/region provenance, uncertainty, reading order
and unsupported layouts. No OCR feature is part of 1.5 merely because generated
trees can be transformed.

Attributed containers, block directives and additional authoring syntax remain
later candidates selected by demonstrated use cases and separate acceptance.

## WP15.1 implementation — 24 December 2026

The merged WP15.1 implementation supplies `DocumentTransformer`, immutable `DocumentTransformPlan`,
complete-only generic results, independent reports/limits, source-free output and
one old/new handle pair per node. Native extension payloads and rendering policy
are retained; original-byte metadata is materialized without inventing ranges.
Raw HTML and unknown custom nodes default to refusal, with explicit per-category
retention. No hidden destination or heading text is interpreted. Invalid limits,
foreign execution views, incomplete parses, limits and cancellation expose no
partial plan or generated tree. See the [usage contract](../DocumentTransformations.md)
and [development evidence](../Development.md#15--document-transformation-foundation-feature-branch).

This WP15.1 record covers the foundation at `1bb3295`; heading work follows below.
Destination changes, dependency reconciliation and combined metadata selection
remain future packages with independent acceptance before 1.5 qualification.

## WP15.2 implementation — 24 December 2026

The merged WP15.2 implementation adds explicit shifts (-5...5) and simultaneous level
mappings (keys/targets 1...6), with no clamping. Scopes cover the whole document,
an owned subtree or a section resolved from original sibling/container boundaries.
Plans expose complete `headingEdits` with old handles and old/new levels;
diagnostics remain bounded independently. Execution changes only requested
heading payloads while retaining the whole source-free snapshot and provenance.
Raw HTML/code/math and opaque custom subtrees are not interpreted; selecting
inside an opaque barrier refuses. Native callout/alert/footnote bodies remain
eligible. Levels never depend on flat storage order, Markdown byte positions or
previously applied mappings. No slug/link rewriting or synthetic parent occurs.

Local macOS arm64 / Swift 6.4.2 validation passes 750 library/spec tests per
Debug/Release configuration, all 652 CommonMark / 672 GFM IDs, seven DocC
catalogs and the frozen API guard at 1,913 declarations. The 13 new heading tests
independently check requested levels, unchanged content, scope/owner boundaries,
opaque handling, source-free/native payloads, deterministic edit inspection,
provenance, cancellation and work bounds. No new Linux/minimum-Swift, Apple SDK
matrix or consumer qualification is claimed. See the
[usage contract](../DocumentTransformations.md#adjust-heading-levels--wp152) and
[development record](../Development.md#15--document-transformation-foundation-feature-branch).
At this WP15.2 checkpoint, destination mapping (WP15.3), combination (WP15.4)
and integrated acceptance (WP15.R) remained open; the completion record follows.

## WP15.3–4 and WP15.R implementation — 24 December 2026

PR #106, merged as `24cd13c`, implements `DocumentTransformScope`, typed destination
contexts/keep/replace/refuse decisions, caller-selected bounded URI scheme policy
and complete destination edit inspection. Full semantic/retention admission
precedes callbacks; each eligible original and every replacement passes URI
admission. Frozen plans never invoke caller code during execution. Headings,
children, titles, opaque payloads and unselected nodes retain their semantics.

Ordered combination admits aggregate original input sizes and separately caps
the generated tree. Selected sections/blocks close transitive cyclic/shared typed
footnote dependencies. Collision renames reserve all original parser-equivalent
labels, rewrite definitions/calls together, remove old derived numbering and
verify resulting bindings against source-slot origins. Ambiguous/missing/opaque
bindings and scope-widening dependencies refuse. Default metadata handling refuses
multiple selected blocks; explicit omission/selection hoists one verbatim root
block without object decoding/merge. Fragment-only destinations are reported and
preserved or explicitly refused. Differing render policies require a caller choice.
Generated non-root provenance includes input slots; synthesized-root provenance
lists all original roots without inventing one origin. See the
[full contracts](../DocumentTransformations.md).

The public-API consumer now demonstrates import cleanup and combination, cyclic
footnote closure, collision/metadata policy and standalone extension rendering
in fifteen groups. Deliberate tests independently check requested semantic
changes, unchanged payloads, ownership, Unicode/opaque-label equivalence,
source-free metadata, fragments, every cancellation checkpoint, aggregate limits
and writer/reparse stability. Platform/API/DocC evidence is kept compact in the
[development record](../Development.md#wp1534-and-integrated-branch-acceptance--24-december-2026).
This completes implementation and branch acceptance only. Final-main release
qualification, 1.5 identity/release-source preparation, tagging and publication
remain owner-controlled gates; no new benchmark or device-runtime claim follows.
