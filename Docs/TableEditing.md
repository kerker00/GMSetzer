# Native table source commands (1.7 R4)

These development APIs extend the [snapshot-bound plan](SourceEditing.md).
Published 1.6.0 does not contain them. The package owns parsing, source facts,
checked edits and UTF-8 selections; hosts own revisions, permissions, UTF-16
conversion, keystrokes, IME handling, file writes and atomic undo transactions.

```swift
let original = Array("| a | b |\n| --- | --- |\n| c | d |\n".utf8)
let grid = try MarkdownSourceEdit.tableGrid(bytes: original, atUTF8Offset: 3)
let plan = try MarkdownSourceEdit.editTable(
    bytes: original, atUTF8Offset: 3, action: .insertColumnAfter)
let candidate = try plan.applying(to: original)
```

## Native grid and coordinates

`MarkdownTableGrid` contains the admitted original range, delimiter range,
schema alignments and semantic rows. Row zero is the header; the delimiter has
no semantic row. `MarkdownTablePosition` uses zero-based row/column coordinates.
Each `MarkdownTableCell` has its original native range, native content pieces,
a source-spelled selection including escapes, native alignment and explicit
`isImplicit`/`isOverflow` flags. A row's `sourceCellCount` counts actual cells;
its `cells` also includes missing visible cells and all hidden source cells.
Implicit and overflow cells have no native alignment. Materializing a missing
cell gives it the selected schema alignment; its empty payload is unchanged.

`position(atUTF8Offset:)` validates scalar/CRLF boundaries. A separator normally
belongs to the cell on its right; an empty cell's insertion anchor belongs to
that empty cell, so repeated Tab does not skip it. Trailing edges belong to the
last physical cell and container prefixes map to column zero. Delimiter
positions map to the corresponding header column. Invalid positions return nil.
Grid facts do not authorize a later write or replace the host's revision check.

The native parser records the additive `gfm.table.row` syntax role when details
are collected. It covers the actual complete projected row, including overflow
source. Commands reuse that fact, `gfm.table.delimiterRow` and the parser's own
scanner, cell unescaping and delimiter grammar. Escaped pipes and even bare
pipes in backticks follow the selected parser's actual grammar. A separate
regular-expression or Markdown implementation is not used. Missing or
inconsistent facts, incomplete parsing and disabled table grammar refuse.

## Editing and navigation

| API / action | Behavior |
| --- | --- |
| `editTable` / `.insertRowBefore`, `.insertRowAfter` | Insert an empty schema-width row; inserting before the header makes a new header and moves the previous header to the body |
| `.deleteRow` | Delete the selected row; deleting the header promotes the first body row |
| `.moveRowUp`, `.moveRowDown` | Swap neighboring rows, including header/body; an outside boundary is a snapshot-bound no-op |
| `.insertColumnBefore`, `.insertColumnAfter` | Insert an empty column in the header and every body row |
| `.deleteColumn` | Remove that visible schema column in every row |
| `.moveColumnLeft`, `.moveColumnRight` | Swap visible columns and their schema alignments; an outside boundary is a bound no-op |
| `alignTableColumn` | Set `.none`, `.left`, `.center` or `.right` for the selected visible column; same alignment is a bound no-op |
| `formatTable` | Reflow the source grid with native display-width padding |
| `navigateTable` | Select `.next`, `.previous`, `.above`, `.below`, `.first` or `.last` visible cell; skip the delimiter |

Deleting the last semantic row or last visible column deletes the table and
retains its first container prefix plus a separating line ending when present.
Candidate comparison still requires the surrounding structure and bindings to
survive; contexts where deletion would merge unrelated blocks refuse.
Promoting a row with overflow cells refuses because a GFM header cannot retain
those cells as hidden data. Column edits/alignment and navigation from a hidden
cell refuse rather than guessing a visible column. Row edits and formatting
can still operate on that row.

