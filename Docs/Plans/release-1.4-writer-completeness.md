# GMSetzer 1.4 — self-contained Markdown output

**Status: implemented on `feature/1.4-self-contained-markdown`; integrated
qualification and PR pending. Owner agreed sequence on 23 December 2026.** The prerequisite
release-qualification reuse package merged through
[PR #100](https://github.com/kerker00/GMSetzer/pull/100) as `3767540`. The implementation is isolated on the feature branch above.
Runtime identity is prepared as the
unpublished 1.4.0 candidate; the latest published version remains 1.3.0.

## Scope

The core milestone is the deferred WP13.4 subtree output plus Markdown writing
for existing opt-in syntax: front matter, footnotes, math, alerts and callouts.
No new authoring syntax is needed to make those existing constructs writable.
Keep CommonMark/GFM defaults, source provenance and 1.x API compatibility.

| Package | Deliverable | Acceptance |
| --- | --- | --- |
| WP14.1 | Define section/subtree selection and dependency rules | Validated node ownership and block/inline context; deterministic reference/footnote closure; explicit policy for dependencies outside the selection and document-only metadata |
| WP14.2 | Self-contained selected Markdown output | Additive public writer API for selected content; retain ordering/list/table semantics; reject selections that cannot form a valid standalone document; no invented source coordinates |
| WP14.3 | Writer coverage for existing extensions | Explicit matching output/parser configuration; front matter, footnote definitions/references, math delimiters and alert/callout nesting; unsupported forms retain typed refusal/loss reports |
| WP14.4 | Integration and acceptance | Reparse output with the matching grammar and compare selected semantics plus dependencies; stable repeated normalization; strict/best-effort behavior, bounded work and cancellation; API/docs and consumer checks |

Each package must include independently authored positive and refusal fixtures.
Cover empty/stale/foreign selections, inline/block boundaries, nested lists,
tables, reference collisions, shared/missing/cyclic footnote dependencies,
delimiter collisions and extension combinations. Source-backed documents and
validated generated trees both need coverage. Semantic reparse checks must
include extension payloads and references; successful HTML rendering alone
does not establish Markdown equivalence. Bounds apply to dependency traversal
as well as emitted text.

## Boundaries

This is serialization of existing content. General tree mutation, source-splice
editing, new wikilink/attribute/definition-list grammar and typography are later
candidates requiring their own bounded proposal. CLI files, stdin/stdout,
`--check`, preview and controlled overwrite stay in GMSetzerCLI. Its 0.13
adoption of GMSetzer 1.3 is already delivered; it is not a new library prerequisite.

HTML import keeps the 1.3 subset/trust/resource contracts. OCR and scan/PDF
recognition are later adapters that produce generated trees and retain page/
region provenance, uncertainty and reading order. They do not add Foundation,
recognition engines or I/O to GMSetzer's core.

## Release gates

Preserve all 652 CommonMark and 672 GFM protected example IDs and existing public
APIs/default behavior. Execute library/spec tests in Debug/Release on macOS and
Linux Swift 6.2, seven DocC catalogs, the frozen API guard, all seven declared
Apple build variants and independent public consumers for the exact release
commit. Extend the consumer fixture with subtree and extension-writing groups.
The implemented source includes `MarkdownWriterExtensions`, owned subtree,
section and heading-handle overloads, bounded footnote closure, source-free front
matter and extension-aware semantic verification. The old writer initializer and
default empty extension selection remain available. No existing public enum cases
or protected IDs change. See [contracts](../MarkdownConversion.md) for precise
selection, refusal and generated-payload rules.

## Qualification

Initial macOS arm64 / Swift 6.4.2 Debug and Release runs pass 709 library tests
plus 14 specification/corpus tests (723 total). Final focused tests additionally
cover callout/dollar-boundary refinements and aggregate parsed-front-matter
payload accounting, grammar-boundary combinations and the optional-extension
profile against all 1,324 specification inputs, with no writer refusals and stable
normalization. Seven DocC catalogs pass with warnings as errors; the frozen 1.0
and archived 1.3 API comparisons pass at 1,841 source declarations (15 additive).
All 130 SetzerMarkdown declarations have source comments. Runtime identity/final
notes validate for v1.4.0. Swift 6.2 macOS/Linux public-consumer/Apple checks are
pending. Preliminary runs 51418757364, 51419108423 and 51419744529 were deliberately
cancelled while correcting the consumer fixture, payload accounting and
combined-grammar escaping. They are not qualification evidence. Exact final source, outcomes and
remaining release gates will be recorded here before PR.
Run 51424118667 at `67d75e0` passes all 725 library/spec tests per OS/mode,
repository tools, seven DocC/API catalogs and seven Apple variants. Its overall
result is failure solely because the macOS revision client hits the preexisting
Bash 3.2 empty-array launch bug; Linux clients pass eleven groups in both modes.
The workflow-only correction and fresh revision-client recheck are pending.
Library, test and client-source bytes remain identical to `67d75e0`.
Raw logs stay in ignored `.artifacts/1.4/`; no benchmarks or publication are part
of this implementation task.
