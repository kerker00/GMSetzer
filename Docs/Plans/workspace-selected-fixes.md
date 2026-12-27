# Checked local selections with workspace rules

Review correction: selected-document navigation line/source locations
are snapshot-bound too. A changed candidate now refuses with contextNeedsRefresh
before reanalysis; preserving old valid byte boundaries does not make those
coordinates current. Document-wide navigation locations contain no offsets and
remain admissible. An executable regression reproduced stale-coordinate acceptance
and a later invalid-location error; both now require the same explicit refresh.

The focused six-test selected-fix suite and complete 803-test local Debug suite
pass after the correction (787 parser/library, 15 spec, one extension HTML).
Protected CommonMark/GFM IDs remain unchanged. Exact-source Release/Linux and
the final consumer refresh are recorded separately.

`MarkdownLint.applySelected` accepts an optional complete supplied workspace.
`context.key` selects exactly one entry whose captured bytes must match the input;
that entry's captured context supplies authoritative host facts. Fresh original
and candidate analyses run in the same immutable workspace, preserving supplied
resource statuses, receipts, generated bodies, navigation and slug policy.
The selected document is reparsed/replaced; other supplied parses remain intact.

This permits local safe fixes while workspace rules are enabled, without
disabling configured rules or treating missing context as a complete analysis.
Selection membership, safe policy, strict native semantic comparison and
snapshot-bound context refusal remain unchanged. Partial inventories, ambiguous
or mismatched selected entries and incomplete joint analysis refuse. Cross-file
edit selection, filesystem reads, resource refresh or direct application are not
added. The caller owns a consistent supplied scope and refresh after edits.

A regression test checks local trailing-space fixes alongside cross-file links,
candidate ownership/complete status, partial/stale refusal and captured paste
context preservation. This addresses a demonstrated combined-consumer gap;
standalone defaults and version identity remain unchanged. Platform/release and
consumer acceptance are recorded separately before publication. Local build and
all 802 tests pass (786 parser/library, 15 spec protecting 652 CommonMark and
672 GFM IDs, one extension HTML). A prior Release run overlapped subsequent source
edits and is not exact-head evidence for this correction; it must be repeated
against the committed source.