`navigateTable` selects existing source without rewriting when possible.
Navigation to an implicit target materializes empty visible cells. At the final
cell, `.next` is a no-op unless `appendRowAtEnd: true` explicitly requests an
empty body row. This supports real repeated Tab sequences without making every
read-only navigation append content. Unknown extensible action/direction values
refuse. Row/column edits and navigation select the resulting cell content;
format/alignment retain a collapsed caret relative to its original cell payload.
All selections address original/result UTF-8 bytes as documented, not UTF-16.

## Source spelling and hidden cells

Changed tables use a canonical leading/trailing pipe style with space padding
and at least three delimiter hyphens. Visible implicit cells are materialized.
Only padding is normalized: cell payload spelling, escaped pipes, backticks,
entities and reference labels remain byte-exact. Hidden cells retain their
payload spelling, order, count and hidden status across schema changes. Inserting
or deleting a visible column does not accidentally expose a hidden cell.
Deleting its complete row/table is an explicit content deletion.

The existing table-lint display-width policy is shared: wide characters and
emoji presentation sequences count two columns, combining/nonspacing marks and
controls/tabs do not add columns. Widths measure Markdown source spelling,
including fences and escapes. Schema alignment determines padding placement.
Original header/delimiter and surviving body container prefixes are retained;
inserted body rows use native ancestor padding plus header-local indentation.
Columns align relative to those content origins. Different original prefix
display widths can therefore leave different physical pipe columns; commands
do not rewrite ancestor list/quote markers solely to align their source glyphs.

BOM, unaffected bytes outside the admitted table and line-ending spelling remain
exact. Existing physical line-ending slots are retained, new interior lines use
an existing ending (LF fallback), and the original final-terminator presence is
preserved. Header/body movement retains semantic payloads while deriving the
new header role. Container/source contexts that cannot meet those invariants
refuse instead of returning an apparently successful partial rewrite.

## Validation and controls

Every changed candidate is parsed once with the same validated profile. Native
row/cell facts must match the new schema, alignments and intended row/column
permutation. Cell comparison preserves coalesced prose, inline structure,
reference keys/forms and custom fallbacks. Equal URLs alone do not prove an
unchanged reference identity. The complete outside tree is compared with only
the edited table replaced by a hole (or removed for a declared deletion).
Source/order-sensitive extension callbacks can cause refusal if their other
payloads change; no unrelated computed metadata is silently exempted.

Plans check the entire original snapshot, including untouched regions. Only
validated commands can construct them. Bound no-ops remain stale-sensitive;
limits, cancellation, invalid coordinates, unknown actions and ambiguous facts
throw before returning any applicable partial plan.

Hard ceilings are 8 MiB original/candidate source and 200,000 grid/materialized
visible cells (counting visible/implicit and hidden cells at admission). The native scanner's own
column ceiling also applies. Default `DocumentServiceControl` allows 1,000,000
aggregate visits and intermediate/result records, 64 MiB cumulative text/output
and 128 Mi logical work units. Semantic attribute depth is at most 64. Source
admission, native row scans, cell/event collection, width measurement and
construction charge finite work/size budgets. Padding is admitted before large
allocations. Explicit controls can narrow admission. These are synchronous size/
logical-work bounds, not CPU/RSS/deadline guarantees or callback instruction caps.

## Qualification checkpoint — 2 January 2027

The implementation is on `feature/1.7-table-source-edits`, following merged
[PR #126](https://github.com/kerker00/GMSetzer/pull/126) at
`a2fcefba69d03b3da63a5e0dbc6dcbb6eb382268`. Initial focused fixtures cover every
row/column action, alignments, repeated empty-cell navigation, missing/overflow
cells, escaped/code pipes, entities, Unicode display width, BOM/container/line
endings, references, reordered node storage, native-fact refusal and controls.
Complete native Debug/Release, eight DocC catalogs, frozen API and minimum-Swift
PR checks are pending. No timing, consumer UI or complete release claim follows.
R5 TOC and R6 integrated acceptance remain required in the same 1.7 release.
