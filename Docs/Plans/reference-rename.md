# Checked native reference rename

Dependent on native navigation facts. Reference occurrences now declare their
native form and exact contiguous rename range (or nil for discontinuous spelling).
`MarkdownReferenceRename.prepare` owns the full consumer-neutral refactor over
supplied bytes, parser, output flavor and bounded document controls.

New names use native label normalization, with a 999-scalar / 4096-byte bound;
empty/control/bracket/backslash spellings refuse. One unique original definition
is required and normalized collisions with another definition refuse. Full uses
replace their identifier; collapsed uses insert into their empty reference part;
shortcuts append an explicit reference so displayed text/alt text stays intact.
Discontinuous identifiers refuse instead of replacing their source hull.

The native SuggestedFix validates exact expected bytes and disjoint edits. The
candidate reparses and must have the expected renamed occurrence count; newly
bound previously unresolved literals refuse. Strict native serialization of both
snapshots must complete without loss and produce identical canonical bytes.
The returned refactor edits retain original spelling elsewhere; canonical writer
output is verification only, never the source replacement. This operation is a
reviewed rename, not a safe-only lint fix. It never writes files.

Source/candidate admission caps at 8 MiB and the supplied smaller control bounds;
reference facts cap at 4096 entries / 200,000 visits. Cancellation and unsupported
native writer/parser conditions return no applicable result. The default parser
collects syntax details; callers providing a parser must enable them explicitly.
Three focused tests pass on Apple Swift 6.4.2 / macOS arm64, covering all reference
forms, visible label preservation, exact native edits, collisions/ambiguity/new
bindings, invalid names, missing details and cancellation. Full normal tests are
passed locally: build and all 792 library/spec tests (776 library/parser,
15 specification tests protecting 652 CommonMark and 672 GFM IDs, one extension
HTML test). Linux/Release/minimum Swift, DocC/API, tagged consumers
and publication remain open; no release identity or runtime dependency changes.
