import SetzerSyntax

extension RecommendedRule {
    func definitionDetails(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        var firstLabel: [ReferenceLabel: SourceRange] = [:], firstURL: [[UInt8]: (ReferenceLabel, SourceRange)] = [:]
        var byNode: [Int: ReferenceLabel] = [:]
        var afterDefinitions: [Int: Int] = [:]
        if id == .finalDefinition {
            for value in facts.linkSource.definitions.reversed() {
                if let next = facts.document.nextSibling(of: value.node) {
                    afterDefinitions[value.node] = facts.document.nodeKind(at: next) == .referenceDefinition ? afterDefinitions[next] : next
                }
            }
        }
        for value in facts.linkSource.definitions {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[value.node]
            guard case .referenceDefinition(let definition) = node.data, let part = value.label else { continue }
            let label = InlineDecoding.label(definition.rawLabel), range = value.range(part)
            let decoded = InlineDecoding.decode(Array(definition.rawLabel.utf8))
            switch id {
            case .definitionCase, .definitionSpacing:
                let expected = id == .definitionCase ? decoded.lowercased() : decoded.split(whereSeparator: \.isWhitespace).joined(separator: " ")
                guard Array(decoded.utf8) != Array(expected.utf8) else { continue }
                let plain = value.direct(part) && !value.text(part).utf8.contains(92) && !value.text(part).utf8.contains(38)
                let valid = !expected.utf8.contains(91) && !expected.utf8.contains(93) && InlineDecoding.label(expected) == label
                try emit(range, setting: setting, sink: &sink, fix: plain && valid ? (range, Array(expected.utf8), .reviewRequired) : nil)
            case .duplicateDefinition:
                if let original = firstLabel[label] { try emit(range, setting: setting, sink: &sink, related: [.init(.source(original))]) }
                else { firstLabel[label] = range }
            case .duplicateDefinedURL:
                let destination = Array(Self.linkDestination(node.data).utf8)
                if let (prior, original) = firstURL[destination], prior != label {
                    try emit(value.destination.map(value.range) ?? node.range, setting: setting, sink: &sink, related: [.init(.source(original))])
                } else if firstURL[destination] == nil { firstURL[destination] = (label, range) }
            case .definitionSort:
                if let previous = facts.quotes.previous[value.node], let previousLabel = byNode[previous], label.bytes.lexicographicallyPrecedes(previousLabel.bytes) {
                    try emit(range, setting: setting, sink: &sink)
                }
                byNode[value.node] = label
            case .finalDefinition:
                if let next = afterDefinitions[value.node], facts.document.nodeKind(at: next) != .heading { try emit(range, setting: setting, sink: &sink) }
            default: break
            }
        }
    }
}
