import SetzerSyntax

extension MarkdownParser {
    internal func parseInlines(_ document: Document) -> Document {
        parseInlines(ParserDraft(document))
    }

    internal func parseInlines(_ document: ParserDraft) -> Document {
        let gfm = GFMInlineTriggers(strikethrough: registry.contains(.strikethrough), autolink: registry.contains(.autolink))
        if canReuseInlineTree(document, gfm: gfm) {
            if let snapshot = document.validatedSnapshot { return snapshot }
            return try! materializedPlainDraft(document).build()
        }
        var references: [ReferenceLabel: InlineParser.Reference] = [:]
        for node in document.nodes {
            if case .referenceDefinition(let definition) = node.data {
                let key = InlineDecoding.label(definition.rawLabel)
                if let previous = references[key], previous.sourceOffset <= node.range.lowerBound { continue }
                references[key] = InlineParser.Reference(sourceOffset: node.range.lowerBound,
                        destination: InlineDecoding.decode(definition.rawDestination),
                        title: definition.rawTitle.map { InlineDecoding.decode($0) })
            }
        }
        var triggers = ByteSet()
        for active in resolvedInlineRules { triggers.insert(active.rule.trigger) }
        let preparedRules = resolvedInlineRules.map { active in
            var prepared = active
            prepared.matcher = active.rule.prepare?(document.validatedSnapshot!) ?? active.rule.match
            return prepared
        }
        let inlineRules = Dictionary(grouping: preparedRules, by: { $0.rule.trigger })
        var builder = DocumentBuilder(source: document.source, collectSyntaxDetails: document.tokens != nil)
        // Keep geometric growth for leaves that exceed the initial estimate.
        builder.reserveCapacity(document.nodes.count * 2)
        for diagnostic in document.diagnostics { builder.report(diagnostic) }
        var mapped = [Int](repeating: -1, count: document.nodes.count)
        mapped[0] = 0
        var inline = InlineParser(input: InlineInput(), references: references, collectSyntax: collectSyntaxDetails,
                                  source: document.source, rules: inlineRules, triggers: triggers, maximumDepth: limits.maximumInlineExtensionDepth)
        inline.enableGFM(strikethrough: registry.contains(.strikethrough), autolink: registry.contains(.autolink))
        var pending = document.children(of: 0).reversed().map { ($0, 0) }
        // These buffers are local to one parse. Their contents never escape
        // into the resulting tree or the inline controller's projected input.
        var children: [Int] = []
        var events: [(Int, Int)] = []
        var tokenOrder: [Int] = []
        while let (old, parent) = pending.popLast() {
            let node = document.nodes[old]
            let data: NodeData
            if case .codeBlock(let info, let literal) = node.data {
                data = .codeBlock(info: info.map { InlineDecoding.decode($0) }, literal: literal)
            } else if document.deferredText, case .text("") = node.data {
                data = .text(InlineDecoding.decode(document.source[node.range.lowerBound..<node.range.upperBound],
                                                   escapes: false, entities: false))
            } else { data = node.data }
            let index = try! builder.append(data, range: node.range, segments: node.segments,
                                            fallbackLiteral: document.customLeafFallbacks[old], to: parent)
            mapped[old] = index
            document.children(of: old, into: &children)
            let inlineBlock: Bool
            switch node.data { case .paragraph, .heading, .tableCell: inlineBlock = true; default: inlineBlock = false }
            if inlineBlock, !children.isEmpty,
               children.allSatisfy({
                   switch document.nodes[$0].data { case .text, .softBreak: true; default: false }
               }),
               needsInlineParsing(children, document: document, triggers: triggers, hasRules: !inlineRules.isEmpty, gfm: gfm) {
                // Block transforms may already have annotated original text.
                // Preserve those exact ranges on the containing inline block.
                for child in children { mapped[child] = index }
                inline.reset(to: document, children: children)
                inline.parse()
                // Provisional items bound the emitted count, including any
                // delimiter/link items later unlinked by the controller.
                builder.reserveAdditionalCapacity(inline.items.count)
                for diagnostic in inline.diagnostics { builder.report(diagnostic) }
                if let first = inline.first { events.append((first, index)) }
                while let (itemIndex, owner) = events.popLast() {
                    let item = inline.items[itemIndex]
                    let mapped = inline.input.mapped(item.start, item.end)
                    let data: NodeData
                    if case .text("") = item.data {
                        data = .text(String(decoding: inline.bytes[item.start..<item.end], as: UTF8.self))
                    } else { data = item.data }
                    let inlineIndex = try! builder.append(data, range: mapped.range,
                                                          segments: mapped.segments, fallbackLiteral: item.fallback, to: owner)
                    if collectSyntaxDetails {
                        // Arena links run backwards. Reuse one small buffer to
                        // preserve per-item insertion order and tree order.
                        tokenOrder.removeAll(keepingCapacity: true)
                        var tokenIndex = item.lastToken
                        while tokenIndex >= 0 {
                            tokenOrder.append(tokenIndex)
                            tokenIndex = inline.tokens[tokenIndex].previous
                        }
                        for tokenIndex in tokenOrder.reversed() {
                            let token = inline.tokens[tokenIndex]
                            switch inline.input.mapped(token.start, token.end).segments {
                            case .none: break
                            case .one(let range):
                                builder.record(SyntaxToken(token.role, range: range, owner: inlineIndex))
                            case .many(let ranges):
                                for range in ranges { builder.record(SyntaxToken(token.role, range: range, owner: inlineIndex)) }
                            }
                        }
                    }
                    if let next = item.next { events.append((next, owner)) }
                    if let child = item.firstChild { events.append((child, inlineIndex)) }
                }
            } else {
                for child in children.reversed() { pending.append((child, index)) }
            }
        }
        for token in document.tokens ?? [] {
            let owner = mapped[token.owner]
            if owner >= 0 { builder.record(SyntaxToken(token.role, range: token.range, owner: owner)) }
        }
        return try! builder.build()
    }

