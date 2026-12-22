import SetzerSyntax

extension LintRuleID {
    public static let unorderedListMarker = Self("gmsetzer.lint.unordered-list-marker")!
    public static let listIndentConsistency = Self("gmsetzer.lint.list-indent-consistency")!
    public static let unorderedListIndent = Self("gmsetzer.lint.unordered-list-indent")!
    public static let orderedListPrefix = Self("gmsetzer.lint.ordered-list-prefix")!
    public static let listMarkerSpace = Self("gmsetzer.lint.list-marker-space")!
    public static let blankLinesAroundLists = Self("gmsetzer.lint.blank-lines-around-lists")!
    public static let checkboxCharacter = Self("gmsetzer.lint.checkbox-character")!
    public static let checkboxContentIndent = Self("gmsetzer.lint.checkbox-content-indent")!
    public static let duplicateListMarkers = Self("gmsetzer.lint.duplicate-list-markers")!
    public static let emptyListItem = Self("gmsetzer.lint.empty-list-item")!
    public static let listContentIndent = Self("gmsetzer.lint.list-content-indent")!
    public static let listItemSpacing = Self("gmsetzer.lint.list-item-spacing")!
    public static let nonMarkdownBullet = Self("gmsetzer.lint.non-markdown-bullet")!
    public static let orderedListDelimiter = Self("gmsetzer.lint.ordered-list-delimiter")!
    public static let topLevelListIndent = Self("gmsetzer.lint.top-level-list-indent")!
}

