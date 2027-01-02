import SetzerSyntax

extension LintRuleID {
    public static let blankLinesAroundTables = Self("gmsetzer.lint.blank-lines-around-tables")!
    public static let hiddenTableCell = Self("gmsetzer.lint.hidden-table-cell")!
    public static let orphanedTableRows = Self("gmsetzer.lint.orphaned-table-rows")!
    public static let tableColumnStyle = Self("gmsetzer.lint.table-column-style")!
    public static let tableHeaderFormatting = Self("gmsetzer.lint.table-header-formatting")!
    public static let tableIndentation = Self("gmsetzer.lint.table-indentation")!
    public static let tablePipeStyle = Self("gmsetzer.lint.table-pipe-style")!
    public static let tableSort = Self("gmsetzer.lint.table-sort")!
}

/// One physical line of a parsed table: the header row, the delimiter row
/// (which is not a node) or a body row, including lazy continuation rows.
struct LintTableLine {
    /// The row node; `nil` for the delimiter row.
    let node: Int?
    let line: LintLine
    /// Where the row begins inside its container, before any indentation;
    /// `nil` when a delimiter row's container prefix cannot be established.
    let indent: Int?
    /// Content without surrounding spaces or tabs.
    let start: Int
    let end: Int
    /// Unescaped pipes, as absolute source offsets.
    let pipes: [Int]

    var leading: Bool { pipes.first == start }
    var trailing: Bool { end > start && pipes.last == end - 1 }
    var cells: Int { pipes.count + 1 - (leading ? 1 : 0) - (trailing ? 1 : 0) }
}

