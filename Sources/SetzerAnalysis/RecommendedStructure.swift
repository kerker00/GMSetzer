import SetzerSyntax

extension RecommendedRule {
    func headings(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink,
                  duplicates: Bool) throws {
        var previous: Int?
        if !duplicates {
            let pattern = setting.options.text("front_matter_title")
            if !facts.nodes(NodeKind("frontmatter.block")).isEmpty, !pattern.isEmpty,
               let regex = try? Regex<AnyRegexOutput>(pattern).ignoresCase() {
                for node in facts.nodes(NodeKind("frontmatter.block")) {
                    let projection = LintProjection(facts.document, node: node)
                    let text = String(decoding: projection.bytes, as: UTF8.self)
                    if text.split(whereSeparator: { $0 == "\n" || $0 == "\r" || $0 == "\r\n" })
                        .contains(where: { $0.firstMatch(of: regex) != nil }) { previous = 1 }
                }
            }
        }
        struct Key: Hashable { let parent: Int; let text: [UInt8] }
        var seen: [Key: SourceRange] = [:], parents: [(level: Int, node: Int)] = []
        for index in facts.nodes(.heading) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[index]
            guard case .heading(let level) = node.data else { continue }
            if duplicates {
                while let last = parents.last, last.level >= level { parents.removeLast() }
                let raw = LintProjection(facts.document, node: index).bytes
                let content = raw.drop(while: { $0 == 32 || $0 == 9 }).reversed()
                    .drop(while: { $0 == 32 || $0 == 9 }).reversed()
                let key = Key(parent: setting.options.flag("siblings_only") ? parents.last?.node ?? 0 : 0,
                              text: Array(content))
                if let original = seen[key] {
                    try emit(node.range, setting: setting, sink: &sink,
                        arguments: ["text": .string(String(decoding: content, as: UTF8.self))],
                        related: [RelatedDiagnosticLocation(.source(original))])
                } else { seen[key] = node.range }
                parents.append((level, index))
            } else {
                if let previous, level > previous + 1 {
                    var start = node.range.lowerBound
                    while start < node.range.upperBound, facts.document.source[start] == 32 { start += 1 }
                    var end = start
                    while end < node.range.upperBound, facts.document.source[end] == 35 { end += 1 }
                    let fix: (SourceRange, [UInt8], LintFixSafety)? = end > start
                        ? (SourceRange(start, end), Array(repeating: 35, count: previous + 1), .reviewRequired) : nil
                    try emit(node.range, setting: setting, sink: &sink,
                        arguments: ["level": .integer(level), "maximum": .integer(previous + 1)], fix: fix)
                }
                previous = level
            }
        }
    }

    func trailing(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let code = LintRanges(facts.nodes(.codeBlock).map { facts.document.nodes[$0].range })
        let html = LintRanges((facts.nodes(.htmlBlock) + facts.nodes(.htmlInline)).map { facts.document.nodes[$0].range })
        let opaque = LintRanges(facts.indices.compactMap { index -> SourceRange? in
            let node = facts.document.nodes[index]
            if case .custom = node.data, node.kind != NodeKind("footnotes.definition") { return node.range }
            return nil
        })
        let lists = LintRanges((facts.nodes(.listItem) + facts.nodes(.taskListItem)).map { facts.document.nodes[$0].range })
        let hardBreaks = LintRanges(facts.nodes(.hardBreak).map { facts.document.nodes[$0].range })
        let permitted = setting.options.integer("br_spaces")
        for line in facts.lines {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            var start = line.end
            while start > line.start, source[start - 1] == 32 || source[start - 1] == 9 { start -= 1 }
            guard start < line.end else { continue }
            let range = SourceRange(start, line.end)
            if opaque.contains(range) { continue }
            let inCode = code.contains(range)
            if inCode && !setting.options.flag("code_blocks") { continue }
            if start == line.start && setting.options.flag("list_item_empty_lines"),
               lists.contains(range) { continue }
            let hard = hardBreaks.intersects(range)
            let spaces = source[start..<line.end].allSatisfy { $0 == 32 }
            if spaces, permitted >= 2, range.count == permitted, !setting.options.flag("strict") || hard { continue }
            let keep = hard && permitted >= 2 && permitted < range.count ? permitted : 0
            let safe = !inCode && !html.contains(range)
                && (!hard || keep >= 2)
            try emit(range, setting: setting, sink: &sink,
                fix: (range, Array(repeating: 32, count: keep), safe ? .safe : .reviewRequired))
        }
    }

    func references(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        if id == .unusedDefinition && facts.nodes(.referenceDefinition).isEmpty { return }
        let references = facts.references
        if id == .unusedDefinition {
            let ignored = Set(setting.options.strings("ignored_definitions").map(InlineDecoding.label))
            for definition in references.definitions {
                if ignored.contains(definition.label) { continue }
                if !definition.duplicate && references.used.contains(definition.label) { continue }
                let node = facts.document.nodes[definition.node]
                let line = facts.line(containing: node.range.lowerBound)
                let last = facts.line(containing: max(node.range.lowerBound, node.range.upperBound - 1))
                let root = facts.parents[definition.node] == 0
                func blank(_ value: LintLine) -> Bool {
                    facts.document.source[value.start..<value.end].allSatisfy { $0 == 32 || $0 == 9 }
                }
                let isolated = (line.start == 0 || blank(facts.line(containing: line.start - 1)))
                    && (last.next == facts.document.source.count || blank(facts.line(containing: last.next)))
                let start = line.start == 0 && facts.document.source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : line.start
                let removal = root ? SourceRange(start, last.next) : node.range
                var end = node.range.upperBound
                while end > node.range.lowerBound, [UInt8(10), 13].contains(facts.document.source[end - 1]) { end -= 1 }
                try emit(SourceRange(node.range.lowerBound, end), setting: setting, sink: &sink, arguments: ["label": .string(definition.spelling)],
                    fix: (removal, [], root && isolated ? .safe : .reviewRequired))
            }
        } else {
            let ignored = Set(setting.options.strings("ignored_labels").map(InlineDecoding.label))
            for candidate in references.candidates {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                if id == .footnoteUndefined {
                    guard candidate.footnote, !references.footnotes.contains(candidate.label) else { continue }
                } else {
                    guard !candidate.footnote, !ignored.contains(candidate.label),
                          !candidate.shortcut || setting.options.flag("shortcut_syntax") else { continue }
                }
                try emit(candidate.range, setting: setting, sink: &sink,
                         arguments: ["label": .string(candidate.spelling)])
            }
        }
    }

    func tables(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        for table in facts.nodes(.table) {
            guard case .table(let attributes) = facts.document.nodes[table].data else { continue }
            for row in facts.document.children(of: table) {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                let projection = LintProjection(facts.document, node: row)
                let raw = projection.bytes
                var start = 0, end = raw.count
                while start < end, [UInt8(32), 9, 10, 13].contains(raw[start]) { start += 1 }
                while end > start, [UInt8(32), 9, 10, 13].contains(raw[end - 1]) { end -= 1 }
                var pipes: [Int] = []
                for offset in start..<end where raw[offset] == 124 && (offset == start || raw[offset - 1] != 92) {
                    pipes.append(offset)
                }
                let leading = pipes.first == start ? 1 : 0
                let count = pipes.count + 1 - leading - (pipes.last == end - 1 ? 1 : 0)
                let expected = attributes.alignments.count
                guard count != expected, end > start else { continue }
                // Extra cells: from the delimiter before the first surplus cell.
                // Missing cells: the row's last character, where they belong.
                let range = count > expected ? projection.range(pipes[expected - 1 + leading], end) : projection.range(end - 1, end)
                try emit(range, setting: setting, sink: &sink,
                    arguments: ["expected": .integer(expected), "actual": .integer(count)])
            }
        }
    }
}
