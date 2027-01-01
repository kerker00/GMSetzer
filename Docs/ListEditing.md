# List source commands (1.7 R3)

These development APIs extend the [snapshot-bound plan](SourceEditing.md).
They are not part of published 1.6.0. All positions are original UTF-8 carets;
the result's selection is a collapsed caret in the candidate source.

```swift
let original = Array("9. first".utf8)
let plan = try MarkdownSourceEdit.continueListOrQuote(
    bytes: original, atUTF8Offset: original.count)
let candidate = try plan.applying(to: original) // "9. first\n10. "
```

| API | Declared structural effect |
| --- | --- |
| `continueListOrQuote(bytes:atUTF8Offset:parser:control:)` | Continue the nearest parsed item/quote, or remove one explicitly owned empty prefix |
| `changeListIndentation(bytes:atUTF8Offset:action:parser:control:)` | Move the complete selected item subtree beneath its previous sibling, or after its parent item |
| `renumberList(bytes:atUTF8Offset:startingAt:parser:control:)` | Renumber the immediate items of the caret's ordered list, default start 1 |

`MarkdownListIndentAction` supplies `.indent` and `.outdent`. Unknown raw actions
refuse. All commands default to GFM with syntax details; callers can supply a
validated explicit parser. Commands never enable an absent extension. A
number-looking paragraph continuation is text unless the native grammar admits
a list at that location. Code, HTML, front matter and opaque extension blocks
are not found by scanning for apparent source markers.

## Continuation and empty-prefix exit

Continuation splits one parsed item paragraph at complete inline children or
an independently decodable text boundary. The prefix uses the current bullet
or ordered delimiter; ordered numbers advance by one and retain existing leading
zero width. Later siblings are not automatically renumbered. A continued task
starts unchecked, retaining the existing task's state. The original source
boundary remains exact; paragraph-edge ASCII spaces/tabs are excluded from the
expected split prose. Blocks following that paragraph become the new item's
children. Marker-width growth adjusts their continuation indentation.

Quotes continue with `> ` at every enclosing quote level and ancestor-item
padding as spaces. A quote paragraph split adds one soft break; an empty trailing
quote line adds no semantic break. A caret inside a link, image, code span,
emphasis, escape/entity or break token refuses. Newly activated quote hard-break
spelling from an odd backslash run or two preceding spaces also refuses.

An empty item, empty task or explicit empty quote line removes the innermost
owned prefix instead of inserting another line. The caret must be after the
marker/checkbox; a lazy line cannot claim an absent prefix. This leaves outer
prefixes in place. Nonempty item children are never discarded to implement exit.
Deleting the last prefix can leave a blank line and change surrounding list
tightness; that is an explicit consequence of leaving the container.

Inserted line endings use the current physical line's spelling, then the prior
line's spelling, then LF. Existing BOM, Unicode spelling and unrelated line
endings stay exact. An EOF caret is admitted on an unterminated construct; the
empty line after a trailing line ending does not select the previous item.

## Indentation, outdentation and numbering

Indent requires a previous sibling in the same parsed list and moves the whole
item/subtree beneath it. The shift follows the previous item's actual native
content padding. Outdent moves the item immediately after its parent item;
following nested siblings and following parent block children become children
of the moved item. Their indentation follows the moved marker's width. Earlier
siblings remain under the parent. This policy preserves physical source order
without losing or reordering content. An outermost outdent is a snapshot-bound
no-op; it never implicitly removes a surrounding quote. A parent and child that
share one physical marker line cannot be outdented by this command.

Renumber changes immediate items only, retains `.` versus `)` and each marker's
minimum digit width, and adjusts continuation indentation when a marker grows.
Values are 0...999999999; an overflowing complete sequence or next number
refuses atomically. An already sequential list is a snapshot-bound no-op.
Renumbering a bullet list refuses. Where CommonMark's paragraph interruption
rule requires it, moving or renumbering an ordered start other than 1 inserts a
blank separator, retaining quote prefixes, so the intended item remains a list.
Renumbering maps carets within the changed marker before folding in that
separator; the caret remains with its marker rather than on the inserted line.

Touched indentation tabs and tabbed marker gaps can expand to equivalent ASCII
spaces. Untouched text, marker spelling, blank-line whitespace and code payloads
remain exact. Ambiguous partial-tab boundaries or shifts that alter a protected
payload refuse after native projection or candidate comparison.

## Validation and bounds

