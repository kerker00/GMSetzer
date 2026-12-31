# Proposed 1.7: source-preserving command edits

Status: **proposal, 31 December 2026**. GMSetzer 1.6.0 is published. This document
selects a possible next direction; it does not add APIs, start implementation,
change grammar defaults or commit to a release date. Public names remain subject
to the first package's API review.

## Goal and first useful delivery

Prepare explicit, bounded Markdown edits that change a requested construct while
preserving unrelated source spelling. An application should be able to request
formatting or a structural edit without reconstructing Markdown semantics or
serializing the whole document. Native commands own grammar and exact edits;
consumers own scheduling, version stamps, files, presentation and undo.

The proposed 1.7 scope is one source-edit contract, ATX heading-level and existing
GFM task-marker actions, plus a qualified subset of emphasis, strong,
strikethrough and code-span wrapping/unwrapping. Unsupported contexts refuse
explicitly. Complete list editing, table actions, fenced/math wrapping, generated
content and more syntax are separate packages.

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

## Ordered work packages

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

## Follow-on candidates

| Candidate | User-visible value | Native scope and prerequisite |
| --- | --- | --- |
| List editing, possible 1.8 | Continue lists/quotes, leave an empty item, indent/outdent and renumber | CommonMark container facts, tabs/lazy continuation/loose lists, pure edit plus resulting caret; keystroke timing belongs to hosts |
| Table editing, possible 1.9 | Cell navigation and row/column insert/delete/move/alignment | Source-mapped GFM grid, escaped pipes/code spans, overflow/hidden cells, preserved source outside the table and existing native display-width policy |
| Generated TOC and section numbering | Update a document's outline region and numbering without rewriting the document | Reuse actual heading/anchor/generated-region semantics; define managed region, dialect, exclusions and impact on anchors first |
| Source-preserving link refactors | Inline/reference conversion and definition organization | Existing native identities, ambiguity handling and requested semantic delta; do not broaden 1.6 rename silently |
| Renderer/clipboard qualification | Reliable source mapping and supported clipboard HTML | Verify existing hooks/maps/conversion first, add APIs only for reproduced gaps |
| Wiki links and embeds | Note/project navigation | Separate opt-in syntax and resolution/content policy; no native filesystem crawl or implicit resource fetch |

The versions above express a possible sequence, not approved feature scope or
dates. CSV/TSV construction, table sorting and generated-region updates can be
split further. Public TOC helpers may precede a larger table package if their
contract is sufficiently small. A full P2 editing catalogue is not claimed by 1.7.

## Delivery rule

Consumers can adopt published 1.6 now; this proposal is not another prerequisite
for their first delivery. Select the initial 1.7 scope before implementation,
then complete one concrete package with its acceptance before expanding the
catalogue. Native facts and edit planning belong here; session authority,
transport, UI, file writes/moves and application undo remain outside.
