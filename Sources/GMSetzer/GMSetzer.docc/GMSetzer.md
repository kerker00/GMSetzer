# ``GMSetzer``

Parse Markdown into a source-positioned Swift tree and render HTML with safe defaults.

## Overview

GMSetzer implements CommonMark and GitHub Flavored Markdown, with independently
selected front matter, footnotes, math, alerts and callouts. All seven library
products use Swift's standard library and have no external runtime dependencies.
Use Swift 6.2 or later, on macOS 15+, iOS 18+, visionOS 2+, or Linux.

For an HTML fragment:

```swift
import GMSetzer

let html = try MarkdownHTML.render("# Hello\n\n**Swift** Markdown.")
```

For a retained tree, optional tokens, positions, analysis or progressive output,
use `MarkdownParser` and the services re-exported by this module. No parsing,
linting, networking, file access or UI work runs implicitly in the background.

``MarkdownLint`` provides single-document lint and bounded fix-all. Fix-all
returns explicit stop/issues for limits, cancellation and parser diagnostics;
parser configuration, diagnostic, host-range and plan validation errors can
throw. Its overloads document these error types. Thrown errors return no result;
the facade never mutates caller-owned bytes or writes files.
Existing overloads stop on conflicts. The explicit
``LintFixAllConflictPolicy/deferConflicting`` option re-plans only whole
nonconflicting transactions and reconsiders deferred findings after acceptance.
``LintFixRound/deferredFixes`` counts the transactions deferred for that round's
input snapshot; direct plan application remains atomic.

## Topics

### Start here
- <doc:GettingStarted>
- <doc:ExtensionSelection>
- <doc:HTMLSafety>
- <doc:ProgressiveOutput>
- <doc:EditorIntegration>
- <doc:TreeQueries>
- <doc:Compatibility>
- <doc:MarkdownOutput>

### HTML convenience and composition
- ``MarkdownHTML``
- ``FootnotesHTMLRenderer``
- ``AdmonitionHTML``

### Parse-owning lint and bounded fix-all (1.1)
- ``MarkdownLint``
- ``MarkdownLintError``
- ``LintFixAllResult``
- ``LintFixAllConflictPolicy``
- ``LintFixAllStopReason``
- ``LintFixAllIssue``
- ``LintFixAllIssueCode``
- ``LintFixRound``

### Snapshot-bound source commands (1.7 development)
- <doc:SourceEditing>
- ``MarkdownSourceEdit``
- ``MarkdownSourceEditPlan``
- ``MarkdownInlineStyle``
- ``MarkdownInlineEditAction``
- ``MarkdownListIndentAction``

### Native table source commands (1.7 development)
- <doc:TableEditing>
- ``MarkdownTableGrid``
- ``MarkdownTableRow``
- ``MarkdownTableCell``
- ``MarkdownTablePosition``
- ``MarkdownTableEditAction``
- ``MarkdownTableNavigation``
