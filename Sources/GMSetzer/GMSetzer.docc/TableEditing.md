# Table commands

Read native source grids and prepare snapshot-bound row/column edits.

## Overview

These are development 1.7 APIs, absent from published 1.6.0.
``MarkdownSourceEdit/tableGrid(bytes:atUTF8Offset:parser:control:)`` exposes
``MarkdownTableGrid`` with native cells, explicit missing/overflow flags,
source-spelled selections and schema alignments. Rows exclude the delimiter;
``MarkdownTablePosition`` uses zero-based coordinates and row zero is the header.

``MarkdownSourceEdit/editTable(bytes:atUTF8Offset:action:parser:control:)`` supplies
row/column insertion, deletion and movement through ``MarkdownTableEditAction``.
Header promotion preserves payloads; a hidden-cell promotion refuses. Schema
changes keep hidden cells hidden. Deleting the last row/column deletes the table
subject to unchanged surrounding semantics. Boundary movements are bound no-ops.

``MarkdownSourceEdit/navigateTable(bytes:atUTF8Offset:direction:appendRowAtEnd:parser:control:)``
selects visible cells through ``MarkdownTableNavigation``. Empty anchors retain
their cell identity during repeated Tab. Missing targets are materialized and
appending an empty body row at the final cell is explicit. Hidden cells remain
available as facts, not visible navigation targets.

``MarkdownSourceEdit/alignTableColumn(bytes:atUTF8Offset:alignment:parser:control:)``
sets the native GFM alignment.
``MarkdownSourceEdit/formatTable(bytes:atUTF8Offset:parser:control:)`` uses the
existing native table display-width policy. Changed tables normalize cell
padding and pipe style while preserving payload spelling and native container
prefixes. Different original prefix origins may have different physical columns.

## Validation and limits

Commands require collected native row/delimiter facts and complete parsing.
Candidate reparse verifies the requested matrix, cell payloads/reference
keys/forms and the entire unrelated tree. Profiles never gain disabled table
syntax through source guessing. The whole original snapshot is checked again by
``MarkdownSourceEditPlan/applying(to:)``; hosts own current revisions and undo.

The hard source/candidate ceiling is 8 MiB and the grid ceiling 200,000 cells.
Defaults allow 1,000,000 aggregate visits/records, 64 MiB cumulative text/output
and 128 Mi logical work units. Missing facts, limits, cancellation and unsupported
contexts return no applicable partial plan. These checks do not establish GUI,
consumer keyboard integration or final release acceptance.
