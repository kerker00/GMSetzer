# GMSetzer 1.7: editing, lists, tables and TOC

Status: **owner-selected scope; implementation started, 31 December 2026**.
The owner selected all four feature families for a single 1.7 release. Separate
PRs make the work reviewable; they are not separate feature releases. No 1.7 tag
or publication is implied until every required package and integrated acceptance
is complete. Published 1.6.0 remains immutable and the consumer baseline.

R1 is merged through [PR #123](https://github.com/kerker00/GMSetzer/pull/123)
at `a8f983c831a571b2362a3ea0d12964f22ced31bd`. R2 inline commands are merged
through [PR #124](https://github.com/kerker00/GMSetzer/pull/124) at
`f2483f3a5a4bd27fcc5763b601ee5c5b901c3788`. R3 list commands merged through
[PR #125](https://github.com/kerker00/GMSetzer/pull/125) at
`bf467c21810a1c4bcdd3a4b88c1a86979b8e2936`. Keyboard-review corrections in
[PR #126](https://github.com/kerker00/GMSetzer/pull/126) merged at
`a2fcefba69d03b3da63a5e0dbc6dcbb6eb382268`; see the
[command contract and evidence](../ListEditing.md). R4 table editing is implemented
on `feature/1.7-table-source-edits`, qualified in
[PR #127](https://github.com/kerker00/GMSetzer/pull/127), pending owner review/merge;
see [contract](../TableEditing.md).
R5–R6 remain required for 1.7.

## Required release scope and delivery order

| PR package | Required 1.7 content | Completion condition |
| --- | --- | --- |
| R1 | Snapshot-bound edit foundation, heading/task actions | Native exact-byte plans, stale-source guards, semantic validation and regression tests |
| R2 | Inline editing | Emphasis, strong, strikethrough and code-span actions with precise selection/escaping/protected-context policies |
| R3 | List editing | Continuation, leaving empty list/quote items, indentation/outdentation and ordered renumbering with resulting caret |
| R4 | Table editing | Native cell grid/navigation, row/column insertion/deletion/movement and alignment, preserving escaped/code/overflow cells |
| R5 | TOC generator | Headings and native anchor policy, levels/exclusions, Markdown generation and explicit managed-region update |
| R6 | Integrated 1.7 acceptance | Cross-feature cases, public clients, protected corpora/API/DocC, platform checks and final release gates |

CSV/TSV construction, table sorting, section numbering, wiki syntax and fenced/math
wrapping remain separate candidates; they were not part of the selected three
numbered milestones and TOC generator. Required selected functionality cannot be
silently dropped because it is difficult. Unsupported source contexts require
explicit documented policy and acceptance; narrower context support is not a
claim that an entire required family is implemented.

Each package has code, meaningful tests and documentation on its active normal
checkout branch. The owner is notified when a PR is ready and merges the PRs.
Full 1.7 completion is reported only after R1–R6, not after the first PR.
Server/GUI integration is owned by consumers and does not change library ownership.

## R1 working contract

`MarkdownSourceEdit` prepares heading/task actions from source bytes, a UTF-8
caret and an explicit parser profile. `MarkdownSourceEditPlan` exposes exact
edits, original affected range and a resulting collapsed UTF-8 selection; applying
a plan checks the entire original snapshot, including untouched regions. Only
validated commands can construct plans. Same-level headings return a bound no-op.
ATX headings and existing parsed GFM task items are the first commands; Setext
conversion and arbitrary prose-to-task creation are not implicitly guessed.
The candidate is reparsed and all node payloads and topology compared, allowing
only the requested heading level or task state to differ. Hosts own configuration
revision validation, permission, scheduling, UTF-16 conversion and undo.

The first implementation uses an 8 MiB hard source/output ceiling and configurable
`DocumentServiceControl`: default 200,000 aggregate node visits, 4,096 entries,
8 MiB output and 32 Mi logical work units. Source validation, token traversal,
result construction and reparse comparison have bounded admission/checkpoints;
parsing remains synchronous and these are not CPU/RSS/deadline guarantees.

## Existing foundations and actual gap

| Existing foundation | Reuse | Remaining gap |
| --- | --- | --- |
| Original source, SourceIndex, optional syntax tokens and native node ranges | Coordinates, actual grammar ownership and protected content | A general command-specific selection/admission policy |
| `SuggestedEdit` and `SuggestedFix` | Exact range/expected/replacement bytes, ordering and overlap rejection | Whole-snapshot ownership and intended-edit validation; byte preconditions alone are insufficient |
| 1.6 checked reference/file-link operations | Reviewed native parse, candidate reparse, bounded refusal and pure result | Those operations preserve their own reference/link semantics, not arbitrary intentional formatting changes |
| 1.5 heading/document/destination transforms | Validated semantic intent and source-free snapshot construction | They do not promise minimal original-byte editing or preservation of unaffected source spelling |
| Existing task/inline token roles and heading/list analysis | Native markers and parse facts | Not a public, complete command-edit service |

Keep existing APIs compatible and independent. Do not turn semantic transforms
into a new source-splice promise or expose private parser storage as mutable AST.
Only add missing reusable facts demonstrated by the first commands.

## Proposed command boundary

The request supplies immutable source or an owned parse, a supported explicit
grammar/extension profile, an original UTF-8 selection/caret and the operation's
options. The exact admission shape is designed in WP17.1. Host document IDs,
LSP requests, URI roots, GUI types and filesystem access are not native API inputs.

A complete result supplies non-overlapping original-byte edits with expected
bytes, a declared affected source region, any resulting content-selection mapping
and bounded diagnostic/refusal information. A no-op is distinct from failure.
Limited/cancelled/incomplete/refused results contain no applicable partial plan.

The operation may change its declared construct's semantics. Therefore full
before/after semantic equivalence, appropriate for reference rename, is **not**
its general success condition. Each command must define its intended semantic
delta and prove that unrelated content, bindings and structures are preserved.
Byte preservation outside edits and semantic non-interference are separate checks.

### Required invariants

1. **Snapshot ownership:** a plan belongs to its admitted source and grammar.
   Applying it to a different full snapshot requires refusal or a separately
   designed rebase, never just hopeful matching of a few expected spans.
   The host additionally checks its current revision immediately before applying.
2. **Coordinates:** input and output ranges are validated original/result UTF-8
   coordinates, with complete scalar boundaries. Callers perform UTF-16 mapping
   through existing source services. No view-local handles or guessed offsets.
3. **Spelling:** preserve BOM, LF/CRLF, unaffected whitespace, link destinations,
   reference labels, quote/list prefixes and optional-extension payloads. Any
   selection expansion or normalization must be an explicit command policy.
4. **Protected content:** recognize code, raw HTML, front matter and optional
   syntax through native parsing. A command does not edit hidden text by pattern
   matching or silently enable a syntax extension.
5. **Atomic result:** reject overlap, collisions, unsupported boundaries,
   cancellation, insufficient facts and budget overflow before returning a plan.
6. **Meaning:** candidate reparse verifies the requested effect and command's
   non-interference conditions under the same grammar. A successfully constructed
   string is not sufficient proof.
7. **Bounds:** choose finite source, nodes, work, edits, replacement bytes and
   diagnostics budgets before implementation, reusing current controls where
   adequate. Test exact and plus-one limits; promise no wall-clock deadline or RSS cap.
8. **Portability:** no Foundation/runtime dependency, network or filesystem I/O,
   keyboard event loop, process access or native undo manager. Extensible additive
   types must not require adding cases to existing public 1.x enums.

Undo is a host transaction using the exact accepted edits. Do not introduce a
library history stack. A second formatting command need not reconstruct a prior
marker spelling that is no longer present; exact undo and semantic toggle cycles
are different properties.

## Editing-family subpackages (within R1/R2)

| Package | Deliverable | Required acceptance |
| --- | --- | --- |
| WP17.1 | Selection/admission, snapshot ownership, edit/result contract and shared validation | Reviewed additive API, independent small fixtures, no-op/refusal/limit/cancel semantics, exact byte and source-ownership checks |
| WP17.2 | ATX heading-level change and existing GFM task-marker toggle | Target level/task state changes, other content and source spelling preserved; explicit refusal for unsupported grammar/container/Setext conversion |
| WP17.3 | Supported inline emphasis/strong/strikethrough/code-span edits | Qualified delimiter/escape/whitespace/backtick cases, selected content preserved and no unintended neighboring binding changes |
| WP17.4 | Independent public consumer, integrated qualification and release documentation | Exact final source, complete platform/spec/API/DocC evidence, fresh consumers and normal release gates |

Each package has its own focused branch/PR and relevant implementation/tests/docs.
WP17.1 can use internal command fixtures to prove the contract before exposing a
large command catalogue. Do not publish a general API whose safety relies on
unimplemented later validation. Narrow the supported contexts explicitly rather
than silently dropping required cases.

### WP17.2 scope decisions

- Start from parsed ATX headings, including admitted container prefixes. Levels
  stay in 1...6; outside values refuse. Preserve the heading's content and
  existing closing-marker policy. Setext conversion is a later separately
  specified action, not implicit in a level request.
- Toggle only parsed existing GFM task markers in this first package. Creating
  an entire list/task from arbitrary prose is separate. CommonMark without the
  corresponding syntax does not gain a checkbox by guessing.
- Define single construct versus complete selected-construct behavior before
  coding; partial/mixed structural selections cannot guess the user's intent.

### WP17.3 scope decisions

- Initially admit one well-defined inline container and explicit supported
  selection boundaries. Cross-block wrapping, empty selections and multi-cursor
  composition require decisions; they are not automatically supported.
- Test delimiter runs, intraword underscores, punctuation, backslash escapes,
  entities, leading/trailing whitespace and existing nested formatting.
- Code spans need a native backtick-run/padding policy and reparse verification.
  Unwrapping must not accidentally activate unrelated links/emphasis/reference
  bindings. Refuse ambiguous cases until the intended semantic delta is precise.
- Strikethrough follows the selected optional GFM grammar. Math/fences and new
  dialects remain out of scope; no regular-expression fallback.

## Acceptance matrix

| ID | Scenario | Required outcome |
| --- | --- | --- |
| SE01 | Normal heading/task/inline command | Expected target semantic delta and exact declared edits |
| SE02 | Equivalent spelling variants and container prefixes | Preserve unaffected spelling and native ownership |
| SE03 | Wrong source, wrong owned handle or changed grammar | Refuse stale/mismatched plan |
| SE04 | BMP/non-BMP, combining characters, invalid boundary, BOM and CRLF | Valid original/result coordinates, exact preserved bytes, explicit invalid-input refusal |
| SE05 | Adjacent delimiter runs, escaped markers and entities | No unintended neighboring parse or reference change |
| SE06 | Nested/partial/mixed selection | Explicit supported policy or refusal; no guessed broad rewrite |
| SE07 | Code, HTML, front matter, links/images and optional extensions | Protection and selected-profile semantics retained |
| SE08 | Unsupported level, dialect, Setext conversion or code-span ambiguity | No partial or apparently successful edit |
| SE09 | Limit/cancellation at preflight, fact collection or validation | No applicable partial result, bounded report |
| SE10 | No-op and repeated/toggle/inverse properties | Only the properties explicitly specified by the command; host undo remains exact |
| SE11 | Complete candidate reparse | Declared semantic delta; unaffected content/bindings/structures stable |
| SE12 | Independent consumer and supported toolchains | Uses public symbols only; no sibling consumer checkout or hidden runtime dependency |

Retain every protected CommonMark/GFM ID and the existing 1.x API guard. New
tests are independently authored from contracts/specifications; other editor
implementations are study material, never code to copy or port.

Integrated Debug/Release and normal release qualification follow the existing
checklist. On shared test machines, native builds have isolated directories and
conservative parallelism; interactive GUI acceptance remains a consumer task.
Long tests/benchmarks and new environments retain their normal approval rules.
No new benchmark or throughput claim is authorized by this proposal.

## Remaining 1.7 families and later candidates

| Candidate | User-visible value | Native scope and prerequisite |
| --- | --- | --- |
| List editing, required R3 | Continue lists/quotes, leave an empty item, indent/outdent and renumber | CommonMark container facts, tabs/lazy continuation/loose lists, pure edit plus resulting caret; keystroke timing belongs to hosts |
| Table editing, required R4 | Cell navigation and row/column insert/delete/move/alignment | Source-mapped GFM grid, escaped pipes/code spans, overflow/hidden cells, preserved source outside the table and existing native display-width policy |
| Generated TOC (required R5); numbering later | Update a document's outline region and numbering without rewriting the document | Reuse actual heading/anchor/generated-region semantics; define managed region, dialect, exclusions and impact on anchors first |
| Source-preserving link refactors | Inline/reference conversion and definition organization | Existing native identities, ambiguity handling and requested semantic delta; do not broaden 1.6 rename silently |
| Renderer/clipboard qualification | Reliable source mapping and supported clipboard HTML | Verify existing hooks/maps/conversion first, add APIs only for reproduced gaps |
| Wiki links and embeds | Note/project navigation | Separate opt-in syntax and resolution/content policy; no native filesystem crawl or implicit resource fetch |

All R1–R5 families above are required in 1.7. Their PR order may change with
prerequisites, not their release assignment. CSV/TSV, sorting and numbering remain
additional candidates. A full downstream P2 catalogue is not claimed by 1.7.

## Delivery rule

Consumers can adopt published 1.6 now; the selected 1.7 work is not another
prerequisite for their first delivery. Complete every selected family with its
acceptance before declaring 1.7 ready. Native facts and edit planning belong here; session authority,
transport, UI, file writes/moves and application undo remain outside.
