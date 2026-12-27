# Native destination completion context

`MarkdownDestinationCompletion.context` locates one contiguous single-line native
destination component at an exact supplied UTF-8 cursor. Complete contexts come
from collected syntax details. For still-open destinations, at most two bounded
closing probes (`)` and `>)`) are parsed; only a native link/image component
ending exactly at the original cursor with the inserted closing delimiter is
admitted. No ad-hoc Markdown prefix parser or consumer escape policy is needed.
Code/HTML literals and escaped or unresolved reference syntax remain excluded by
native parsing. The returned range always belongs to original source bytes;
probe delimiters are neither returned as edits nor persisted.

Inputs/probes cap at 4 MiB and 65,536 parsed nodes, destinations at 4096 bytes;
caller source/node/work/entry/output controls reduce those limits. Token scans
share the caller's logical work allowance across attempts. Native parsing and
SourceIndex construction remain synchronous operations with post-call checks,
not interruptible or hard latency/RSS guarantees. Syntax details and complete
original parser status are required. No file or network reads are performed.

`sourceSpelling(for:)` protects an already URI-spelled destination component with
native Markdown escaping. ASCII whitespace/controls refuse (URI callers may
percent-encode data first); this does not add delimiters or approve a URI scheme.
The 4096-byte input and caller/8192-byte default output limits prevent unbounded
replacement expansion. Reference identifier completion is a separate native
occurrence service; this API does not claim incomplete reference-label support.

Four tests cover complete/unfinished inline, angle, image and quote contexts,
code/HTML/escaped false triggers, exact source ranges, Unicode cursor boundaries,
cancellation/admission limits and replacement equivalence for literal entities
and Markdown delimiters. Local build and all 801 tests pass (785 parser/library,
15 spec protecting 652 CommonMark and 672 GFM IDs, one extension HTML).
This additive API is unpublished; version identity
remains 1.5.0 development, pending platform/release and consumer qualification.
