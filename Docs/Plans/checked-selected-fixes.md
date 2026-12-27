# Checked selected native lint fixes

`MarkdownLint.applySelected` fills a demonstrated public API gap: the existing
planner validates byte edits, while the parse-owning `fixAll` facade validates an
all-findings round. Consumers selecting a subset need the same native semantic
guard without implementing a competing comparison.

The operation accepts supplied source bytes, selections, parser, context and
configuration. Each selection must match the current snapshot identity, document
key and a finding in a fresh complete native analysis, with a permitted safe fix
index. The normal safe-only policy applies; there is no review/consent bypass.
Planning, expected-byte checks, conflicts and output limits remain native planner
responsibilities. The accepted candidate must reparse without parser diagnostics,
pass `LintFixSemantics`, complete reanalysis without directive issues and survive
the final cancellation check. The result contains candidate bytes, their current
report and the exact native plan. Failure throws and returns no applicable result.

Empty selections are a checked no-op. Duplicate native transactions follow the
planner's existing deduplication contract. A changed candidate with paste or
host-generated source ranges is refused with `context-needs-refresh`; no old
coordinate facts are silently reused. The operation has no filesystem, transport,
application revision or process dependency. Source, selection and edit budgets
remain the native analyzer/planner limits; synchronous parsing is bounded by
source admission rather than a hard CPU deadline.

Four focused tests pass on Apple Swift 6.4.2 / macOS arm64: one finding leaves
other findings unchanged and the report owns candidate bytes; stale/foreign/
invalid-index selections are refused; empty/cancelled work is distinguished;
source limits and snapshot-bound context are enforced. Normal build and all 783
library/spec tests pass locally (767 parser/library, 15 spec tests including all
652 CommonMark and 672 GFM IDs, one extension-HTML test). PowerG5 SSH timed out,
so Linux and minimum-Swift,
Release, DocC/frozen API and independent tagged-consumer gates remain open.
No benchmark, hosted CI, tag or release was run. Runtime identity remains 1.5.0;
the new API is development-only until a separately approved publication.
