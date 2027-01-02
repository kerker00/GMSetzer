# Snapshot-bound source commands (1.7 development)

The first 1.7 package implements `MarkdownSourceEdit.headingLevel` and
`MarkdownSourceEdit.toggleTask`. Merged R2 adds `MarkdownSourceEdit.inlineFormat`.
Merged R3 adds [list continuation, indentation and renumbering](ListEditing.md).
Keyboard-review corrections are qualified in
merged [PR #126](https://github.com/kerker00/GMSetzer/pull/126).
R4 [native table grids, navigation and editing](TableEditing.md) are qualified in
[PR #127](https://github.com/kerker00/GMSetzer/pull/127), pending owner review/merge. This is development code, not published 1.6.
The remaining required TOC package and integrated acceptance are tracked in the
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
UTF-8 selection (a collapsed caret for heading/task actions). Applying checks the entire source, not merely edited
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
source/candidate ceiling is 8 MiB; defaults are 200,000 visits, 4,096 entries, 8 MiB
output and 32 Mi work units for heading/task actions. Inline defaults below
also account for the richer comparison facts. Source validation, token visits and candidate checks
charge work; synchronous parser work is admitted by input size, not preempted by
a wall-clock timer. Limits/cancellation throw before an applicable plan escapes.
No host timing, minimum-runtime or product UI acceptance follows from this API.

## Inline formatting (R2)

```swift
let original = Array("word".utf8)
let plan = try MarkdownSourceEdit.inlineFormat(
    bytes: original, selection: SourceRange(0, 4), style: .strong)
let candidate = try plan.applying(to: original) // **word**
// plan.selection is SourceRange(2, 6), selecting the resulting content.
```

`MarkdownInlineStyle` provides `.emphasis`, `.strong`, `.strikethrough` and
`.code`. `MarkdownInlineEditAction` provides `.apply`, `.remove` and the default
`.toggle`. Unknown raw identities refuse. Apply is a bound no-op for a selection
already inside the requested style. Remove is a bound no-op only when no matching
style is present; mixed removal does not silently succeed. A no-op keeps the
requested selection. Removing/toggling an existing style requires the complete
source construct or its complete inner content. Partial removal does not expand
to neighboring content or split a format implicitly.

Selections are nonempty validated UTF-8 ranges within one native paragraph,
heading or table cell. The command admits complete inline children and independently
decodable text boundaries, including inside explicit link labels and formatting
containers. It refuses cuts through escapes/entities, partial links/images/code,
empty/cross-block selections, raw HTML, code blocks and selected custom payloads.
Plain paragraph soft/hard breaks can participate. New wrapping refuses projected
quote/list continuation prefixes or other discontinuous source; existing full
construct removal can preserve such prefixes through exact marker deletions.
Unrelated optional payloads remain in the comparison. Strikethrough requires its
actual selected GFM extension; no command changes the supplied parser profile.
Every inline command requires collected syntax details. Missing required native
marker/reference facts refuse even if a transform returned a collected empty table.

Emphasis/strong try asterisk spelling first, then underscores, accepting only
the exact requested wrapper and unchanged remaining semantics. Strikethrough
inserts two tildes; removing an existing native single-tilde spelling is supported.
Unicode edge whitespace stays outside new emphasis/strong/strike markers, and
the result selects their non-whitespace content. All-whitespace requests for
these styles refuse. An odd terminal backslash is doubled when required to keep
its literal meaning. A boundary whose outside escape prevents both spellings
refuses. Wrapping normally emits two insertions, removing a non-code format two
marker deletions; unaffected original content is not rewritten.

Code application makes the selected **source spelling** literal, rather than
decoding Markdown escapes/entities first. Its fence is one backtick longer than
the longest selected run. Padding separates edge backticks and compensates for
CommonMark's one-space trimming without dropping requested spaces. All-space
content remains valid. Existing code-span line-break normalization (CR/LF/CRLF
to spaces) and NUL replacement are explicit code semantics; original line-ending
bytes are retained by wrapping. A table profile that changes that literal
interpretation, such as escaped-pipe preprocessing, can cause a bounded refusal.

Code removal replaces the complete span with an escaped spelling of its native
literal. ASCII punctuation is escaped and leading/trailing whitespace encoded
as character references. This preserves literal text instead of activating links,
HTML, emphasis or GFM autolinks that were inside code. The resulting selection
covers that escaped source spelling. Ordinary word-only code removal needs no
escapes. Command toggles need not recover earlier byte spelling; host undo does.

Before/after validation follows linked tree order, independently of flat node
storage. It coalesces adjacent text, removes only the declared format wrapper or
replaces only an admitted exact code slice with a comparison hole. All remaining
node payloads/topology, custom fallbacks and native reference keys/forms stay
equal. Equal destinations are insufficient: changing a shortcut/collapsed label
to another definition with the same URL refuses. Code application additionally
requires an exact candidate code node and the declared literal; removal must
produce the same literal text with no newly activated structure.

Inline controls default to 200,000 aggregate node visits, 200,000 intermediate/
result records, 64 MiB aggregate copied/decoded/produced bytes and 128 Mi logical
work units. Candidate source still has the independent 8 MiB hard ceiling.
Decoding size is charged before text materialization; tokens, text partitions,
semantic streams, payloads, candidate construction and repeated spelling attempts
share the budget. Custom attribute comparisons have a depth ceiling of 64, with
shape/work admission before recursive payload equality. Cancellation or any limit
returns no applicable partial plan. Synchronous parsing and trusted callbacks
retain the size-admission/trust boundary above; these are not CPU/RSS deadlines.

### R2 qualification — 31 December 2026

Runtime/test commit `a93ba7dd8a0f19613856c6366fe61cfea70b41ab` in
[PR #124](https://github.com/kerker00/GMSetzer/pull/124) is qualified below.
Later qualification documentation does not change the tested source/fixtures.

| Platform / toolchain | Complete Debug and Release result |
| --- | --- |
| macOS arm64 / Apple Swift 6.4.2 | `swift test` and `swift test -c release`: 858 tests per configuration |
| PowerG5 / Linux x86_64 / Swift 6.4.4 | `swift test -j 1` and `swift test -j 1 -c release`: 858 tests per configuration |
| PiPi / Linux aarch64 / Debian 13.7 / Swift 6.4.2 / 16 KiB pages | Same single-job commands: 858 tests per configuration |

Each configuration passes 15 specification harness tests, 842 parser/library
tests and one independent extension-HTML test, retaining every protected
652 CommonMark / 672 GFM example. Thirty focused public-API tests include native
reference retargeting with equal URLs, alternate delimiters, escaping/entities,
Unicode/BOM/CRLF, whitespace/backticks, code literal preservation, missing facts,
reordered storage, cancellation and exact attribute-depth/source bounds.
All eight DocC archives build with documentation warnings treated as errors, and
the unchanged frozen API guard passes at 2,095 declarations. The
[minimum Swift 6.2 Linux PR build](https://github.com/kerker00/GMSetzer/actions/runs/53003114596)
passes ordinary and instrumented modules; it runs no tests. Source archive
SHA-256 `8af133f318df1ad3ac8b6fe70bd8a8035bc0d1ba4720b2e121c05a2f9d894717`
was verified before extraction on both existing Linux hosts. Builds use isolated
task directories and one job; PiPi's source comes only from the Mac, preserving
Internet isolation. No installs, GUI tests, new environments or network/host
configuration changes were made.

Raw logs, the source and evidence archive, and a verified hash manifest remain
in ignored `.artifacts/source-edit-1.7-R2/`. No spec/API baseline, parser default,
runtime dependency, version identity or release tag changed. Minimum-toolchain
full tests, fresh release clients and integrated R3–R6 acceptance remain open;
qualified R2 is not a complete or published 1.7 release. PR #124 was merged on
1 January 2027 at `f2483f3a5a4bd27fcc5763b601ee5c5b901c3788`; the merge tree
matches the qualified head, and its verified local/remote feature branches were removed.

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
