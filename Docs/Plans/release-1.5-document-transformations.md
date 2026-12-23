# GMSetzer 1.5 — validated document transformations

**Status: planned following the owner's agreed sequence on 23 December 2026.**
The prerequisites are complete: 1.4.0 is published and bounded WP-R2 merged
through [PR #102](https://github.com/kerker00/GMSetzer/pull/102) as `60e9599`.
WP15.1 is the next implementation package. This plan defines scope and
acceptance; it does not claim an implemented or published 1.5 API.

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

## Decisions to freeze in WP15.1

- Whether a caller first builds a read-only plan or invokes a single synchronous
  convenience operation; both must obey the same preflight/validation contract.
- Stable report codes and whether each transform reports spelling normalization,
  intentional semantic changes and refusal separately from conversion loss.
- Deterministic collision naming and its length/escaping rules. Use the same
  normalized label equivalence as the existing parser. Repeated/shared/cyclic
  references must still bind to their originating definitions.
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
