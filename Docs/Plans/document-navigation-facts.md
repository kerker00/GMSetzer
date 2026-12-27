# Native document reference and anchor facts

Dependent on the checked-selected-fix branch; these APIs fill separately
demonstrated public gaps without adding application/protocol types or effects.

`DocumentServices.references` requires `collectSyntaxDetails: true` and returns
native reference definitions plus resolved full/collapsed/shortcut/image uses.
Inline destinations, autolinks, code and unresolved literal syntax are excluded.
The parser's own Unicode/whitespace label normalization produces byte-exact keys;
no alternate reference grammar is introduced. Label ranges retain their original
segments, including container/line discontinuities. Consumers must not replace a
discontinuous selection's hull or infer cross-edit identity from a node handle.
Missing syntax details, incomplete parses, cancellation and service budgets do
not become a successful empty result.

`LintDocumentAnchors.collect` reuses native heading slug/deduplication, explicit
heading IDs and HTML ID/name rules. It attaches native source ranges for navigation
without changing the original anchor entry order or semantics. Location retention
is opt-in internally; ordinary workspace/lint callers retain no extra location
array. Source/node/work/entry/output admission uses DocumentServiceControl and
the existing native anchor limits; incomplete or limited work returns no prefix.
Custom slug callbacks remain trusted synchronous caller code.

Six focused tests pass on Apple Swift 6.4.2 / macOS arm64: reference forms and
identity, non-reference exclusions, missing details/budgets/cancellation, Unicode
source spelling, duplicate/explicit/HTML anchors and anchor refusal. Full normal
build and all 789 library/spec tests pass locally (773 library/parser, 15 spec
tests protecting 652 CommonMark and 672 GFM IDs, one extension-HTML test).
Linux/Release/minimum Swift,
DocC/API and independent-consumer gates remain open; PowerG5 is unavailable.
No benchmarks, hosted dispatch, tags, releases or runtime dependencies are added.
Both APIs require a future separately qualified published tag for consumer use.