/// WP14: opt-in source-style checks over parsed lists and their original bytes.
extension RecommendedRule {
    static let lists: [any LintRule] = [
        Self(id: .unorderedListMarker, name: ("Unordered list marker", "Aufzählungszeichen"),
             explanation: ("Use one bullet marker throughout, or a distinct consistent marker at each nesting depth with sublist style.",
                           "Verwendet durchgehend ein Aufzählungszeichen oder mit sublist einen eigenen einheitlichen Marker je Verschachtelungsebene."),
             finding: ("Expected list marker {expected}; found {actual}.", "Listenmarker {expected} erwartet; {actual} gefunden."),
             category: .consistency, tags: ["bullet", "ul"], foreign: ("MD004", "ul-style"),
             options: [("style", .choice(["consistent", "asterisk", "plus", "dash", "sublist"]), .string("consistent"),
                        "Bullet style; consistent follows the first bullet.", "Aufzählungsstil; consistent folgt dem ersten Aufzählungszeichen.")], fixes: .reviewRequired),
        Self(id: .listIndentConsistency, name: ("List indentation consistency", "Einheitliche Listeneinrückung"),
             explanation: ("Sibling items align their markers on the left; ordered markers may instead align on the right. Tabs use four-column stops.",
                           "Geschwisterelemente richten ihre Marker links aus; nummerierte Marker dürfen rechts ausgerichtet sein. Tabstopps liegen alle vier Spalten."),
             finding: ("Inconsistent indentation of sibling list items.", "Uneinheitliche Einrückung von Listenelementen derselben Ebene."),
             category: .consistency, tags: ["bullet", "indentation", "ul"], foreign: ("MD005", "list-indent")),
        Self(id: .unorderedListIndent, name: ("Unordered list indentation", "Einrückung von Aufzählungen"),
             explanation: ("Bullet lists use the configured indentation per level, except below ordered lists. Tabs use four-column stops; quote prefixes do not count.",
                           "Aufzählungen verwenden die eingestellte Einrückung je Ebene, außer unter nummerierten Listen. Tabstopps liegen alle vier Spalten; Zitatpräfixe zählen nicht mit."),
             finding: ("Expected indentation {expected}; found {actual}.", "Einrückung {expected} erwartet; {actual} gefunden."),
             category: .whitespace, tags: ["bullet", "indentation", "ul"], foreign: ("MD007", "ul-indent"),
             options: [("indent", .integer(in: 1...Int.max), .integer(2), "Columns per nested bullet level.", "Spalten je verschachtelter Aufzählungsebene."),
                       ("start_indented", .boolean, .boolean(false), "Indent the outermost bullet list too.", "Auch die äußerste Aufzählung einrücken."),
                       ("start_indent", .integer(in: 1...Int.max), .integer(2), "Columns for the outermost indented level.", "Spalten für die äußerste eingerückte Ebene.")]),
        Self(id: .orderedListPrefix, name: ("Ordered list numbering", "Listennummerierung"),
             explanation: ("Use ones, zeroes or sequential numbers starting at one (or zero when the first marker is zero). one_or_ordered infers the style from the second marker.",
                           "Verwendet Einsen, Nullen oder fortlaufende Zahlen ab eins (oder null, wenn der erste Marker null ist). one_or_ordered leitet den Stil vom zweiten Marker ab."),
             finding: ("Expected list number {expected}; found {actual}.", "Listennummer {expected} erwartet; {actual} gefunden."),
             category: .consistency, tags: ["ol"], foreign: ("MD029", "ol-prefix"),
             options: [("style", .choice(["one", "ordered", "one_or_ordered", "zero"]), .string("one_or_ordered"),
                        "Numbering style: one, ordered, one_or_ordered or zero.", "Nummerierungsstil: one, ordered, one_or_ordered oder zero.")], fixes: .reviewRequired),
        Self(id: .listMarkerSpace, name: ("Spaces after list markers", "Leerzeichen nach Listenmarkern"),
             explanation: ("Require a configured gap after each nonempty marker. Loose lists and lists with any multiline item use the multi setting throughout. Tabs use four-column stops.",
                           "Verlangt einen eingestellten Abstand nach jedem nichtleeren Marker. Lockere Listen und Listen mit mehrzeiligen Elementen verwenden durchgehend multi. Tabstopps liegen alle vier Spalten."),
             finding: ("Expected {expected} columns after the list marker; found {actual}.", "{expected} Spalten nach dem Listenmarker erwartet; {actual} gefunden."),
             category: .whitespace, tags: ["ol", "ul", "whitespace"], foreign: ("MD030", "list-marker-space"),
             options: ["ul_single", "ol_single", "ul_multi", "ol_multi"].map { name in
                 (name, .integer(in: 1...Int.max), .integer(1), "Gap for \(name) list items, in columns.", "Abstand für \(name)-Listenelemente in Spalten.")
             }, fixes: .reviewRequired),
        Self(id: .blankLinesAroundLists, name: ("Blank lines around lists", "Leerzeilen um Listen"),
             explanation: ("Outermost lists need blank lines on both sides, except at document boundaries or selected front matter. Nested lists and lazy continuation remain part of their containing list.",
                           "Äußerste Listen benötigen beidseitig Leerzeilen, außer an Dokumentgrenzen oder ausgewähltem Front Matter. Verschachtelte Listen und uneingerückte Fortsetzungen gehören zur umgebenden Liste."),
             finding: ("Missing blank line at the list boundary.", "Leerzeile an der Listengrenze fehlt."),
             category: .whitespace, tags: ["blank_lines", "bullet", "ol", "ul"], foreign: ("MD032", "blanks-around-lists")),
        Self(id: .checkboxCharacter, name: ("Task checkbox character", "Zeichen im Aufgabenfeld"),
             explanation: ("Checked list boxes use lowercase x, uppercase X or the first checked box's case. Unchecked boxes are unchanged; only literal boxes at item starts count.",
                           "Erledigte Aufgaben verwenden kleines x, großes X oder die Schreibweise des ersten erledigten Feldes. Leere Felder bleiben unverändert; nur wörtliche Felder am Elementanfang zählen."),
             finding: ("Expected checkbox character {expected}; found {actual}.", "Aufgabenzeichen {expected} erwartet; {actual} gefunden."),
             category: .consistency, tags: ["task", "ul", "ol"],
             options: [("style", .choice(["consistent", "lowercase", "uppercase"]), .string("consistent"), "Case of checked boxes.", "Schreibweise erledigter Aufgaben.")], fixes: .reviewRequired),
        Self(id: .checkboxContentIndent, name: ("Task checkbox content spacing", "Abstand nach Aufgabenfeldern"),
             explanation: ("Use the configured number of whitespace columns after literal task checkboxes; empty boxes without following content are exempt.",
                           "Verwendet die eingestellte Zahl Leerraumspalten nach wörtlichen Aufgabenfeldern; leere Felder ohne folgenden Inhalt sind ausgenommen."),
             finding: ("Expected {expected} columns after the checkbox; found {actual}.", "{expected} Spalten nach dem Aufgabenfeld erwartet; {actual} gefunden."),
             category: .whitespace, tags: ["task", "whitespace"],
             options: [("spaces", .integer(in: 1...Int.max), .integer(1), "Gap after a checkbox in columns.", "Abstand nach einem Aufgabenfeld in Spalten.")], fixes: .reviewRequired),
        Self(id: .duplicateListMarkers, name: ("Repeated list markers", "Wiederholte Listenmarker"),
             explanation: ("Flag a nested list beginning on its parent's marker line, or a repeated literal checkbox. Such nesting can be intentional; corrections need review.",
                           "Meldet eine verschachtelte Liste auf der Markerzeile ihres Elternelements oder ein wiederholtes wörtliches Aufgabenfeld. Diese Verschachtelung kann beabsichtigt sein; Korrekturen müssen geprüft werden."),
             finding: ("Repeated list or checkbox marker on the same item line.", "Wiederholter Listenmarker oder wiederholtes Aufgabenfeld auf derselben Elementzeile."),
             category: .structure, tags: ["bullet", "task"], fixes: .reviewRequired),
        Self(id: .emptyListItem, name: ("Empty list item", "Leeres Listenelement"),
             explanation: ("Flag items without a block or containing only an empty literal task checkbox. Items with nested lists, code or definitions are not empty.",
                           "Meldet Elemente ohne Block oder nur mit einem leeren wörtlichen Aufgabenfeld. Elemente mit Unterlisten, Code oder Definitionen sind nicht leer."),
             finding: ("List item has no content.", "Listenelement hat keinen Inhalt."), category: .structure, tags: ["bullet", "task"]),
        Self(id: .listContentIndent, name: ("List content indentation", "Einrückung des Listeninhalts"),
             explanation: ("Direct paragraph continuation lines align with the item's content column. Code, nested blocks and checkbox padding are excluded; allow_lazy permits under-indented continuations.",
                           "Fortsetzungszeilen direkter Absätze richten sich an der Inhaltsspalte des Elements aus. Code, verschachtelte Blöcke und Aufgabenfeldabstände sind ausgenommen; allow_lazy erlaubt weniger eingerückte Fortsetzungen."),
             finding: ("Expected content column {expected}; found {actual}.", "Inhaltsspalte {expected} erwartet; {actual} gefunden."),
             category: .whitespace, tags: ["indentation", "ul", "ol"],
             options: [("allow_lazy", .boolean, .boolean(true), "Allow legal lazy paragraph continuation with less indentation.", "Erlaubte uneingerückte Absatzfortsetzungen zulassen.")]),
        Self(id: .listItemSpacing, name: ("List item spacing", "Abstand zwischen Listenelementen"),
             explanation: ("Sibling items use consistent, compact or spaced separation. consistent follows the first gap in each list; spaced requires at least one blank line.",
                           "Geschwisterelemente verwenden einheitlichen, kompakten oder lockeren Abstand. consistent folgt dem ersten Abstand jeder Liste; spaced verlangt mindestens eine Leerzeile."),
             finding: ("Inconsistent blank lines between list items.", "Uneinheitliche Leerzeilen zwischen Listenelementen."), category: .consistency, tags: ["blank_lines", "ul", "ol"],
             options: [("style", .choice(["consistent", "compact", "spaced"]), .string("consistent"), "Separation style between sibling items.", "Abstandsstil zwischen Geschwisterelementen.")]),
        Self(id: .nonMarkdownBullet, name: ("Non-Markdown bullet", "Aufzählung ohne Markdown-Marker"),
             explanation: ("Flag literal •, ‣, ◦ and ⁃ at paragraph line starts followed by whitespace. Code, HTML, escaped symbols and opaque extensions are excluded.",
                           "Meldet wörtliches •, ‣, ◦ und ⁃ am Absatzzeilenanfang mit folgendem Leerraum. Code, HTML, maskierte Symbole und undurchsichtige Erweiterungen sind ausgenommen."),
             finding: ("This bullet symbol is not a Markdown list marker.", "Dieses Aufzählungszeichen ist kein Markdown-Listenmarker."), category: .structure, tags: ["bullet"], fixes: .reviewRequired),
        Self(id: .orderedListDelimiter, name: ("Ordered list delimiter", "Trennzeichen nummerierter Listen"),
             explanation: ("Ordered lists use dots, parentheses or the delimiter of the first ordered list.",
                           "Nummerierte Listen verwenden Punkte, Klammern oder das Trennzeichen der ersten nummerierten Liste."),
             finding: ("Expected ordered delimiter {expected}; found {actual}.", "Nummeriertes Trennzeichen {expected} erwartet; {actual} gefunden."), category: .consistency, tags: ["ol"],
             options: [("style", .choice(["consistent", "dot", "parenthesis"]), .string("consistent"), "Delimiter style for ordered lists.", "Trennzeichenstil nummerierter Listen.")], fixes: .reviewRequired),
        Self(id: .topLevelListIndent, name: ("Outermost list indentation", "Einrückung äußerster Listen"),
             explanation: ("Outermost list markers have no extra indentation after enclosing quote prefixes. Nested lists are exempt.",
                           "Äußerste Listenmarker haben nach umgebenden Zitatpräfixen keine zusätzliche Einrückung. Unterlisten sind ausgenommen."),
             finding: ("Outermost list marker is indented.", "Äußerster Listenmarker ist eingerückt."), category: .whitespace, tags: ["indentation", "ul", "ol"]),
    ]

