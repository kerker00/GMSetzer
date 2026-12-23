# GMSetzer 1.4 — self-contained Markdown output

**Status: implemented and qualified; merged through
[PR #101](https://github.com/kerker00/GMSetzer/pull/101) as `8d66c13`. Published as 1.4.0. Owner agreed sequence on 23 December 2026.** The prerequisite
release-qualification reuse package merged through
[PR #100](https://github.com/kerker00/GMSetzer/pull/100) as `3767540`. The implementation is on main; the contained feature branch is retired.
Runtime identity and the latest stable source-only release are 1.4.0.
See the [release record](../Validation/Release/1.4.0.md) for exact-main qualification,
immutable tag, failed automatic tag run and successful targeted recovery.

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

## Qualification — 23 December 2026

| Source / host | Executed scope | Outcome |
| --- | --- | --- |
| `67d75e050eaa50df0629b2312af5ab981054d399`; macOS Intel / Swift 6.2.3 and Linux x86_64 / Swift 6.2.0 | Debug/Release library/spec tests; protected 652 CommonMark and 672 GFM IDs; repository tools | 725 tests in 87 suites per OS/mode; 131 tool tests per host; all pass |
| Same library source; Xcode 26.2 | All seven macOS/iOS/visionOS architecture/device/simulator build variants | All library modules build successfully |
| Same source; Swift 6.2.3 | Seven DocC catalogs with warnings as errors; frozen API | Pass; 1,841 public source declarations; all 130 SetzerMarkdown declarations have comments |
| Local macOS arm64 / Swift 6.4.2 | Initial full Debug/Release plus final focused Release; archived 1.3 API comparison; linked public clients | Initial 723 tests per mode; final 27 focused tests across both products; 216 generated boundary combinations; all 1,324 examples stable under strict and optional grammars; 15 additive declarations; eleven client groups per mode pass |
| `14fdce3454e698b127cbf76c1cecda28c9563316`; Swift 6.2 macOS/Linux | Fresh anonymous-HTTPS revision clients in Debug/Release | Four clients pass eleven public API groups each; single canonical pin, clean checkout and exact revision verified |

[Library/SDK CI51424118667](https://github.com/kerker00/GMSetzer/actions/runs/51424118667)
contains all passing library/spec, tool, DocC/API and Apple checks at `67d75e0`.
Its **overall conclusion is failure** because the macOS revision client stopped
before launch on the Bash 3.2 empty-array/nounset case introduced by WP-R1. Linux
clients already pass. The workflow-only fix keeps the argument vector nonempty
and adds manual branch-revision consumer checks. Six local Bash 3.2 argument/
guard fixtures and the full/tag-rehearsal/branch-revision/tag-release condition
matrix pass; tag/main qualification remains mandatory and fail-closed.

[Consumer CI51429644582](https://github.com/kerker00/GMSetzer/actions/runs/51429644582)
is fully successful at `14fdce3`. Library, test, root-manifest and public-client
source bytes are identical to `67d75e0`; only workflow/docs changed. This targeted
run deliberately repeats only the fresh consumers. Tag refs/non-manual events
cannot use untagged mode, and a partial consumer run cannot satisfy the complete
six-job main gate. No full-suite or SDK repetition is claimed at the workflow-
only head. Final descriptive documentation does not alter these qualified inputs.

Preliminary runs 51418757364, 51419108423 and 51419744529 were deliberately
cancelled during fixture/payload/escaping refinement and do not qualify anything.
Full raw logs, API snapshot, shell fixtures, run metadata and a SHA-256 manifest
stay in ignored `.artifacts/1.4/`.

## Publication qualification

Published as [1.4.0](https://github.com/kerker00/GMSetzer/releases/tag/v1.4.0).
Complete main CI51435959080 qualifies exact `f495f51`; targeted tagged recovery
CI51442338527 verifies all four eleven-group version clients after the original
tag-fetch collision. The [release record](../Validation/Release/1.4.0.md) retains
both successful and failed scopes plus byte-verified source archives and public
metadata. Existing tag/workflow evidence is unchanged.

No benchmark sampling, new Linux aarch64 run, minimum-OS/device runtime or OCR/
consumer UI acceptance is claimed. SDK builds do not establish device runtime
behavior. The separate parser-throughput branch is outside this scope.