    private func canReuseInlineTree(_ document: ParserDraft, gfm: GFMInlineTriggers) -> Bool {
        guard resolvedInlineRules.isEmpty, document.renderingPolicy.isEmpty,
              !needsInlineParsing(document.nodes.indices, document: document,
                                  triggers: ByteSet(), hasRules: false, gfm: gfm),
              hasCanonicalNodeOrder(document),
              !document.nodes.contains(where: { node in
                  guard case .codeBlock(let info?, _) = node.data else { return false }
                  return info.utf8.contains(92) || info.utf8.contains(38) || info.utf8.contains(0)
              }) else { return false }
        return true
    }

    private func materializedPlainDraft(_ document: ParserDraft) -> ParserDraft {
        guard document.deferredText else { return document }
        var nodes = document.nodes
        for index in nodes.indices {
            let node = nodes[index]
            if case .text("") = node.data {
                let text = InlineDecoding.decode(document.source[node.range.lowerBound..<node.range.upperBound],
                                                 escapes: false, entities: false)
                nodes[index] = Node(data: .text(text), range: node.range, segments: node.segments,
                                    firstChild: node.firstChild, nextSibling: node.nextSibling)
            }
        }
        return document.replacingNodes(nodes)
    }

    private func hasCanonicalNodeOrder(_ document: ParserDraft) -> Bool {
        // Core drafts are emitted in preorder. Transforms may legally reorder
        // flat storage; keep the normal rebuilding path for those snapshots.
        if document.deferredText { return true }
        var expected = 0
        var pending = [0]
        while let index = pending.popLast() {
            guard index == expected else { return false }
            expected += 1
            if let next = document.nodes[index].nextSibling { pending.append(next) }
            if let child = document.nodes[index].firstChild { pending.append(child) }
        }
        return expected == document.nodes.count
    }

    private func needsInlineParsing(_ children: some Sequence<Int>, document: ParserDraft,
                                    triggers: ByteSet, hasRules: Bool, gfm: GFMInlineTriggers) -> Bool {
        for child in children {
            guard case .text(let text) = document.nodes[child].data else { continue }
            if document.deferredText, text.isEmpty {
                let range = document.nodes[child].range
                let bytes = document.source[range.lowerBound..<range.upperBound]
                if bytes.last == 32 || bytes.last == 9 { return true }
                for byte in bytes {
                    switch byte {
                    case 92, 38, 96, 42, 95, 91, 33, 60: return true
                    default: break
                    }
                }
                continue
            }
            // Block projection already repaired bytes and retained soft breaks.
            // Plain leaves need neither another projection nor another decode.
            if text.utf8.last == 32 || text.utf8.last == 9 { return true }
            guard gfm.strikethrough || gfm.autolink else {
                for byte in text.utf8 {
                    switch byte {
                    case 92, 38, 96, 42, 95, 91, 33, 60: return true
                    default: if hasRules && triggers.contains(byte) { return true }
                    }
                }
                continue
            }
            var previous: (UInt8, UInt8, UInt8) = (0, 0, 0)
            for byte in text.utf8 {
                switch byte {
                case 92, 38, 96, 42, 95, 91, 33, 60: return true
                case 126 where gfm.strikethrough: return true
                // An email needs '@'; www and URL autolinks need "www." or "://".
                case 64 where gfm.autolink: return true
                case 46 where gfm.autolink && previous == (119, 119, 119): return true
                case 47 where gfm.autolink && previous.1 == 58 && previous.2 == 47: return true
                default: if hasRules && triggers.contains(byte) { return true }
                }
                if gfm.autolink { previous = (previous.1, previous.2, byte) }
            }
        }
        return false
    }
}