    private static let listRuleIDs = Set(lists.map { $0.descriptor.id })

    func lists(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard Self.listRuleIDs.contains(id) else { return }
        if id == .nonMarkdownBullet { try nonMarkdownBullets(facts, setting, &sink); return }
        // Definition-prefix projections do not retain their per-line column
        // origin. Do not compare raw physical columns as if they were list
        // indentation, or treat a definition marker as surrounding prose.
        if setting.profile != .markdownlint, [.listIndentConsistency, .unorderedListIndent, .listContentIndent, .topLevelListIndent, .blankLinesAroundLists].contains(id),
           facts.lists.groups.contains(where: \.inFootnote) {
            throw LintUnsupportedSyntax(.footnoteListProjection)
        }
        let source = facts.document.source
        var firstBullet: UInt8?, depthBullets: [Int: UInt8] = [:], firstDelimiter: UInt8?, firstCheck: UInt8?
        if id == .checkboxCharacter {
            // Nested items can precede a later outer sibling in the source.
            // Grouping by list must not let that sibling establish the case.
            for item in facts.lists.groups.flatMap(\.items).sorted(by: { $0.marker.lowerBound < $1.marker.lowerBound }) {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                try checkboxAndEmpty(facts, item, setting, &sink, firstCheck: &firstCheck)
            }
            return
        }
        for group in facts.lists.groups {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            guard let first = group.items.first else { continue }
            if id == .blankLinesAroundLists { try listBoundaries(facts, group, setting, &sink); continue }
            if id == .listItemSpacing { try itemSpacing(facts, group, setting, &sink); continue }
            func column(_ item: LintListItem) -> Int {
                guard setting.profile == .markdownlint else { return item.column }
                let raw = LintListFacts.column(source, line: item.line, to: item.marker.lowerBound, expandingTabs: false)
                guard id == .unorderedListIndent && group.inFootnote else { return raw }
                var ancestor = facts.parents[item.node]
                while ancestor > 0 {
                    let node = facts.document.nodes[ancestor]
                    if node.kind == NodeKind("footnotes.definition"),
                       facts.line(containing: node.range.lowerBound).start != item.line.start {
                        // The selected footnote grammar consumes four columns
                        // on continuation lines. The foreign profile measures
                        // the remaining indentation in source characters.
                        var at = item.line.start, width = 0
                        while at < item.marker.lowerBound, HeadingATX.space(source[at]), width < 4 {
                            width += source[at] == 9 ? 4 - width % 4 : 1
                            at += 1
                        }
                        return raw - (at - item.line.start)
                    }
                    ancestor = facts.parents[ancestor]
                }
                return raw
            }
            let left = column(first), right = column(first) + first.marker.count
            // Choose one alignment for the entire ordered list once its
            // markers first differ in width or indentation.
            let alignmentItem = group.items.dropFirst().first { column($0) != left || $0.marker.count != first.marker.count }
            let rightAligned = first.ordered && alignmentItem.map { column($0) != left && column($0) + $0.marker.count == right } == true
            let style = setting.options.text("style")
            // Infer from the second marker: a repeated one selects ones;
            // zero starts an ordered sequence unless zero style is explicit.
            let ones = style == "one" || (style == "one_or_ordered" && first.number != 0 && group.items.dropFirst().first?.number == 1)
            for (position, item) in group.items.enumerated() {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                switch id {
                case .unorderedListMarker where !item.ordered:
                    let actual = source[item.marker.lowerBound]
                    if firstBullet == nil { firstBullet = actual }
                    let expected: UInt8
                    switch style {
                    case "asterisk": expected = 42
                    case "plus": expected = 43
                    case "dash": expected = 45
                    case "sublist":
                        if let known = depthBullets[group.depth] { expected = known }
                        else {
                            let parent = depthBullets[group.depth - 1]
                            // If equal to the parent, choose the next bullet
                            // in the stable *, -, + cycle, without adopting the violation.
                            expected = parent == actual ? (actual == 42 ? 45 : actual == 45 ? 43 : 42) : actual
                            depthBullets[group.depth] = expected
                        }
                    default: expected = firstBullet!
                    }
                    if actual != expected { try markerChange(item.marker, [expected], setting, &sink) }
                case .listIndentConsistency:
                    if rightAligned ? column(item) + item.marker.count != right : column(item) != left {
                        try emit(Self.indentFinding(source, item), setting: setting, sink: &sink)
                    }
                case .unorderedListIndent where !item.ordered && group.allBulletAncestors:
                    let initial = setting.options.flag("start_indented") ? setting.options.integer("start_indent") : 0
                    let (nested, overflow) = group.depth.multipliedReportingOverflow(by: setting.options.integer("indent"))
                    let (sum, added) = nested.addingReportingOverflow(initial)
                    let expected = overflow || added ? Int.max : sum
                    if column(item) != expected {
                        try emit(Self.indentFinding(source, item), setting: setting, sink: &sink,
                                 arguments: ["expected": .integer(expected), "actual": .integer(column(item))])
                    }
                case .orderedListPrefix where item.ordered:
                    let expected = style == "zero" ? 0 : ones ? 1 : position + (first.number == 0 ? 0 : 1)
                    if item.number != expected {
                        let digits = SourceRange(item.marker.lowerBound, item.marker.upperBound - 1)
                        let replacement = String(expected)
                        // Preserve zero padding; source markers are at most nine digits.
                        let padded = String(repeating: "0", count: max(0, digits.count - replacement.utf8.count)) + replacement
                        try emit(SourceRange(item.marker.lowerBound, min(item.line.end, item.marker.upperBound + 1)), setting: setting, sink: &sink,
                                 arguments: ["expected": .integer(expected), "actual": .integer(item.number!)],
                                 fix: (digits, Array(padded.utf8), .reviewRequired))
                    }
                case .listMarkerSpace:
                    if item.gap.upperBound < item.line.end {
                        let option = (item.ordered ? "ol" : "ul") + (group.multiline ? "_multi" : "_single")
                        let expected = setting.options.integer(option)
                        let actual = setting.profile == .markdownlint ? item.gap.count
                            : LintListFacts.column(source, line: item.line, to: item.gap.upperBound) - item.column - item.marker.count
                        if actual != expected {
                            try emit(SourceRange(item.marker.lowerBound, item.gap.upperBound), setting: setting, sink: &sink,
                                     arguments: ["expected": .integer(expected), "actual": .integer(actual)],
                                     fix: expected <= 4096 ? (item.gap, Array(repeating: 32, count: expected), .reviewRequired) : nil)
                        }
                    }
                case .orderedListDelimiter where item.ordered:
                    let actual = source[item.marker.upperBound - 1]
                    if firstDelimiter == nil { firstDelimiter = actual }
                    let expected: UInt8 = style == "dot" ? 46 : style == "parenthesis" ? 41 : firstDelimiter!
                    if actual != expected { try markerChange(SourceRange(item.marker.upperBound - 1, item.marker.upperBound), [expected], setting, &sink) }
                case .topLevelListIndent where !group.nested && item.column > 0:
                    try emit(Self.indentFinding(source, item), setting: setting, sink: &sink)
                case .checkboxCharacter, .checkboxContentIndent, .duplicateListMarkers, .emptyListItem:
                    try checkboxAndEmpty(facts, item, setting, &sink, firstCheck: &firstCheck)
                case .listContentIndent: try contentIndent(facts, item, setting, &sink)
                default: break
                }
            }
        }
    }

