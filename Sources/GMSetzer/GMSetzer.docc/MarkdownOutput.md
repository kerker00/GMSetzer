# Write Markdown and import HTML

Use the public writer and HTML reader through the umbrella or `SetzerMarkdown`.

## Overview

```swift
import GMSetzer

let document = MarkdownParser(profile: .gfm).parse("# Title\n\n- [x] Done\n")
let written = MarkdownWriter(options: .init(flavor: .gfm)).write(document)
let imported = HTMLReader(inputMode: .fragment)
    .markdown("<h1>Title</h1><p>Text</p>")
```

Inspect completion and reports before using output. Strict mode is the default;
unsupported semantic loss refuses. Best effort is explicit and retains loss
counts even when diagnostic storage is truncated. The writer reparses output
and compares decoded tree semantics. Existing raw Markdown HTML is preserved,
not sanitized; foreign HTML uses the bounded reader and safe destination checks.

Create source-free trees with `GeneratedDocumentBuilder`; its empty ranges do
not invent Markdown provenance. HTML import returns original HTML ranges in a
separate node map. Source-backed document contracts remain unchanged.

Writer options cover indentation, list markers/numbering, fences and final LF.
Soft breaks are preserved rather than reflowed. HTML import supports documents
and fragments, code, lists, GFM tables/tasks and caller-controlled destinations.
Base URL resolution and pure mapping callbacks never fetch resources. Limits
and cancellation are cooperative; callbacks are a caller trust boundary.

The caller owns files, terminal formatting, `--check`, preview/diff and safe
overwriting. OCR and document-layout recognition belong in future adapters.
Subtree output and general tree transformations are deferred beyond 1.3.
