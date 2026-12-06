import SetzerSyntax

extension LintRuleID {
    public static let emptyFootnoteDefinition = Self("gmsetzer.lint.empty-footnote-definition")!
    public static let footnoteAfterPunctuation = Self("gmsetzer.lint.footnote-after-punctuation")!
    public static let footnoteDefinitionOrder = Self("gmsetzer.lint.footnote-definition-order")!
    public static let footnoteLabelSequence = Self("gmsetzer.lint.footnote-label-sequence")!
    public static let footnoteUnused = Self("gmsetzer.lint.footnote-unused")!
}

extension RecommendedRule {
    static let footnoteRules: [any LintRule] = [
        Self(id: .footnoteUnused, name: ("Unused footnote", "Unbenutzte Fußnote"),
             explanation: ("Report footnote definitions whose normalised label no footnote reference uses.", "Meldet Fußnotendefinitionen, deren normalisierte Bezeichnung kein Fußnotenverweis benutzt."),
             finding: ("Footnote “{label}” is never referenced.", "Fußnote „{label}“ wird nie verwendet."), category: .links, tags: ["footnotes"], extensions: ["footnotes"]),
        Self(id: .emptyFootnoteDefinition, name: ("Empty footnote definition", "Leere Fußnotendefinition"),
             explanation: ("Report footnote definitions without content.", "Meldet Fußnotendefinitionen ohne Inhalt."),
             finding: ("Footnote “{label}” has no content.", "Fußnote „{label}“ hat keinen Inhalt."), category: .links, tags: ["footnotes"], extensions: ["footnotes"]),
        Self(id: .footnoteDefinitionOrder, name: ("Footnote definition order", "Reihenfolge der Fußnotendefinitionen"),
             explanation: ("Referenced footnote definitions follow the order of their first references. Unused and repeated definitions are ignored; definitions are never moved automatically.",
                           "Benutzte Fußnotendefinitionen folgen der Reihenfolge ihrer ersten Verweise. Unbenutzte und wiederholte Definitionen werden ignoriert; Definitionen werden nie automatisch verschoben."),
             finding: ("Footnote “{label}” is defined out of reference order.", "Fußnote „{label}“ ist außerhalb der Verweisreihenfolge definiert."), category: .consistency, tags: ["footnotes"], extensions: ["footnotes"]),
        Self(id: .footnoteLabelSequence, name: ("Footnote label sequence", "Folge der Fußnotenbezeichnungen"),
             explanation: ("Numeric footnote labels count 1, 2, 3 in the order of their first references. Named labels keep their names and are not counted. Labels are never renumbered automatically.",
                           "Numerische Fußnotenbezeichnungen zählen 1, 2, 3 in der Reihenfolge ihrer ersten Verweise. Benannte Bezeichnungen behalten ihren Namen und zählen nicht. Bezeichnungen werden nie automatisch neu nummeriert."),
             finding: ("Footnote label “{label}” should be {expected}.", "Fußnotenbezeichnung „{label}“ sollte {expected} sein."), category: .consistency, tags: ["footnotes"], extensions: ["footnotes"]),
        Self(id: .footnoteAfterPunctuation, name: ("Footnote reference before punctuation", "Fußnotenverweis vor Satzzeichen"),
             explanation: ("A footnote reference directly followed by . , ; : ! or ? belongs after the punctuation. The proposal moves the punctuation before the whole run of adjacent references.",
                           "Ein Fußnotenverweis direkt vor . , ; : ! oder ? gehört hinter das Satzzeichen. Der Vorschlag verschiebt das Satzzeichen vor die ganze Folge benachbarter Verweise."),
             finding: ("Footnote reference comes before punctuation.", "Fußnotenverweis steht vor dem Satzzeichen."), category: .consistency, tags: ["footnotes"],
             extensions: ["footnotes"], fixes: .reviewRequired),
    ]

