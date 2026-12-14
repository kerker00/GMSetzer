import SetzerSyntax

extension RecommendedRule {
    func metadataCollections(_ facts: RecommendedFacts, _ view: NativeMetadataView, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let selected = try view.selected(setting.options.strings("keys"))
        let indices = view.fields.indices.filter { selected?.contains($0) ?? true }
        if id == .frontmatterKeyOrder {
            let sensitive = setting.options.flag("case_sensitive")
            func key(_ name: String) -> [UInt8] { Array((sensitive ? name : name.lowercased()).utf8) }
            var priority: [[UInt8]: Int] = [:]
            for (index, name) in setting.options.strings("order").enumerated() {
                guard priority[key(name)] == nil else { throw LintUnsupportedSyntax(.duplicateMetadataPriority) }
                priority[key(name)] = index
            }
            for index in indices {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                guard case .object(let members) = view.fields[index].node.value else { continue }
                var previous: (Int, [UInt8])?
                for member in members {
                    let bytes = key(member.name), rank = priority[bytes] ?? Int.max
                    if let previous, rank < previous.0 || (rank == previous.0 && bytes.lexicographicallyPrecedes(previous.1)) {
                        try emit(member.range, setting: setting, sink: &sink, arguments: ["field": .string(member.name)])
                    }
                    previous = (rank, bytes)
                }
            }
            return
        }
        let arrays = indices.filter { if case .array = view.fields[$0].node.value { true } else { false } }
        if id == .frontmatterArrayOrder {
            for index in arrays {
                if case .array(let array) = view.fields[index].node.value,
                   array.contains(where: { if case .array = $0.value { true } else if case .object = $0.value { true } else { false } }) {
                    throw LintUnsupportedSyntax(.nonScalarArrayOrder)
                }
            }
        }
        let style = setting.options.text("style")
        if id == .frontmatterArrayStyle, style == "block", view.metadata?.format == "toml", !arrays.isEmpty {
            throw LintUnsupportedSyntax(.tomlBlockArray)
        }
        var firstStyle: LintMetadataStyle?
        for index in arrays {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let field = view.fields[index]
            guard case .array(let array) = field.node.value else { continue }
            switch id {
            case .frontmatterDuplicateArrayValue:
                var seen: [[UInt8]: SourceRange] = [:]
                for item in array {
                    let key = MetadataSemantics.fingerprint(item.value)
                    if let original = seen[key] { try emit(item.range, setting: setting, sink: &sink, related: [.init(.source(original))]) }
                    else { seen[key] = item.range }
                }
            case .frontmatterArrayOrder:
                let descending = setting.options.text("order") == "descending", sensitive = setting.options.flag("case_sensitive")
                for offset in array.indices.dropFirst() {
                    let comparison = Self.compareMetadataScalars(array[offset - 1].value, array[offset].value, caseSensitive: sensitive)
                    if descending ? comparison < 0 : comparison > 0 {
                        try emit(array[offset].range, setting: setting, sink: &sink,
                            arguments: ["order": .string(descending ? "descending" : "ascending")])
                    }
                }
            case .frontmatterArrayStyle:
                // Empty YAML sequences need flow syntax and cannot establish a
                // block/flow consistency preference for nonempty sequences.
                guard !array.isEmpty else { continue }
                if firstStyle == nil { firstStyle = field.node.style }
                let expected: LintMetadataStyle = style == "consistent" ? firstStyle! : style == "flow" ? .flow : .block
                guard field.node.style != expected else { continue }
                let source = facts.document.source, range = field.node.range
                var replacement: [UInt8]?
                if !source[range.lowerBound..<range.upperBound].contains(35) {
                    if expected == .flow { replacement = NativeMetadataView.serialized(field.node.value) }
                    else if view.metadata?.format == "yaml", let parent = field.parent, view.fields[parent].node.style == .block,
                            case .object = view.fields[parent].node.value {
                        let first = facts.line(containing: range.lowerBound), last = facts.line(containing: range.upperBound - 1)
                        let suffix = source[range.upperBound..<last.end]
                        if first.start == last.start, suffix.allSatisfy(HeadingATX.space) {
                            var indent = first.start
                            while indent < first.end, source[indent] == 32 { indent += 1 }
                            let prefix = Array(repeating: UInt8(32), count: indent - first.start + 2)
                            let eol = metadataEOL(facts)
                            replacement = eol + NativeMetadataView.joined(array.map { prefix + [45, 32] + NativeMetadataView.serialized($0.value) }, separator: eol)
                        }
                    }
                }
                try emit(range, setting: setting, sink: &sink, arguments: ["style": .string(expected.rawValue)],
                    fix: replacement.flatMap { $0.count <= 4096 ? (range, $0, .reviewRequired) : nil })
            default: break
            }
        }
    }

