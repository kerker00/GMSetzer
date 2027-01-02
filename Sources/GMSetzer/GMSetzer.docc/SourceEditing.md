# Source commands

Prepare explicit edits bound to an immutable complete source snapshot.

## Overview

These are in-development 1.7 APIs. The published 1.6 tag does not contain them.
``MarkdownSourceEdit`` supplies ATX heading-level and existing GFM task-marker
actions plus ``MarkdownSourceEdit/inlineFormat(bytes:selection:style:action:parser:control:)``
for emphasis, strong, strikethrough and code spans. List commands continue or
leave an empty item/quote, change item indentation and renumber ordered items.

```swift
let original = Array("word".utf8)
let plan = try MarkdownSourceEdit.inlineFormat(
    bytes: original, selection: SourceRange(0, 4), style: .strong)
let candidate = try plan.applying(to: original)
// candidate spells **word**; selection is UTF-8 range 2..<6.
```

The host validates its current document/configuration revision before applying
the plan through its own undo/IME-safe transaction. ``MarkdownSourceEditPlan``
checks the entire original byte snapshot, including untouched regions. A no-op
is still snapshot-bound. The library performs no writes and owns no undo stack.

## Inline selection policy

The selection is a nonempty UTF-8 range within one paragraph, heading or table
cell. Complete inline children and independently decodable text are admitted;
partial escapes/entities, links/images/code, mixed removal, cross-block ranges
and selected raw HTML/custom/code-block payloads refuse. Projected quote/list
continuation prefixes are not guessed into a contiguous new wrapper. Syntax
details must be collected and required native marker/reference facts retained.

``MarkdownInlineEditAction/apply`` is a no-op inside the requested style.
``MarkdownInlineEditAction/remove`` and ``MarkdownInlineEditAction/toggle`` remove
one complete construct or its complete inner selection; partial removal does not
expand to neighboring text. Unformatted removal is a no-op. New emphasis styles
keep edge whitespace outside their markers, reject whitespace-only requests and
select the resulting non-whitespace content. Strikethrough requires its selected
GFM grammar. Result coordinates address source bytes, including any escapes.

Code application makes the selected source spelling literal, chooses a longer
backtick fence and pads when necessary. CommonMark line-break normalization and
NUL replacement remain explicit code semantics. Removal escapes the native
literal, including character references for edge whitespace, so code-contained
links, HTML, emphasis or URLs do not become active syntax. Exact undo belongs to
the host; repeated commands need not reproduce earlier source spelling.

## Validation and controls

Every changed candidate is reparsed with the same validated parser. Comparison
allows only the declared wrapper/code delta, preserving the remaining linked
tree, coalesced text, payloads, custom fallbacks and native reference keys/forms.
Equal reference destinations alone cannot prove unchanged binding identity.
Unknown styles/actions, ambiguous boundaries, incomplete facts/parses, exhausted
budgets or cancellation throw without returning an applicable partial plan.

Inline defaults admit at most 8 MiB source/candidate bytes, 200,000 aggregate
node visits, 200,000 intermediate/result records, 64 MiB cumulative text/output
and 128 Mi logical work units. Semantic attribute depth is at most 64. These are
size/work controls with synchronous parse admission, not CPU/RSS deadlines or a
bound on trusted callback instructions. Heading/task actions retain their own
documented defaults.

## List commands

``MarkdownSourceEdit/continueListOrQuote(bytes:atUTF8Offset:parser:control:)``
splits a parsed item paragraph or continues a quote. New tasks are unchecked;
ordered markers advance retaining delimiter and explicit leading-zero width. An explicit
empty prefix leaves one container level. Protected inline/code boundaries refuse.

``MarkdownSourceEdit/changeListIndentation(bytes:atUTF8Offset:action:parser:control:)``
moves an item subtree beneath its previous sibling or after its parent.
``MarkdownListIndentAction/outdent`` makes following nested siblings/parent
blocks children of the moved item, preserving physical source order. Outermost
outdent is a bound no-op. Quotes are never implicitly removed.

``MarkdownSourceEdit/renumberList(bytes:atUTF8Offset:startingAt:parser:control:)``
changes immediate ordered items only. Numbers fit nine decimal digits. Marker
growth shifts continuation indentation; required blank separators preserve
native list ownership when a non-1 marker cannot interrupt a paragraph.

All three commands require native syntax details and return resulting UTF-8
carets. Touched indentation tabs can normalize to spaces. Candidate reparse
checks the declared hierarchy/content/reference delta; list grouping/tightness
within the affected scope derives from resulting markers and blank lines.
Outside-scope payloads remain exact. List defaults allow 1,000,000 aggregate
visits and intermediate/result records, 64 MiB cumulative text/output and 128 Mi
logical work units, with the same hard 8 MiB source/candidate ceiling. Explicit
caller limits take precedence. Native marker-line ownership, empty-item
separators, quote paragraph boundaries and code payload tabs are checked by
keyboard-sequence regressions. Missing facts, ambiguous projections and exhausted/cancelled
work return no applicable partial plan. These checks do not establish consumer
editor behavior or final 1.7 acceptance.