    private static func indentFinding(_ source: [UInt8], _ item: LintListItem) -> SourceRange {
        let start = item.line.start == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : item.line.start
        return SourceRange(start, min(item.line.end, item.marker.upperBound + 1))
    }

    private func markerChange(_ range: SourceRange, _ replacement: [UInt8], _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        try emit(range, setting: setting, sink: &sink,
                 arguments: ["expected": .string(String(decoding: replacement, as: UTF8.self)),
                             "actual": .string(String(decoding: sink.source[range.lowerBound..<range.upperBound], as: UTF8.self))],
                 fix: (range, replacement, .reviewRequired))
    }

    private static func checkbox(_ source: [UInt8], at start: Int, end: Int) -> SourceRange? {
        guard start + 3 <= end, source[start] == 91, source[start + 2] == 93,
              [UInt8(32), 120, 88].contains(source[start + 1]),
              start + 3 == end || HeadingATX.space(source[start + 3]) else { return nil }
        return SourceRange(start, start + 3)
    }

    private func checkboxAndEmpty(_ facts: RecommendedFacts, _ item: LintListItem, _ setting: LintEffectiveRule,
                                  _ sink: inout LintSink, firstCheck: inout UInt8?) throws {
        let source = facts.document.source, firstChild = facts.document.firstChild(of: item.node)
        // A wide marker gap can start indented code instead of task text.
        let box = firstChild.flatMap { first in
            facts.document.nodeKind(at: first) == .paragraph
                ? Self.checkbox(source, at: item.gap.upperBound, end: item.line.end) : nil
        }
        if id == .emptyListItem {
            let onlyBox: Bool
            if let box, let first = firstChild {
                onlyBox = source[box.upperBound..<item.line.end].allSatisfy(HeadingATX.space)
                    && facts.document.nextSibling(of: first) == nil
                    && facts.document.nodeKind(at: first) == .paragraph
                    && facts.document.nodeRange(at: first).upperBound <= item.line.next
            } else { onlyBox = false }
            if firstChild == nil || onlyBox { try emit(item.marker, setting: setting, sink: &sink) }
            return
        }
        if id == .duplicateListMarkers {
            if let nested = firstChild, facts.document.nodeKind(at: nested) == .list,
               facts.line(containing: facts.document.nodeRange(at: nested).lowerBound).start == item.line.start,
               let inner = facts.document.firstChild(of: nested) {
                let from = facts.document.nodeRange(at: inner).lowerBound
                var end = from
                while end < item.line.end, !HeadingATX.space(source[end]) { end += 1 }
                while end < item.line.end, HeadingATX.space(source[end]) { end += 1 }
                try emit(SourceRange(from, end), setting: setting, sink: &sink, fix: (SourceRange(from, end), [], .reviewRequired))
            }
            if let box {
                var next = box.upperBound
                while next < item.line.end, HeadingATX.space(source[next]) { next += 1 }
                if let repeated = Self.checkbox(source, at: next, end: item.line.end) {
                    var end = repeated.upperBound
                    while end < item.line.end, HeadingATX.space(source[end]) { end += 1 }
                    try emit(repeated, setting: setting, sink: &sink, fix: (SourceRange(next, end), [], .reviewRequired))
                }
            }
            return
        }
        guard let box else { return }
        if id == .checkboxCharacter {
            let actual = source[box.lowerBound + 1]
            guard actual != 32 else { return }
            if firstCheck == nil { firstCheck = actual }
            let style = setting.options.text("style")
            let expected: UInt8 = style == "lowercase" ? 120 : style == "uppercase" ? 88 : firstCheck!
            if actual != expected { try markerChange(SourceRange(box.lowerBound + 1, box.lowerBound + 2), [expected], setting, &sink) }
        } else {
            var end = box.upperBound
            while end < item.line.end, HeadingATX.space(source[end]) { end += 1 }
            guard end < item.line.end else { return }
            let actual = LintListFacts.column(source, line: item.line, to: end) - LintListFacts.column(source, line: item.line, to: box.upperBound)
            let expected = setting.options.integer("spaces")
            if actual != expected {
                let gap = SourceRange(box.upperBound, end)
                try emit(gap, setting: setting, sink: &sink, arguments: ["expected": .integer(expected), "actual": .integer(actual)],
                         fix: expected <= 4096 ? (gap, Array(repeating: 32, count: expected), .reviewRequired) : nil)
            }
        }
    }