/// Which GFM inline features can turn plain text into nodes.
internal struct GFMInlineTriggers {
    let strikethrough: Bool
    let autolink: Bool

}

#if GMSETZER_PARSER_PROBE
// Diagnostic copy of parseInlines above. Keep the ordinary parser as oracle;
// equivalence tests must cover any change to either loop. No parallel execution.
extension MarkdownParser {
    internal func parseInlinesProbed(_ document: Document, probe: ParserPhaseTrace) -> Document {
        parseInlinesProbed(ParserDraft(document), probe: probe)
    }

    internal func parseInlinesProbed(_ document: ParserDraft, probe: ParserPhaseTrace) -> Document {
        let preparationStart = ContinuousClock.now
        let gfm = GFMInlineTriggers(strikethrough: registry.contains(.strikethrough), autolink: registry.contains(.autolink))
        if canReuseInlineTree(document, gfm: gfm) {
            probe.record(.inlineReferenceAndRulePreparation, preparationStart.duration(to: .now))
            if let snapshot = document.validatedSnapshot { return snapshot }
            let ready = probe.measure(.inlineEmissionInclusive) { materializedPlainDraft(document) }
            return try! probe.measure(.inlineBuildValidation) { try ready.build() }
        }
        var references: [ReferenceLabel: InlineParser.Reference] = [:]
        for node in document.nodes {
            if case .referenceDefinition(let definition) = node.data {
                let key = InlineDecoding.label(definition.rawLabel)
                if let previous = references[key], previous.sourceOffset <= node.range.lowerBound { continue }
                references[key] = InlineParser.Reference(sourceOffset: node.range.lowerBound,
                        destination: InlineDecoding.decode(definition.rawDestination),
                        title: definition.rawTitle.map { InlineDecoding.decode($0) })
            }
        }
        var triggers = ByteSet()
        for active in resolvedInlineRules { triggers.insert(active.rule.trigger) }
        let preparedRules = resolvedInlineRules.map { active in
            var prepared = active
            prepared.matcher = active.rule.prepare?(document.validatedSnapshot!) ?? active.rule.match
            return prepared
        }
        let inlineRules = Dictionary(grouping: preparedRules, by: { $0.rule.trigger })
        probe.record(.inlineReferenceAndRulePreparation, preparationStart.duration(to: .now))
        let setupStart = ContinuousClock.now
        var builder = DocumentBuilder(source: document.source, collectSyntaxDetails: document.tokens != nil)
        // Keep geometric growth for leaves that exceed the initial estimate.
        builder.reserveCapacity(document.nodes.count * 2)
        for diagnostic in document.diagnostics { builder.report(diagnostic) }
        var mapped = [Int](repeating: -1, count: document.nodes.count)
        mapped[0] = 0
        var inline = InlineParser(input: InlineInput(), references: references, collectSyntax: collectSyntaxDetails,
                                  source: document.source, rules: inlineRules, triggers: triggers, maximumDepth: limits.maximumInlineExtensionDepth)
        inline.enableGFM(strikethrough: registry.contains(.strikethrough), autolink: registry.contains(.autolink))
        var pending = document.children(of: 0).reversed().map { ($0, 0) }
        // These buffers are local to one parse. Their contents never escape
        // into the resulting tree or the inline controller's projected input.
        var children: [Int] = []
        var events: [(Int, Int)] = []
        var tokenOrder: [Int] = []
        probe.record(.inlineRebuildSetup, setupStart.duration(to: .now))
        let loopStart = ContinuousClock.now
        while let (old, parent) = pending.popLast() {
            let node = document.nodes[old]
            let data: NodeData
            if case .codeBlock(let info, let literal) = node.data {
                data = .codeBlock(info: info.map { InlineDecoding.decode($0) }, literal: literal)
            } else if document.deferredText, case .text("") = node.data {
                data = .text(InlineDecoding.decode(document.source[node.range.lowerBound..<node.range.upperBound],
                                                   escapes: false, entities: false))
            } else { data = node.data }
            let index = try! builder.append(data, range: node.range, segments: node.segments,
                                            fallbackLiteral: document.customLeafFallbacks[old], to: parent)
            mapped[old] = index
            document.children(of: old, into: &children)
            let inlineBlock: Bool
            switch node.data { case .paragraph, .heading, .tableCell: inlineBlock = true; default: inlineBlock = false }
            if inlineBlock, !children.isEmpty,
               children.allSatisfy({
                   switch document.nodes[$0].data { case .text, .softBreak: true; default: false }
               }),
               probe.measure(.inlineTriggerScan, { needsInlineParsing(children, document: document, triggers: triggers, hasRules: !inlineRules.isEmpty, gfm: gfm) }) {
                // Block transforms may already have annotated original text.
                // Preserve those exact ranges on the containing inline block.
                for child in children { mapped[child] = index }
                probe.measure(.inlineProjection) { inline.reset(to: document, children: children) }
                let kernelStart = ContinuousClock.now
                inline.parse()
                let kernelTime = kernelStart.duration(to: .now)
                probe.record(.inlineKernel, kernelTime)
                probe.jobs.append(kernelTime)
                probe.projectedBytes += inline.bytes.count
                probe.provisionalItems += inline.items.count
                let emitStart = ContinuousClock.now
                // Provisional items bound the emitted count, including any
                // delimiter/link items later unlinked by the controller.
                builder.reserveAdditionalCapacity(inline.items.count)
                for diagnostic in inline.diagnostics { builder.report(diagnostic) }
                if let first = inline.first { events.append((first, index)) }
                while let (itemIndex, owner) = events.popLast() {
                    let item = inline.items[itemIndex]
                    let mapped = inline.input.mapped(item.start, item.end)
                    let data: NodeData
                    if case .text("") = item.data {
                        data = .text(String(decoding: inline.bytes[item.start..<item.end], as: UTF8.self))
                    } else { data = item.data }
                    let inlineIndex = try! builder.append(data, range: mapped.range,
                                                          segments: mapped.segments, fallbackLiteral: item.fallback, to: owner)
                    if collectSyntaxDetails {
                        let syntaxStart = ContinuousClock.now
                        // Arena links run backwards. Reuse one small buffer to
                        // preserve per-item insertion order and tree order.
                        tokenOrder.removeAll(keepingCapacity: true)
                        var tokenIndex = item.lastToken
                        while tokenIndex >= 0 {
                            tokenOrder.append(tokenIndex)
                            tokenIndex = inline.tokens[tokenIndex].previous
                        }
                        for tokenIndex in tokenOrder.reversed() {
                            let token = inline.tokens[tokenIndex]
                            switch inline.input.mapped(token.start, token.end).segments {
                            case .none: break
                            case .one(let range):
                                builder.record(SyntaxToken(token.role, range: range, owner: inlineIndex))
                            case .many(let ranges):
                                for range in ranges { builder.record(SyntaxToken(token.role, range: range, owner: inlineIndex)) }
                            }
                        }
                        probe.record(.inlineItemSyntax, syntaxStart.duration(to: .now))
                    }
                    probe.emittedNodes += 1
                    if let next = item.next { events.append((next, owner)) }
                    if let child = item.firstChild { events.append((child, inlineIndex)) }
                }
                probe.record(.inlineEmissionInclusive, emitStart.duration(to: .now))
            } else {
                for child in children.reversed() { pending.append((child, index)) }
            }
        }
        probe.record(.inlineLoopInclusive, loopStart.duration(to: .now))
        let syntaxStart = ContinuousClock.now
        for token in document.tokens ?? [] {
            let owner = mapped[token.owner]
            if owner >= 0 { builder.record(SyntaxToken(token.role, range: token.range, owner: owner)) }
        }
        probe.record(.inlineBlockTokenRemap, syntaxStart.duration(to: .now))
        return try! probe.measure(.inlineBuildValidation) { try builder.build() }
    }

}
#endif
