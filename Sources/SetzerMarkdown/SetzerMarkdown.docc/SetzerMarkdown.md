# ``SetzerMarkdown``

Write normalized CommonMark/GFM and import a bounded HTML subset without I/O.

## Overview

The writer verifies emitted Markdown by reparsing and comparing decoded tree
semantics. Only complete results expose output; strict mode refuses unsupported
loss. Best effort retains explicit diagnostics and loss counts. Raw HTML already
in a Markdown tree is preserved, rather than sanitized. Foreign HTML must use
the HTML reader, whose security filtering cannot be bypassed by mapping hooks.

Owned block/section output includes required footnote dependencies. Existing
front matter, footnotes, math, alerts and callouts require explicit writer flags;
emission and semantic reparse use matching grammars. CommonMark/GFM defaults
remain unchanged. Foreign handles and context-dependent fragments refuse.

Formatting preserves semantic soft breaks instead of reflowing prose. Generated
trees have empty source buffers and no invented Markdown provenance. HTML input
coordinates are returned separately. Files, terminal output, previews, safe
overwriting, resource acquisition and OCR belong to consumers.

## Unreleased document transformations

WP15.1 provides a preflighted whole-document semantic copy plan and source-free
results with explicit old/new node provenance. Execution requires the admitted
view; partial plans/trees never escape refusal, limits or cancellation. Native
extensions are preserved, with original-byte front matter materialized verbatim.
Raw HTML and unknown custom kinds require explicit retention. This does not
sanitize HTML or approve existing destinations. WP15.2 adds preflighted heading
shifts and simultaneous level mappings over the document, an owned subtree or a
container-scoped section. Out-of-range levels refuse rather than clamp. Plans
expose complete requested heading edits, independently of diagnostic truncation.
Opaque custom subtrees are excluded from edits. WP15.3 maps typed decoded
link/image destinations through pure keep/replace/refuse callbacks and URI
admission before/after mapping. WP15.4 combines ordered standalone blocks,
sections and documents, closes footnote dependencies, repairs colliding labels
and requires explicit metadata selection/omission for multiple inputs. It reports
preserved fragment-only destinations or refuses them under an explicit policy;
no hidden link repair, metadata decoding/merge or resource I/O follows.
Combination provenance maps non-root nodes to input slots/handles and records
all original roots separately. Single-input provenance still includes its root.

## Topics

### Markdown output
- ``MarkdownWriter``
- ``MarkdownWriterOptions``
- ``MarkdownWriterExtensions``
- ``MarkdownWriteResult``
- ``GeneratedDocumentBuilder``

### Document transformations
- ``DocumentTransformer``
- ``DocumentTransformScope``
- ``DestinationURIPolicy``
- ``DocumentDestinationContext``
- ``DocumentDestinationDecision``
- ``DocumentDestinationEdit``
- ``DocumentCombinationInput``
- ``DocumentCombinationOptions``
- ``CombinationMetadataPolicy``
- ``CombinationFragmentPolicy``
- ``DocumentCombinationPlan``
- ``DocumentFootnoteRename``
- ``CombinedDocument``
- ``DocumentCombinationOrigin``
- ``HeadingLevelChange``
- ``HeadingTransformScope``
- ``DocumentHeadingEdit``
- ``DocumentTransformPlan``
- ``DocumentTransformResult``
- ``TransformedDocument``
- ``DocumentTransformOrigin``
- ``DocumentTransformOptions``
- ``DocumentTransformRetention``
- ``DocumentTransformLimits``
- ``DocumentTransformStatus``
- ``DocumentTransformReport``
- ``DocumentTransformDiagnostic``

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