extension RecommendedRule {
    static let tablesFootnotes: [any LintRule] = [
        Self(id: .blankLinesAroundTables, name: ("Blank lines around tables", "Leerzeilen um Tabellen"),
             explanation: ("Require a blank line between a parsed table and adjacent lines, inside the same container markers. Lazy text after a table belongs to it. Document edges, front matter and whole-line HTML comments are exempt.",
                           "Verlangt eine Leerzeile zwischen einer erkannten Tabelle und benachbarten Zeilen, innerhalb derselben Containermarker. Fauler Text nach einer Tabelle gehört zu ihr. Dokumentränder, Front Matter und ganzzeilige HTML-Kommentare sind ausgenommen."),
             finding: ("Missing blank line at the table boundary.", "Leerzeile an der Tabellengrenze fehlt."), category: .whitespace, tags: ["blank_lines", "table"],
             foreign: ("MD058", "blanks-around-tables"), fixes: .reviewRequired),
        Self(id: .tablePipeStyle, name: ("Table pipe style", "Stil der Tabellenrandstriche"),
             explanation: ("Rows use leading and trailing pipes as configured. Consistent takes the first table's header row for the document; per_table takes each table's own header row. The delimiter row and lazy rows count as rows; escaped pipes are content.",
                           "Zeilen verwenden Rand-Pipes wie eingestellt. Consistent übernimmt die Kopfzeile der ersten Tabelle für das Dokument; per_table die Kopfzeile jeder Tabelle. Trennzeile und faule Zeilen zählen als Zeilen; maskierte Pipes sind Inhalt."),
             finding: ("Table row edge does not match pipe style {style}.", "Rand der Tabellenzeile entspricht nicht dem Pipe-Stil {style}."), category: .tables, tags: ["table"],
             foreign: ("MD055", "table-pipe-style"),
             options: [("style", .choice(["consistent", "leading_only", "trailing_only", "leading_and_trailing", "no_leading_or_trailing", "per_table"]), .string("consistent"),
                        "Required leading/trailing pipe style.", "Verlangter Stil der Rand-Pipes.")]),
        Self(id: .tableColumnStyle, name: ("Table column style", "Stil der Tabellenspalten"),
             explanation: ("Aligned tables keep their pipes in the header pipes' display columns, up to the table's right edge; East Asian wide characters and emoji presentation sequences count two columns, and tabs, other controls and nonspacing/enclosing marks none. Compact cells have one space of padding, tight cells none; outer edges without a pipe are not padded. Any accepts a table matching one style and otherwise reports the closest style. Padding corrections never change cell content.",
                           "Ausgerichtete Tabellen halten ihre Pipes bis zum rechten Tabellenrand in den Anzeigespalten der Kopfzeilen-Pipes; ostasiatisch breite Zeichen und Emoji-Präsentationsfolgen zählen zwei Spalten, Tabulatoren, andere Steuerzeichen sowie nichtabständige und einschließende Markierungen keine. Kompakte Zellen haben ein Leerzeichen Polsterung, enge keine; Ränder ohne Pipe werden nicht gepolstert. Any akzeptiert eine Tabelle, die einem Stil entspricht, und meldet sonst den nächstliegenden. Polsterkorrekturen ändern nie den Zellinhalt."),
             finding: ("Table pipe does not match column style {style}.", "Tabellen-Pipe entspricht nicht dem Spaltenstil {style}."), category: .tables, tags: ["table"],
             foreign: ("MD060", "table-column-style"),
             options: [("style", .choice(["any", "aligned", "compact", "tight"]), .string("any"), "Required column style.", "Verlangter Spaltenstil."),
                       ("aligned_delimiter", .boolean, .boolean(false), "Align delimiter-row pipes with the header row for compact and tight tables too.",
                        "Pipes der Trennzeile auch bei kompakten und engen Tabellen an der Kopfzeile ausrichten.")], fixes: .safe),
        Self(id: .hiddenTableCell, name: ("Hidden table cell", "Verborgene Tabellenzelle"),
             explanation: ("Report body cells beyond the header width, which GFM drops from the rendered table.", "Meldet Zellen jenseits der Kopfzeilenbreite, die GFM aus der dargestellten Tabelle entfernt."),
             finding: ("Table cells beyond the header width are not rendered.", "Tabellenzellen jenseits der Kopfzeilenbreite werden nicht dargestellt."), category: .tables, tags: ["table"]),
        Self(id: .orphanedTableRows, name: ("Orphaned table rows", "Verwaiste Tabellenzeilen"),
             explanation: ("Report paragraph lines that start and end with an unescaped pipe: rows without a header and delimiter row, or rows separated from their table by a blank line. They render as text.",
                           "Meldet Absatzzeilen, die mit einer unmaskierten Pipe beginnen und enden: Zeilen ohne Kopf- und Trennzeile oder durch eine Leerzeile von ihrer Tabelle getrennt. Sie erscheinen als Text."),
             finding: ("Pipe row is not part of a table.", "Pipe-Zeile gehört zu keiner Tabelle."), category: .tables, tags: ["table"]),
        Self(id: .tableHeaderFormatting, name: ("Table header formatting", "Formatierung in Tabellenköpfen"),
             explanation: ("Report emphasis, strong emphasis and strikethrough in header cells, which already render as headers. A proposal keeps the formatted text.",
                           "Meldet Hervorhebung, starke Hervorhebung und Durchstreichung in Kopfzellen, die bereits als Kopf erscheinen. Ein Vorschlag behält den formatierten Text."),
             finding: ("Header cell text is formatted.", "Text der Kopfzelle ist formatiert."), category: .tables, tags: ["table"], fixes: .reviewRequired),
        Self(id: .tableIndentation, name: ("Table indentation", "Tabelleneinrückung"),
             explanation: ("Rows start at their container's content edge. A delimiter row is checked when it repeats the header row's container prefix.",
                           "Zeilen beginnen am Inhaltsrand ihres Containers. Eine Trennzeile wird geprüft, wenn sie das Containerpräfix der Kopfzeile wiederholt."),
             finding: ("Table row is indented.", "Tabellenzeile ist eingerückt."), category: .tables, tags: ["table"], fixes: .reviewRequired),
        Self(id: .tableSort, name: ("Table sort order", "Sortierung von Tabellen"),
             explanation: ("Body rows sort by the plain text of the configured column. Cells that are both decimal numbers compare numerically, others by Unicode-lowercased scalar order; missing cells are empty. Rows are never moved automatically.",
                           "Datenzeilen werden nach dem reinen Text der eingestellten Spalte sortiert. Zwei Dezimalzahlen werden numerisch verglichen, sonst nach Unicode-Kleinschreibung und Skalarreihenfolge; fehlende Zellen sind leer. Zeilen werden nie automatisch verschoben."),
             finding: ("Table row is out of {order} order.", "Tabellenzeile verletzt die Reihenfolge {order}."), category: .tables, tags: ["table"],
             options: [("column", .integer(in: 1...Int.max), .integer(1), "One-based sort column.", "Sortierspalte, ab eins gezählt."),
                       ("order", .choice(["ascending", "descending"]), .string("ascending"), "Required sort direction.", "Verlangte Sortierrichtung.")]),
    ]
    private static let tableFootnoteIDs = Set((tablesFootnotes + footnoteRules).map { $0.descriptor.id })