    private func contentIndent(_ facts: RecommendedFacts, _ item: LintListItem, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let expected = LintListFacts.column(source, line: item.line, to: item.gap.upperBound)
        var nextBlock = facts.document.firstChild(of: item.node)
        while let block = nextBlock {
            nextBlock = facts.document.nextSibling(of: block)
            guard facts.document.nodeKind(at: block) == .paragraph else { continue }
            for segment in facts.document.nodes[block].sourceSegments {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                let line = facts.line(containing: segment.lowerBound)
                if line.start == item.line.start || segment.isEmpty { continue }
                let actual = LintListFacts.column(source, line: line, to: segment.lowerBound)
                if actual == expected || (actual < expected && setting.options.flag("allow_lazy")) { continue }
                try emit(segment, setting: setting, sink: &sink, arguments: ["expected": .integer(expected), "actual": .integer(actual)])
            }
        }
    }

    private static func lastContentLine(_ facts: RecommendedFacts, node: Int) -> LintLine {
        let range = facts.document.nodeRange(at: node)
        var line = facts.line(containing: max(range.lowerBound, range.upperBound - 1))
        while line.start > range.lowerBound && LintListFacts.blank(facts, line) {
            line = facts.line(containing: line.start - 1)
        }
        return line
    }

    private func itemSpacing(_ facts: RecommendedFacts, _ group: LintListGroup, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        var firstGap: Bool?
        let style = setting.options.text("style")
        for (previous, next) in zip(group.items, group.items.dropFirst()) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let last = Self.lastContentLine(facts, node: previous.node)
            let spaced = last.next < next.line.start
            if firstGap == nil { firstGap = spaced }
            let expected = style == "spaced" ? true : style == "compact" ? false : firstGap!
            if spaced != expected { try emit(next.marker, setting: setting, sink: &sink) }
        }
    }

    private func listBoundaries(_ facts: RecommendedFacts, _ group: LintListGroup, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard !group.nested, let first = group.items.first else { return }
        let start = first.line, end = Self.lastContentLine(facts, node: group.node)
        let frontEnd = facts.nodes(NodeKind("frontmatter.block")).first.map { facts.document.nodeRange(at: $0).upperBound } ?? 0
        if start.start > frontEnd {
            let previous = facts.line(containing: start.start - 1)
            if !LintListFacts.blank(facts, previous) { try emit(start.range, setting: setting, sink: &sink) }
        }
        if end.next < facts.document.source.count {
            let next = facts.line(containing: end.next)
            if !LintListFacts.blank(facts, next) { try emit(end.range, setting: setting, sink: &sink) }
        }
    }

    private func nonMarkdownBullets(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source, protected = facts.protectedRegions
        for paragraph in facts.nodes(.paragraph) {
            for segment in facts.document.nodes[paragraph].sourceSegments {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                var start = segment.lowerBound
                while start < segment.upperBound, HeadingATX.space(source[start]) { start += 1 }
                guard start + 3 < segment.upperBound,
                      [[UInt8(0xE2), 0x80, 0xA2], [0xE2, 0x80, 0xA3], [0xE2, 0x97, 0xA6], [0xE2, 0x81, 0x83]].contains(Array(source[start..<(start + 3)])),
                      HeadingATX.space(source[start + 3]) else { continue }
                let range = SourceRange(start, start + 3)
                if protected.code.intersects(range) || protected.html.intersects(range) || protected.opaque.intersects(range) { continue }
                try emit(range, setting: setting, sink: &sink, fix: (range, [45], .reviewRequired))
            }
        }
    }
}