The commands use package-only facts from the native parser's own quote, item,
marker and indentation routines. They do not expose mutable parser storage or
a public unchecked splice/plan constructor. Missing marker/checkbox/reference
facts, disagreement between a list's first marker and its semantic style,
incomplete parsing, unknown custom ancestor prefixes and invalid UTF-8/CRLF
positions refuse without an applicable partial plan.

Each operation constructs an expected item hierarchy and reparses the entire
candidate with the same parser. The declared scope is the outermost list (or
quote when no list exists), including its first physical line. Within that
scope, list wrappers, grouping and tightness derive from the retained marker
bytes and resulting blank lines; they can intentionally change. Item/task
hierarchy, block and inline payloads, coalesced prose, custom fallbacks and native
reference keys/forms must otherwise match the declared operation. Outside-scope
list wrapper payloads remain exact. Reference destinations alone cannot prove
unchanged binding identity. A native reparse that activates unrelated syntax
or changes content refuses rather than returning a best-effort plan.

All three commands have a hard 8 MiB source/candidate ceiling. Default
`DocumentServiceControl` allows 200,000 aggregate visits, 200,000 intermediate/
result records, 64 MiB cumulative text/output and 128 Mi logical work units.
Semantic attributes have a depth ceiling of 64. Source admission, projections,
text decoding, expected/candidate comparison and construction charge finite
budgets with cancellation checkpoints. Parsing is synchronous; these are size/
work bounds, not CPU/RSS/deadline guarantees or limits on trusted callbacks.

The host validates its document/configuration revision before applying the
plan, owns UTF-16 conversion, permissions, scheduling, IME handling and undo,
and applies one accepted plan atomically. Even no-op plans check the entire
original source snapshot. The library performs no filesystem/network/UI work.

## Qualification — 1 January 2027

Runtime/test commit `a8987c80cf6d148ea63c2f02a1d5c3fd9cd3131d` in
[PR #125](https://github.com/kerker00/GMSetzer/pull/125) has the evidence below.
Later documentation does not change the tested source or fixtures.

| Platform / toolchain | Verified complete suite result |
| --- | --- |
| macOS arm64 / Apple Swift 6.4.2 | `swift test` and `swift test -c release`: 882 tests per configuration |
| PowerG5 / Linux x86_64 / Swift 6.4.4 | `swift test -j 1` and `swift test -j 1 -c release`: 882 tests per configuration |
| PiPi / Linux aarch64 / Debian 13.7 / Swift 6.4.2 / 16 KiB pages | Debug: 882 tests. Release started; final status/log unavailable after laboratory connection loss |

Each verified configuration passes 15 spec-harness tests, 866 parser/library
tests and one independent extension-HTML test, retaining every protected
652 CommonMark and 672 GFM ID. The 24 focused public-API tests cover
continuation/exit, tasks/quotes, nested/lazy/loose items, ordered interruption,
subtree ownership, tabs/code payloads, leading zeros, marker growth, references,
parser profiles, missing/inconsistent native facts, reordered node storage,
BOM/Unicode/CRLF, stale snapshots, cancellation and resource limits. Exact-caret
regressions ensure a renumbered marker's caret does not move onto its inserted
separator. Earlier checkpoints are retained as superseded records.

All eight DocC archives build with warnings treated as errors, and the unchanged
frozen API guard passes at 2,103 declarations. The
[minimum Swift 6.2 Linux PR build](https://github.com/kerker00/GMSetzer/actions/runs/53170025280)
passes ordinary and instrumented modules for this runtime commit; it runs no tests.
Source archive SHA-256
`ae41300f26da7f1d3e1cd21d25dcd72c5f426298bb9a8fb15240f23ec05d8fc7`
was checked before applying the archive on both existing Linux hosts. Only changed
files were written in the isolated task directories; full tests still execute.
PiPi's sources come from the Mac, preserving its intentional Internet isolation.
Existing Swift backtrace-protection warnings are retained in its raw logs. No
host/network configuration, installs, GUI tests or new environments were involved.

**ARM64 Release remains unconfirmed.** The detached task may have completed,
but loss of the physical laboratory connection prevents collecting its final
status and log. After restoring that connection, collect the existing task's
result and rerun only if needed. No passing result is inferred from launch,
Debug success or another architecture's Release success.

Raw logs, source/evidence archive and a verified hash manifest remain in ignored
`.artifacts/source-edit-1.7-R3/`. No spec/API baseline, parser default, runtime
dependency, version identity or release tag changed. ARM64 Release,
minimum-toolchain full tests, fresh release clients, tables, TOC and integrated
1.7 acceptance remain open. No performance, consumer UI or complete release
acceptance is claimed. The PR is ready for code review; owner review/merge is
pending.
