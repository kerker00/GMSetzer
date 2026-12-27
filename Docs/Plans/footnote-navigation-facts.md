# Native footnote occurrence facts (G20)

`Footnotes.occurrences(in:control:)` is a read-only operation over one supplied
immutable `Document`. The caller selects the existing footnote extension and
collects syntax details when parsing. Ordinary CommonMark/GFM defaults do not
enable footnotes. No filesystem, URI, editor state, source reparse or new grammar
is involved.

Each occurrence contains a native normalized byte key, node source range, exact
label components, definition flag and the source range of its first definition.
Definitions include unused and duplicate definitions. Resolved calls include
calls in all parsed definition bodies, independently of display numbering or
reachability. Unresolved literal syntax, code and escaped markers are absent.
Duplicate definitions retain their own source but bind to the same first native
definition; consumers can distinguish the binding declaration by range equality.
Unicode full case folding and opaque escape/entity spelling reuse the parser's
existing normalization. Canonical Unicode equivalence is not added.

The API throws `DocumentServiceIssue` and returns no partial array on cancellation,
caller budget exhaustion, parser diagnostics or missing/inexact source components.
Source-free nodes cannot fabricate navigation coordinates. Admission is additionally
capped at 4 MiB of source, 65,536 nodes, 262,144 tokens, 4,096 label components and
4,096 bytes per raw label. Caller budgets charge tree passes and token visits,
raw-label work, intermediate component records, emitted occurrences and copied
key bytes. Cancellation probes run at these bounded checkpoints; this is not a
wall-clock deadline. Returned range metadata uses entry limits rather than text
byte limits. No label rename or completion API is introduced.

Seven focused macOS arm64 / Apple Swift 6.4.2 tests pass: first-definition binding,
unused/duplicate definitions, native Unicode and entity identity, container/CRLF
and non-BMP byte components, opt-in and protected syntax, missing syntax details,
all caller budget classes, cancellation, incomplete parsing, missing components
and the independent occurrence cap. All 814 package tests pass in Debug and
Release on macOS arm64 / Apple Swift 6.4.2 and Linux x86_64 / Swift 6.4.4 at
runtime/test source `57b7337`. All 652 CommonMark and 672 GFM IDs remain protected.
Eight DocC archives pass with documentation warnings treated as errors, and the
frozen API guard accepts 2,073 source declarations across eight modules. The
Linux Swift 6.2 PR build CI52165255059 passes at that exact source. A relocated
Linux build cache was rejected by the compiler; the qualifying runs use fresh
builds. This API is unpublished; native Windows and exact-final-main
minimum-Swift release qualification remain separate gates.
