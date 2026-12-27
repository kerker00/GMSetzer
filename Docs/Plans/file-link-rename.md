# Checked source-preserving file link maintenance

`MarkdownFileLinkRename.prepare` prepares exact SuggestedFix edits for one
caller-requested logical file move within supplied project documents. It moves
no files and reads no resources. Inline destinations, images and reference
definition destinations are updated; reference labels and visible text/title
spelling remain intact. Outgoing relative links are rebased when their own
source moves. Root-relative style and query/fragment suffixes remain; fragment-
only self-links retain their original bytes. New path components use percent
encoding; native Markdown escaping protects replacement source components.

Native workspace destination resolution supplies exact root-relative identities.
Only contiguous collected syntax components can be replaced; discontinuous or
uneditable affected spellings refuse. Duplicate source keys and target collisions
refuse. The admitted scope is 128 documents / 8 MiB total, 4 MiB each, 65,536
nodes each / 262,144 aggregate, 4096 edits and 8 MiB aggregate candidate source,
further reduced by caller controls. Syntax details and complete parses are
required. Parsing/writing remain synchronous bounded operations, not hard
wall-clock/RSS guarantees.

Every changed candidate is reparsed and compared with strict canonical output
of the native destination transformation expected for that document. Incomplete,
lossy, unsupported or collateral semantic changes refuse the whole result.
The transformation's existing URI and opaque-content refusal policy remains.
This operation covers parsed Markdown links/images/reference destinations, not
links hidden in HTML, custom payloads, code literals or metadata strings. It
does not claim that a caller's selected scope is an entire filesystem project.

The caller supplies filesystem identity/collision checks and must establish
exact-byte and client application preconditions for each source. A native edit
plan alone does not make closed-file writes safe or filesystem moves atomic.
Initial tests cover inline/image/reference destinations, query/fragment and
visible-label preservation, moving-source rebasing, own-fragment no-op,
collisions, opaque affected content, cancellation and exact/plus-one edit limits.
Local build and all 797 tests pass (781 parser/library, 15 spec protecting
652 CommonMark and 672 GFM IDs, one extension HTML). Publication, minimum
supported Swift, exact-head Linux/Release and client qualification remain
separate gates.