    private static func compareMetadataScalars(_ left: LintMetadataValue, _ right: LintMetadataValue, caseSensitive: Bool) -> Int {
        if let a = MetadataSemantics.number(left), let b = MetadataSemantics.number(right) { return MetadataSemantics.compareNumbers(a, b)! }
        func rank(_ value: LintMetadataValue) -> Int { switch value { case .null: 0; case .boolean: 1; case .integer, .number: 2; default: 3 } }
        let a = rank(left), b = rank(right)
        if a != b { return a < b ? -1 : 1 }
        if case .boolean(let a) = left, case .boolean(let b) = right { return a == b ? 0 : a ? 1 : -1 }
        if case .string(let a) = left, case .string(let b) = right {
            let first = Array((caseSensitive ? a : a.lowercased()).utf8), second = Array((caseSensitive ? b : b.lowercased()).utf8)
            return first == second ? 0 : first.lexicographicallyPrecedes(second) ? -1 : 1
        }
        return 0
    }

    func metadataBlankLines(_ facts: RecommendedFacts, _ view: NativeMetadataView, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard let metadata = view.metadata else { return }
        let source = facts.document.source
        if id == .blankLineAfterFrontmatter {
            let end = metadata.range.upperBound
            guard end < source.count else { return }
            let next = facts.line(containing: end)
            guard !source[next.start..<next.end].allSatisfy(HeadingATX.space) else { return }
            try emit(SourceRange(end, end), setting: setting, sink: &sink, fix: (SourceRange(end, end), metadataEOL(facts), .reviewRequired))
            return
        }
        let lines = facts.lines.filter { $0.start >= metadata.contentRange.lowerBound && $0.start < metadata.contentRange.upperBound }
        let blank = lines.map { source[$0.start..<$0.end].allSatisfy(HeadingATX.space) }
        var leading = 0, trailing = lines.count
        while leading < lines.count, blank[leading] { leading += 1 }
        while trailing > leading, blank[trailing - 1] { trailing -= 1 }
        let maximum = setting.options.integer("maximum")
        let protectedTail = view.fields.last.map { $0.node.style == .literalBlock || $0.node.style == .foldedBlock } ?? false
        var excess: [Int] = []
        if leading > maximum { excess.append(contentsOf: maximum..<leading) }
        if !protectedTail, lines.count - trailing > maximum { excess.append(contentsOf: (trailing + maximum)..<lines.count) }
        for index in excess {
            let line = lines[index], range = SourceRange(line.start, line.next)
            try emit(range, setting: setting, sink: &sink, fix: (range, [], .reviewRequired))
        }
    }

    func metadataEOL(_ facts: RecommendedFacts) -> [UInt8] {
        if let line = facts.lines.first(where: { $0.next > $0.end }) { return Array(facts.document.source[line.end..<line.next]) }
        return [10]
    }

    func metadataSchema(_ facts: RecommendedFacts, _ view: NativeMetadataView, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard let schema = facts.context.schema else { return }
        // The root object and headings array consume two nodes; each heading
        // adds an object plus its level and text. This necessary lower bound
        // excludes metadata, which the unchanged validator still accounts for.
        // Reject certain overflow before projecting any heading text.
        let profile = facts.context.schemaValidationProfile
        let limits = profile.limits
        let maximumHeadings = (limits.nodes - 2) / 3
        var headingCount = 0
        for index in facts.nodes(.heading) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            guard case .heading = facts.document.nodes[index].data else { continue }
            headingCount += 1
            guard headingCount <= maximumHeadings else {
                throw LintUnsupportedSyntax(.schemaValidationStopped,
                    arguments: ["status": .string(LintDataIssueCode.limitExceeded.rawValue)])
            }
        }
        // Reserve the known root/member names before any title allocation.
        // Metadata's own values/keys remain the full validator's responsibility.
        var titleBytes = limits.bytes - "headings".utf8.count
            - headingCount * ("level".utf8.count + "text".utf8.count)
            - (view.metadata == nil ? 0 : "metadata".utf8.count)
        var members: [LintMetadataMember] = []
        if let metadata = view.metadata { members.append(.init(name: "metadata", range: metadata.range, node: metadata.root)) }
        let headings: [LintMetadataNode] = try facts.nodes(.heading).compactMap { index in
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[index]
            guard case .heading(let level) = node.data else { return nil }
            let text = try BoundedHeadingText.project(facts.document, at: index,
                remainingBytes: &titleBytes, isCancelled: sink.isCancelled,
                limitExceeded: .init(.schemaValidationStopped,
                    arguments: ["status": .string(LintDataIssueCode.limitExceeded.rawValue)]))
            return .init(.object([
                .init(name: "level", range: node.range, node: .init(.integer(level), range: node.range)),
                .init(name: "text", range: node.range, node: .init(.string(text), range: node.range)),
            ]), range: node.range)
        }
        let all = SourceRange(0, facts.document.source.count)
        members.append(.init(name: "headings", range: all, node: .init(.array(headings), range: all)))
        let result = schema.validate(.init(.object(members), range: all), profile: profile, isCancelled: sink.isCancelled)
        if result.stopReason == .cancelled { throw LintStop.cancelled }
        guard result.isComplete else { throw LintUnsupportedSyntax(.schemaValidationStopped, arguments: ["status": .string(result.stopReason?.rawValue ?? "incomplete")]) }
        for issue in result.issues { try emit(issue.range ?? all, setting: setting, sink: &sink, findingMessage: issue.message) }
    }
}