    func tablesFootnotes(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard Self.tableFootnoteIDs.contains(id) else { return }
        let declared = Set(facts.context.extensions.map(Self.asciiLowercased)).union([Self.asciiLowercased(facts.context.dialect.identifier)])
        if !declared.isDisjoint(with: Self.foreignGrammars) { throw LintUnsupportedSyntax(.foreignTableGrammar) }
        switch id {
        case .orphanedTableRows: try orphanedRows(facts, setting, &sink)
        case .emptyFootnoteDefinition, .footnoteAfterPunctuation, .footnoteDefinitionOrder, .footnoteLabelSequence, .footnoteUnused:
            try footnoteDetails(facts, setting, &sink)
        default: try tableDetails(facts, setting, &sink)
        }
    }

    static func tableLines(_ facts: RecommendedFacts, table: Int) -> [LintTableLine] {
        let source = facts.document.source
        guard let header = facts.document.firstChild(of: table) else { return [] }
        func make(_ node: Int?, _ line: LintLine, from: Int, indent: Int?) -> LintTableLine {
            var start = from, end = line.end
            while start < end, HeadingATX.space(source[start]) { start += 1 }
            while end > start, HeadingATX.space(source[end - 1]) { end -= 1 }
            var pipes: [Int] = []
            for offset in start..<end where source[offset] == 124 && (offset == start || source[offset - 1] != 92) { pipes.append(offset) }
            return LintTableLine(node: node, line: line, indent: indent, start: start, end: end, pipes: pipes)
        }
        let headerStart = facts.document.nodeRange(at: header).lowerBound, headerLine = facts.line(containing: headerStart)
        var result = [make(header, headerLine, from: headerStart, indent: headerStart)]
        if headerLine.next < source.count {
            // The delimiter row has no node: its content is the line's suffix of
            // pipes, colons, hyphens and spaces after any container prefix.
            let line = facts.line(containing: headerLine.next), prefix = source[headerLine.start..<headerStart]
            var from = line.end
            while from > line.start, [UInt8(124), 58, 45, 32, 9].contains(source[from - 1]) { from -= 1 }
            let indent = source[line.start..<line.end].starts(with: prefix) ? line.start + prefix.count : nil
            result.append(make(nil, line, from: indent ?? from, indent: indent))
        }
        var nextRow = facts.document.nextSibling(of: header)
        while let row = nextRow {
            nextRow = facts.document.nextSibling(of: row)
            let start = facts.document.nodeRange(at: row).lowerBound
            result.append(make(row, facts.line(containing: start), from: start, indent: start))
        }
        return result
    }

    private static func scalarRange(_ source: [UInt8], at start: Int) -> SourceRange {
        var end = start + 1
        while end < source.count, source[end] & 0xC0 == 0x80 { end += 1 }
        return SourceRange(start, end)
    }

    private static func lastScalarRange(_ source: [UInt8], before end: Int) -> SourceRange {
        var start = end - 1
        while start > 0, source[start] & 0xC0 == 0x80 { start -= 1 }
        return SourceRange(start, end)
    }

