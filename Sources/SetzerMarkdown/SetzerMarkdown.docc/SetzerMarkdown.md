# ``SetzerMarkdown``

Write normalized CommonMark/GFM and import a bounded HTML subset without I/O.

## Overview

The writer verifies emitted Markdown by reparsing and comparing decoded tree
semantics. Only complete results expose output; strict mode refuses unsupported
loss. Best effort retains explicit diagnostics and loss counts. Raw HTML already
in a Markdown tree is preserved, rather than sanitized. Foreign HTML must use
the HTML reader, whose security filtering cannot be bypassed by mapping hooks.

Formatting preserves semantic soft breaks instead of reflowing prose. Generated
trees have empty source buffers and no invented Markdown provenance. HTML input
coordinates are returned separately. Files, terminal output, previews, safe
overwriting, resource acquisition and OCR belong to consumers.

## Topics

### Markdown output
- ``MarkdownWriter``
- ``MarkdownWriterOptions``
- ``MarkdownWriteResult``
- ``GeneratedDocumentBuilder``

### HTML import
- ``HTMLReader``
- ``HTMLInputMode``
- ``HTMLReadResult``
- ``HTMLDestinationContext``
- ``HTMLDestinationDecision``

### Completion and diagnostics
- ``ConversionMode``
- ``ConversionStatus``
- ``ConversionReport``
- ``ConversionDiagnostic``
- ``ConversionLimits``
