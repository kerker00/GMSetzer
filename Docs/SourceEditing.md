# Snapshot-bound source commands (1.7 development)

The first 1.7 package implements `MarkdownSourceEdit.headingLevel` and
`MarkdownSourceEdit.toggleTask`. This is development code, not published 1.6.
The remaining required inline/list/table/TOC packages are tracked in the
[1.7 plan](Plans/release-1.7-source-editing.md).

```swift
let original = Array("## Title\n".utf8)
let plan = try MarkdownSourceEdit.headingLevel(bytes: original, atUTF8Offset: 4, level: 3)
let candidate = try plan.applying(to: original)
```

Offsets are original UTF-8 boundaries, not UTF-16 columns. A terminal caret
on an unterminated construct is admitted; an empty line after a trailing
LF/CRLF does not select the previous construct. Non-BMP scalar and
CRLF interiors refuse. Only parsed ATX headings and existing GFM task items are
admitted; task commands require collected syntax details. A commonMark parser
without task syntax does not gain it through the command. The default profile
is GFM with syntax details. Nested construct lookup selects the smallest matching
node at the caret; unrelated prose/code and unsupported Setext conversion refuse.

Plans expose original-byte edits, original affected construct and resulting
collapsed caret selection. Applying checks the entire source, not merely edited
bytes. A same-level heading is a valid no-op but remains snapshot-bound. Only
the namespace's validated commands can create a plan; there is no unchecked
public plan constructor. A later host configuration or revision change must also
invalidate pending application. The library never performs a write or owns undo.

Candidate reparse requires identical node payloads and child/sibling topology
except the one declared heading-level/task-state delta. This preserves textual
content and parsed bindings instead of incorrectly requiring that an intentional
semantic edit leave the whole meaning unchanged. Original bytes outside the
edits remain exact, including BOM, line endings and closing heading markers.

Controls bound input, output, aggregate visits, entries and logical work. The hard
input/output ceiling is 8 MiB; defaults are 200,000 visits, 4,096 entries, 8 MiB
output and 32 Mi work units. Source validation, token visits and candidate checks
charge work; synchronous parser work is admitted by input size, not preempted by
a wall-clock timer. Limits/cancellation throw before an applicable plan escapes.
No host timing, minimum-runtime or product UI acceptance follows from this API.

## R1 validation checkpoint

On 31 December 2026, macOS arm64 / Apple Swift 6.4.2 passes ten focused
`SourceEditingTests`, including the 36 old/new heading-level combinations,
full-snapshot stale rejection, no-op, task/grammar protection, Unicode/CRLF and
exact source/output/node-visit bounds. Eight DocC catalogs build and the frozen
source API guard passes at 2,081 declarations. The final body-only optional
lookup cleanup does not change the checked public declarations.

PowerG5 / Linux x86_64 / Swift 6.4.4 builds the same source with `swift build -j 1`.
No Linux runtime tests or complete Debug/Release suites are claimed by this
checkpoint; those longer runs are now owner-authorized and being completed. Minimum-Swift
PR checks, final release clients and integrated 1.7 acceptance remain open.
Logs remain outside Git. No baseline, existing parser behavior, version identity
or release tag was changed. This checkpoint is suitable for a draft PR only.