    private static func attribute(_ facts: RecommendedFacts, _ node: Int, _ name: String) -> SyntaxValue? {
        if case .custom(_, _, let attributes) = facts.document.nodes[node].data { return attributes[name] }
        return nil
    }

    private static func label(_ facts: RecommendedFacts, _ node: Int) -> String? {
        if case .string(let value) = attribute(facts, node, "label") { return value }
        return nil
    }

    private static func number(_ facts: RecommendedFacts, _ node: Int, _ name: String = "number") -> Int? {
        if case .integer(let value) = attribute(facts, node, name) { return value }
        return nil
    }

    /// The definition's `[^label]:` marker.
    private static func definitionMarker(_ facts: RecommendedFacts, _ node: Int) -> SourceRange {
        let source = facts.document.source, start = facts.document.nodes[node].range.lowerBound
        let end = facts.line(containing: start).end
        var at = start + 2
        while at + 1 < end {
            if source[at] == 92 { at += 2; continue }
            if source[at] == 93, source[at + 1] == 58 { return SourceRange(start, at + 2) }
            at += 1
        }
        return Self.firstLine(facts, of: node)
    }

    func footnoteDetails(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let definitions = facts.nodes(NodeKind("footnotes.definition")), references = facts.nodes(NodeKind("footnotes.reference"))
        switch id {
        case .footnoteUnused, .emptyFootnoteDefinition:
            let used = Set(references.compactMap { Self.label(facts, $0) }.map(InlineDecoding.label))
            for definition in definitions {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                guard let label = Self.label(facts, definition) else { continue }
                let report = id == .footnoteUnused ? !used.contains(InlineDecoding.label(label)) : facts.document.children(of: definition).isEmpty
                if report { try emit(Self.definitionMarker(facts, definition), setting: setting, sink: &sink, arguments: ["label": .string(label)]) }
            }
        case .footnoteDefinitionOrder:
            var seen = Set<ReferenceLabel>(), highest = 0
            for definition in definitions {
                guard let label = Self.label(facts, definition), let number = Self.number(facts, definition),
                      seen.insert(InlineDecoding.label(label)).inserted else { continue }
                if number < highest { try emit(Self.definitionMarker(facts, definition), setting: setting, sink: &sink, arguments: ["label": .string(label)]) }
                highest = max(highest, number)
            }
        case .footnoteLabelSequence:
            var count = 0
            for reference in references where Self.number(facts, reference, "occurrence") == 1 {
                guard let label = Self.label(facts, reference), !label.isEmpty, label.utf8.allSatisfy({ (48...57).contains($0) }) else { continue }
                count += 1
                if label != String(count) {
                    try emit(facts.document.nodes[reference].range, setting: setting, sink: &sink,
                             arguments: ["label": .string(label), "expected": .integer(count)])
                }
            }
        case .footnoteAfterPunctuation:
            let punctuation: Set<UInt8> = [46, 44, 59, 58, 33, 63]
            var starts: [Int: Int] = [:]
            for reference in references {
                let range = facts.document.nodes[reference].range
                guard !range.isEmpty else {
                    throw LintUnsupportedSyntax(detail: "Footnote punctuation checks require nonempty reference source ranges.")
                }
                starts[range.upperBound] = range.lowerBound
            }
            for reference in references {
                let range = facts.document.nodes[reference].range
                guard range.upperBound < source.count, punctuation.contains(source[range.upperBound]) else { continue }
                var stop = range.upperBound
                while stop < source.count, punctuation.contains(source[stop]) { stop += 1 }
                var start = range.lowerBound
                while let earlier = starts[start] { start = earlier }
                // Moving punctuation after other punctuation would double it up.
                let movable = start == 0 || !punctuation.contains(source[start - 1])
                try emit(range, setting: setting, sink: &sink, fix: movable
                    ? (SourceRange(start, stop), Array(source[range.upperBound..<stop] + source[start..<range.upperBound]), .reviewRequired) : nil)
            }
        default: break
        }
    }
}