    private func tableDetails(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        var documentEdges: (Bool, Bool)?
        for table in facts.nodes(.table) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let lines = facts.tableLines(table)
            guard let header = lines.first else { continue }
            switch id {
            case .blankLinesAroundTables: try tableBoundaries(facts, lines, setting, &sink)
            case .tablePipeStyle:
                if documentEdges == nil { documentEdges = (header.leading, header.trailing) }
                let style = setting.options.text("style")
                let expected: (Bool, Bool) = switch style {
                case "leading_only": (true, false)
                case "trailing_only": (false, true)
                case "leading_and_trailing": (true, true)
                case "no_leading_or_trailing": (false, false)
                case "per_table": (header.leading, header.trailing)
                default: documentEdges!
                }
                let name = expected.0 ? (expected.1 ? "leading_and_trailing" : "leading_only") : (expected.1 ? "trailing_only" : "no_leading_or_trailing")
                for line in lines where line.end > line.start {
                    if line.leading != expected.0 {
                        try emit(Self.scalarRange(source, at: line.start), setting: setting, sink: &sink, arguments: ["style": .string(name)])
                    }
                    if line.trailing != expected.1 {
                        try emit(Self.lastScalarRange(source, before: line.end), setting: setting, sink: &sink, arguments: ["style": .string(name)])
                    }
                }
            case .tableColumnStyle: try columnStyle(facts, lines, setting, &sink)
            case .hiddenTableCell:
                let expected = header.cells
                for line in lines.dropFirst() where line.node != nil && line.cells > expected && expected > 0 {
                    let first = line.pipes[expected - 1 + (line.leading ? 1 : 0)]
                    try emit(SourceRange(first, line.end), setting: setting, sink: &sink)
                }
            case .tableHeaderFormatting:
                guard let row = header.node else { continue }
                var pending = facts.document.children(of: row).reversed().map { $0 }
                while let index = pending.popLast() {
                    let node = facts.document.nodes[index], children = facts.document.children(of: index)
                    pending.append(contentsOf: children.reversed())
                    guard [NodeKind.emphasis, .strong, .strikethrough].contains(node.kind) else { continue }
                    var fix: (SourceRange, [UInt8], LintFixSafety)?
                    if let first = children.first, let last = children.last {
                        let inner = SourceRange(facts.document.nodeRange(at: first).lowerBound, facts.document.nodeRange(at: last).upperBound)
                        if inner.lowerBound >= node.range.lowerBound, inner.upperBound <= node.range.upperBound, inner != node.range {
                            fix = (node.range, Array(source[inner.lowerBound..<inner.upperBound]), .reviewRequired)
                        }
                    }
                    try emit(node.range, setting: setting, sink: &sink, fix: fix)
                }
            case .tableIndentation:
                for line in lines {
                    guard let indent = line.indent, line.start > indent, line.end > line.start else { continue }
                    let range = SourceRange(indent, line.start)
                    try emit(range, setting: setting, sink: &sink, fix: (range, [], .reviewRequired))
                }
            case .tableSort:
                let column = setting.options.integer("column"), descending = setting.options.text("order") == "descending"
                var previous: String?
                for line in lines.dropFirst() {
                    guard let row = line.node else { continue }
                    let cells = facts.document.children(of: row)
                    let text = cells.count >= column ? Self.trimmed(facts.text(cells[column - 1])) : ""
                    if let previous {
                        let order = Self.compareCells(previous, text)
                        if descending ? order < 0 : order > 0 {
                            try emit(SourceRange(line.start, line.end), setting: setting, sink: &sink,
                                     arguments: ["order": .string(descending ? "descending" : "ascending")])
                        }
                    }
                    previous = text
                }
            default: break
            }
        }
    }

    private func tableBoundaries(_ facts: RecommendedFacts, _ lines: [LintTableLine], _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let first = lines[0], last = lines[lines.count - 1]
        func quiet(_ line: LintLine) -> Bool {
            if LintListFacts.blank(facts, line) { return true }
            // Front matter and whole-line HTML comments are not visible content.
            for index in facts.nodes(NodeKind("frontmatter.block")) + facts.nodes(.htmlBlock) {
                let node = facts.document.nodes[index]
                guard node.range.lowerBound <= line.start, line.start < node.range.upperBound else { continue }
                if node.kind == .htmlBlock {
                    guard case .htmlBlock(let block) = node.data, block.kind == .comment,
                          Array(Self.trimmed(block.literal).utf8).reversed().starts(with: Array("-->".utf8).reversed()) else { return false }
                }
                return true
            }
            return false
        }
        func insertion(_ line: LintLine, rowStart: Int, terminator: ArraySlice<UInt8>) -> [UInt8]? {
            var prefix = Array(source[line.start..<rowStart])
            guard prefix.allSatisfy({ HeadingATX.space($0) || $0 == 62 }) else { return nil }
            while let byte = prefix.last, HeadingATX.space(byte) { prefix.removeLast() }
            return prefix + (terminator.isEmpty ? [10] : Array(terminator))
        }
        if first.line.start > 0 {
            let before = facts.line(containing: first.line.start - 1)
            if !quiet(before) {
                let text = insertion(first.line, rowStart: first.indent ?? first.start, terminator: source[before.end..<before.next])
                try emit(SourceRange(first.start, first.end), setting: setting, sink: &sink,
                         fix: text.map { (SourceRange(first.line.start, first.line.start), $0, .reviewRequired) })
            }
        }
        if last.line.next < source.count {
            let after = facts.line(containing: last.line.next)
            if !quiet(after) {
                let text = insertion(last.line, rowStart: last.indent ?? last.start, terminator: source[last.line.end..<last.line.next])
                try emit(SourceRange(last.start, last.end), setting: setting, sink: &sink,
                         fix: text.map { (SourceRange(last.line.next, last.line.next), $0, .reviewRequired) })
            }
        }
    }

    private struct ColumnIssue {
        let pipe: Int
        let edit: (SourceRange, [UInt8])?
    }

    private func columnStyle(_ facts: RecommendedFacts, _ lines: [LintTableLine], _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let headerColumns = Set(Self.displayColumns(source, lines[0]))
        // A pipe is aligned when it shares a header pipe's column. Once as many
        // pipes as the header has are aligned, the rest of the row lies beyond
        // the table's right edge, where GFM drops surplus cells.
        func misaligned(_ line: LintTableLine) -> [ColumnIssue] {
            var issues: [ColumnIssue] = [], aligned = 0
            for (pipe, column) in zip(line.pipes, Self.displayColumns(source, line)) where aligned < headerColumns.count {
                if headerColumns.contains(column) { aligned += 1 } else { issues.append(ColumnIssue(pipe: pipe, edit: nil)) }
            }
            return issues
        }
        func padding(_ tight: Bool) -> [ColumnIssue] {
            var issues: [ColumnIssue] = []
            for line in lines {
                for pipe in line.pipes {
                    if pipe > line.start {
                        var run = pipe
                        while run > line.start, HeadingATX.space(source[run - 1]) { run -= 1 }
                        let gap = SourceRange(run, pipe)
                        if tight && !gap.isEmpty {
                            // Removing the gap after a backslash would escape the pipe.
                            issues.append(ColumnIssue(pipe: pipe, edit: source[run - 1] == 92 ? nil : (gap, [])))
                        } else if !tight && gap.count != 1 { issues.append(ColumnIssue(pipe: pipe, edit: (gap, [32]))) }
                    }
                    if pipe < line.end - 1 {
                        var run = pipe + 1
                        while run < line.end, HeadingATX.space(source[run]) { run += 1 }
                        let gap = SourceRange(pipe + 1, run)
                        if tight && !gap.isEmpty { issues.append(ColumnIssue(pipe: pipe, edit: (gap, []))) }
                        else if !tight && gap.count != 1 { issues.append(ColumnIssue(pipe: pipe, edit: (gap, [32]))) }
                    }
                }
            }
            return issues
        }
        let candidates: [(String, [ColumnIssue])] = [("aligned", lines.dropFirst().flatMap(misaligned)), ("compact", padding(false)), ("tight", padding(true))]
        let requested = setting.options.text("style")
        let chosen = requested == "any"
            ? candidates.first { $0.1.isEmpty } ?? candidates.min { $0.1.count < $1.1.count }!
            : candidates.first { $0.0 == requested }!
        var issues = chosen.1.map { ($0, chosen.0) }
        if setting.options.flag("aligned_delimiter"), chosen.0 != "aligned", lines.count > 1, lines[1].node == nil {
            issues += misaligned(lines[1]).map { ($0, "aligned_delimiter") }
        }
        for (issue, style) in issues {
            try emit(SourceRange(issue.pipe, issue.pipe + 1), setting: setting, sink: &sink, arguments: ["style": .string(style)],
                     fix: issue.edit.map { ($0.0, $0.1, .safe) })
        }
    }

    private func orphanedRows(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        for paragraph in facts.nodes(.paragraph) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[paragraph]
            for segment in node.sourceSegments.isEmpty ? [node.range] : node.sourceSegments {
                var at = segment.lowerBound
                while at < segment.upperBound {
                    let line = facts.line(containing: at)
                    var start = max(at, line.start), end = min(line.end, segment.upperBound)
                    while start < end, HeadingATX.space(source[start]) { start += 1 }
                    while end > start, HeadingATX.space(source[end - 1]) { end -= 1 }
                    if end - start >= 2, source[start] == 124, source[end - 1] == 124, source[end - 2] != 92 {
                        try emit(SourceRange(start, end), setting: setting, sink: &sink)
                    }
                    at = line.next
                }
            }
        }
    }

    static func trimmed(_ text: String) -> String {
        let scalars = text.unicodeScalars
        guard let first = scalars.firstIndex(where: { !$0.properties.isWhitespace }),
              let last = scalars.lastIndex(where: { !$0.properties.isWhitespace }) else { return "" }
        return String(scalars[first...last])
    }

    /// Negative, zero or positive as `left` sorts before, with or after `right`.
    static func compareCells(_ left: String, _ right: String) -> Int {
        func number(_ text: String) -> Double? {
            var digits = 0, points = 0
            for (index, byte) in text.utf8.enumerated() {
                if (48...57).contains(byte) { digits += 1 }
                else if byte == 46 { points += 1 }
                else if !(index == 0 && (byte == 45 || byte == 43)) { return nil }
            }
            return digits > 0 && points <= 1 ? Double(text) : nil
        }
        if let a = number(left), let b = number(right) { return a < b ? -1 : a > b ? 1 : 0 }
        let a = left.lowercased().unicodeScalars.map(\.value), b = right.lowercased().unicodeScalars.map(\.value)
        return a == b ? 0 : a.lexicographicallyPrecedes(b) ? -1 : 1
    }

    /// The display column of each of the line's pipes, counted from the start
    /// of the physical line in one pass. Malformed UTF-8 bytes count one column.
    static func displayColumns(_ source: [UInt8], _ line: LintTableLine) -> [Int] {
        var result: [Int] = [], column = 0, at = line.line.start
        result.reserveCapacity(line.pipes.count)
        for pipe in line.pipes {
            // Pipe offsets already delimit disjoint source slices. Segment valid
            // UTF-8 by Character so joined emoji do not accumulate scalar widths.
            // Keep the byte-wise fallback for malformed source, where replacement
            // characters would otherwise lose the original byte coordinates.
            if source[at..<pipe].allSatisfy({ $0 < 128 }) {
                for byte in source[at..<pipe] where byte >= 32 && byte < 127 { column += 1 }
                at = pipe
            } else if let text = String(validating: source[at..<pipe], as: UTF8.self) {
                for character in text { column += clusterDisplayWidth(character) }
                at = pipe
            } else {
                while at < pipe {
                    var iterator = source[at..<pipe].makeIterator(), decoder = UTF8()
                    if case .scalarValue(let scalar) = decoder.decode(&iterator) {
                        column += displayWidth(scalar); at += UTF8.width(scalar)
                    } else { column += 1; at += 1 }
                }
            }
            result.append(column)
        }
        return result
    }

    /// Native emoji presentation profile over one extended grapheme cluster.
    /// Valid emoji joins, keycaps and presentation selectors occupy two columns;
    /// skin-tone modifiers do not add width to a modifier base. Other clusters
    /// retain their scalar widths, including spacing vowel signs.
    static func tableSourceDisplayWidth(_ text: String) -> Int {
        text.reduce(0) { $0 + clusterDisplayWidth($1) }
    }

    private static func clusterDisplayWidth(_ character: Character) -> Int {
        var width = 0, modifiers = 0
        var emoji = false, modifierBase = false, joined = false, presentation = false, keycap = false, keycapBase = false
        for scalar in character.unicodeScalars {
            let columns = displayWidth(scalar), value = scalar.value
            width += columns
            if scalar.properties.isEmojiModifier { modifiers += columns }
            modifierBase = modifierBase || scalar.properties.isEmojiModifierBase
            // Digits, # and * become emoji only with a keycap enclosing mark.
            emoji = emoji || (scalar.properties.isEmoji && value != 35 && value != 42 && !(48...57).contains(value))
            joined = joined || value == 0x200D
            presentation = presentation || value == 0xFE0F
            keycap = keycap || value == 0x20E3
            keycapBase = keycapBase || value == 35 || value == 42 || (48...57).contains(value)
        }
        if (emoji && (joined || presentation)) || (keycap && keycapBase) { return 2 }
        return modifierBase ? width - modifiers : width
    }

    /// Display columns of a scalar in a monospaced editor: East Asian Wide and
    /// Fullwidth characters and default emoji presentation take two columns;
    /// control characters such as tabs, nonspacing/enclosing marks, variation
    /// selectors and the selected invisible format controls take none.
    static func displayWidth(_ scalar: Unicode.Scalar) -> Int {
        let value = scalar.value
        if value < 0x20 || (0x7F...0x9F).contains(value) { return 0 }
        if value < 0x300 { return 1 }
        switch scalar.properties.generalCategory {
        case .nonspacingMark, .enclosingMark: return 0
        default: break
        }
        if zeroWidth.contains(where: { $0.contains(value) }) { return 0 }
        return wide.contains(where: { $0.contains(value) }) ? 2 : 1
    }

    private static let zeroWidth: [ClosedRange<UInt32>] = [
        0x0300...0x036F, 0x0483...0x0489, 0x0591...0x05BD, 0x0610...0x061A, 0x064B...0x065F, 0x1AB0...0x1AFF, 0x1DC0...0x1DFF,
        0x200B...0x200F, 0x2028...0x202E, 0x2060...0x2064, 0x20D0...0x20FF, 0xFE00...0xFE0F, 0xFE20...0xFE2F, 0xFEFF...0xFEFF,
        0xE0000...0xE0FFF,
    ]

    private static let wide: [ClosedRange<UInt32>] = [
        0x1100...0x115F, 0x231A...0x231B, 0x2329...0x232A, 0x23E9...0x23EC, 0x23F0...0x23F0, 0x23F3...0x23F3, 0x25FD...0x25FE,
        0x2614...0x2615, 0x2648...0x2653, 0x267F...0x267F, 0x2693...0x2693, 0x26A1...0x26A1, 0x26AA...0x26AB, 0x26BD...0x26BE,
        0x26C4...0x26C5, 0x26CE...0x26CE, 0x26D4...0x26D4, 0x26EA...0x26EA, 0x26F2...0x26F3, 0x26F5...0x26F5, 0x26FA...0x26FA,
        0x26FD...0x26FD, 0x2705...0x2705, 0x270A...0x270B, 0x2728...0x2728, 0x274C...0x274C, 0x274E...0x274E, 0x2753...0x2755,
        0x2757...0x2757, 0x2795...0x2797, 0x27B0...0x27B0, 0x27BF...0x27BF, 0x2B1B...0x2B1C, 0x2B50...0x2B50, 0x2B55...0x2B55,
        0x2E80...0x303E, 0x3041...0x33FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xA000...0xA4CF, 0xA960...0xA97F, 0xAC00...0xD7A3,
        0xF900...0xFAFF, 0xFE10...0xFE19, 0xFE30...0xFE6F, 0xFF00...0xFF60, 0xFFE0...0xFFE6, 0x16FE0...0x16FE4, 0x17000...0x18CFF,
        0x1B000...0x1B2FF, 0x1F004...0x1F004, 0x1F0CF...0x1F0CF, 0x1F18E...0x1F18E, 0x1F191...0x1F19A, 0x1F200...0x1F202,
        0x1F210...0x1F23B, 0x1F240...0x1F248, 0x1F250...0x1F251, 0x1F260...0x1F265, 0x1F300...0x1F320, 0x1F32D...0x1F335,
        0x1F337...0x1F37C, 0x1F37E...0x1F393, 0x1F3A0...0x1F3CA, 0x1F3CF...0x1F3D3, 0x1F3E0...0x1F3F0, 0x1F3F4...0x1F3F4,
        0x1F3F8...0x1F43E, 0x1F440...0x1F440, 0x1F442...0x1F4FC, 0x1F4FF...0x1F53D, 0x1F54B...0x1F54E, 0x1F550...0x1F567,
        0x1F57A...0x1F57A, 0x1F595...0x1F596, 0x1F5A4...0x1F5A4, 0x1F5FB...0x1F64F, 0x1F680...0x1F6C5, 0x1F6CC...0x1F6CC,
        0x1F6D0...0x1F6D2, 0x1F6D5...0x1F6D7, 0x1F6DC...0x1F6DF, 0x1F6EB...0x1F6EC, 0x1F6F4...0x1F6FC, 0x1F7E0...0x1F7EB,
        0x1F7F0...0x1F7F0, 0x1F90C...0x1F93A, 0x1F93C...0x1F945, 0x1F947...0x1F9FF, 0x1FA70...0x1FAFF, 0x20000...0x2FFFD,
        0x30000...0x3FFFD,
    ]
}

/// Package-only reuse of the established table-lint display-column policy.
package enum MarkdownTableDisplayWidth {
    package static func measure(_ text: String) -> Int {
        RecommendedRule.tableSourceDisplayWidth(text)
    }
}
