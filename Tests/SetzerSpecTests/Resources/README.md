# Specification examples

These files are test data, not part of the library, and are **not** covered
by the MIT licence of GMSetzer.

| File | Source | Licence |
| --- | --- | --- |
| `commonmark-0.31.2.json` | [CommonMark Spec 0.31.2](https://spec.commonmark.org/0.31.2/), `spec.json` | [CC-BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), © John MacFarlane |
| `gfm-0.29.json` | GFM 0.29-derived `test/spec.txt`, pinned to [swift-cmark revision 08ddb528](https://github.com/swiftlang/swift-cmark/blob/08ddb528923cc1a6527e02b7a1aee9e516ca749a/test/spec.txt), a fork of [cmark-gfm](https://github.com/github/cmark-gfm); converted by `setzer-tools update-specs` (`Tools/SetzerTools`) | [CC-BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), © John MacFarlane, GitHub |

Regenerate with `swift run --package-path Tools/SetzerTools setzer-tools
update-specs`. URLs/revisions and SHA-256 digests are fixed in
`Tools/SetzerTools/Sources/SetzerToolsCore/Generators.swift`; a changed
download leaves both fixtures untouched.
Updating versions or source digests is a separate reviewed corpus change.
The pinned Swift fork reproduces the existing fixture without changes.

The GFM file adds an `extension`
field taken from the example fence (`table`, `strikethrough`, `autolink`,
`tagfilter`, `disabled`). As in upstream's spec runner, each GFM example runs
with exactly its own extension (`disabled` selects the task list) plus
GitHub's nested-strong rendering; core examples run without extensions.

The corpus has 672 examples. Both task list examples (279 and 280) are marked
`disabled` in the upstream source but are required here and run with all other
examples. The 670-example count excluded them and was incomplete for GMSetzer.

`baseline.json` records passing example IDs per profile. The spec tests fail
if any protected example regresses, even if another starts passing. Add new
passing IDs in the same commit. M1 protected 339 CommonMark and 339 GFM
examples. M2 protected 652 CommonMark and 641 GFM examples; M4 protects all
672 GFM examples. Fixtures/digests are unchanged. The harness uses the explicit
`HTMLRenderer.conformance` configuration for trusted fixtures (raw HTML,
comments and unsafe URL examples); safe-default rendering is tested separately.
At M0 only CommonMark 207 and GFM 176/188 passed; those
rendered empty output and did not demonstrate parser implementation.

The default specification check remains exact. The separately tested optional
`HTMLNormalization` helper only removes generated br/hr/img closing slashes;
it preserves text whitespace, attributes, code and original raw HTML. It is not
used to turn a strict fixture mismatch into a protected pass. No GFM mismatch
remains; see [GFM](../../../Docs/README.md#gfm).

The marker-token step also runs all 1,324 examples with syntax collection on
and off. It requires identical semantic nodes/source segments, diagnostics,
source and fallback metadata, exact annotated HTML and no duplicated container
markers. This adds provenance coverage without changing fixtures or baseline IDs.

The first M5 step also supplies `FrontMatter.implementation` without selecting
it for every example. Nodes, tokens, diagnostics and exact HTML must remain
identical to the strict CommonMark/GFM parser. Front matter itself is tested
separately with original project-authored examples, not by changing spec data.

The named-footnote step adds a separate all-example check with
`Footnotes.implementation` supplied but unselected, comparing nodes, tokens,
diagnostics and `FootnotesHTMLRenderer` with conformance settings against all
1,324 expected outputs. Original footnote/combination tests live outside these
protected fixtures; no baseline ID or upstream fixture is modified.

The math step separately supplies `Math.implementation` without selecting it
for all 1,324 examples, comparing complete nodes, tokens, diagnostics and exact
conformance HTML. Math grammar and combinations are tested with original
project strings outside the upstream fixtures. No protected ID is changed.

The alert/callout step supplies both implementations without selecting them
for all 1,324 examples, comparing nodes/tokens/diagnostics and conformance HTML
through the composed admonition renderer. Feature and all-M5 combination tests
use original project strings. The protected fixture data and IDs are unchanged.
