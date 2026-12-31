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

Qualification on 31 December 2026 uses runtime/test commit
`d8e5e065b15a182399f1dcc8274351d4c2f7cb1e`, including the unterminated-EOF
caret correction. Later qualification documentation does not change that source.

| Platform / toolchain | Executed result |
| --- | --- |
| macOS arm64 / Apple Swift 6.4.2 | `swift test` and `swift test -c release`: 828 tests pass per configuration (15 specification harness tests, 812 parser/library tests and one independent extension-HTML test) |
| PowerG5 / Linux x86_64 / Swift 6.4.4 | `swift test -j 1` and `swift test -j 1 -c release`: the same 828 tests pass per configuration |
| PiPi / Linux aarch64 / Debian 13.7 / Swift 6.4.2 / 16 KiB pages | `swift test -j 1` and `swift test -j 1 -c release`: the same 828 tests pass per configuration |
| Linux x86_64 / minimum Swift 6.2.0 | [PR CI 52971787977](https://github.com/kerker00/GMSetzer/actions/runs/52971787977) builds ordinary and instrumented library modules; this lane does not run tests |

Every completed full suite retains all 652 CommonMark and 672 GFM examples.
The ten focused `SourceEditingTests` include the 36 old/new heading-level
combinations, stale-source rejection, no-op, task/grammar protection,
Unicode/CRLF, EOF/empty-line separation and exact source/output/node-visit bounds.
All eight DocC archives build with documentation warnings treated as errors;
the unchanged frozen source API guard passes at 2,081 declarations.

The Linux transfer archive was verified before extraction (SHA-256
`206f473edb1d7f725cb35ffee77c128add85e3349c89b71819d31d28f61dac26`).
Linux builds use isolated directories and one job on each existing host.
PiPi's sources came only from the Mac, preserving its Internet isolation.
No installations, GUI tests, new environments or network/host configuration
changes were required. Raw logs, the original and additional ARM64 evidence
archives, and their hash manifest remain in ignored `.artifacts/source-edit-1.7/`.
No protected baseline, existing parser behavior, runtime dependency, version
identity or release tag changed. Final release clients, minimum-toolchain full
test qualification and integrated R2–R6 acceptance remain open; R1 is not 1.7
release acceptance. [PR #123](https://github.com/kerker00/GMSetzer/pull/123)
merged this R1 package at `a8f983c831a571b2362a3ea0d12964f22ced31bd`;
its tree matches the qualified branch tip.
