import SetzerSyntax

extension CompletionRule {
    func headings(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        switch id {
        case .fileNameHeading, .firstHeadingLevel:
            let first = facts.nodes(.heading).first { facts.parents[$0] == 0 }
            if id == .fileNameHeading {
                let filename = Array(facts.context.key!.fileName.utf8), dot = filename.lastIndex(of: 46)
                let stem = String(decoding: dot.map { filename[..<$0] } ?? filename[...], as: UTF8.self)
                let expected = Self.titleWords(stem, separators: setting.options.flag("separators"), sensitive: setting.options.flag("match_case"))
                guard !expected.isEmpty else { throw LintUnsupportedSyntax(detail: "Filename heading needs a nonempty filename stem.") }
                if let first, case .heading(let level) = facts.document.nodes[first].data,
                   level == setting.options.integer("level"),
                   Self.titleWords(facts.text(first), separators: false, sensitive: setting.options.flag("match_case")) == expected { return }
                try emit(first.map { .source(facts.document.nodes[$0].range) } ?? .document,
                         String(decoding: expected, as: UTF8.self), setting: setting, sink: &sink)
            } else if let first, case .heading(let level) = facts.document.nodes[first].data {
                if level != setting.options.integer("level") {
                    try emit(.source(facts.document.nodes[first].range), String(setting.options.integer("level")), setting: setting, sink: &sink)
                }
            } else if setting.options.flag("required") { try emit(.document, String(setting.options.integer("level")), setting: setting, sink: &sink) }
        case .headingAfterThematicBreak:
            var previous: [Int: Int] = [:]
            for index in facts.indices {
                if sink.isCancelled() { throw LintStop.cancelled }
                let parent = facts.parents[index]
                if facts.document.nodes[index].kind == .heading, let before = previous[parent], facts.document.nodes[before].kind == .thematicBreak {
                    try emit(.source(facts.document.nodes[index].range), facts.text(index), setting: setting, sink: &sink)
                }
                previous[parent] = index
            }
        case .headingCapitalization: try capitalization(facts, setting, &sink)
        case .headingFormatting:
            let allowed = setting.options.strings("allowed")
            try ProjectRule.validateList(allowed)
            let names = ["emphasis", "strong", "strikethrough", "code", "link", "image", "html"]
            guard allowed.allSatisfy(names.contains) else { throw LintUnsupportedSyntax(detail: "Unknown inline heading formatting kind.") }
            for heading in facts.nodes(.heading) {
                var pending = Array(facts.document.children(of: heading).reversed())
                while let index = pending.popLast() {
                    if sink.isCancelled() { throw LintStop.cancelled }
                    let node = facts.document.nodes[index]
                    let name = node.kind == .htmlInline ? "html" : node.kind.description
                    if names.contains(name) && !allowed.contains(name) {
                        try emit(.source(node.range), name, setting: setting, sink: &sink)
                    } else if case .custom = node.data { continue }
                    else { pending.append(contentsOf: facts.document.children(of: index).reversed()) }
                }
            }
        case .headingLikeParagraph:
            var bytes = 0, count = 0
            for paragraph in facts.nodes(.paragraph) {
                if sink.isCancelled() { throw LintStop.cancelled }
                let node = facts.document.nodes[paragraph]
                let size = node.sourceSegments.isEmpty ? node.range.count : node.sourceSegments.reduce(0) { $0 + $1.count }
                count += 1
                guard count <= 100_000, size <= 1_000_000 - bytes else { throw LintUnsupportedSyntax(detail: "Heading-like paragraph projection limit reached.") }
                bytes += size
                let projection = LintProjection(facts.document, node: paragraph), source = projection.bytes
                var at = source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : 0, spaces = 0
                while at < source.count, source[at] == 32, spaces < 3 { at += 1; spaces += 1 }
                let start = at
                while at < source.count, source[at] == 35 { at += 1 }
                if at - start >= 7, at == source.count || [UInt8(32), 9, 10, 13].contains(source[at]) {
                    try emit(.source(projection.range(start, at)), String(at - start), setting: setting, sink: &sink)
                }
            }
        default: break
        }
    }
    static func titleWords(_ text: String, separators: Bool, sensitive: Bool) -> [UInt8] {
        let source = sensitive ? text : text.lowercased()
        let bytes = source.utf8.map { separators && ($0 == 45 || $0 == 95) ? UInt8(32) : $0 }
        return Array(bytes.split(whereSeparator: { [UInt8(32), 9, 10, 13].contains($0) }).joined(separator: [32]))
    }
    private func capitalization(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let exceptions = setting.options.strings("exceptions")
        try ProjectRule.validateList(exceptions)
        let exempt = Set(exceptions.map { Array($0.utf8) }), style = setting.options.text("style")
        var bytes = 0
        for index in facts.nodes(.heading) {
            if sink.isCancelled() { throw LintStop.cancelled }
            let text = facts.text(index); bytes += text.utf8.count
            guard bytes <= 1_000_000 else { throw LintUnsupportedSyntax(detail: "Heading capitalization exceeds 1000000 decoded bytes.") }
            let scalars = Array(text.unicodeScalars)
            var at = 0, seen = false, invalid = false
            while at < scalars.count {
                if !MetricText.word(scalars[at]) { at += 1; continue }
                let start = at; at += 1
                while at < scalars.count {
                    if MetricText.word(scalars[at]) { at += 1 }
                    else if [UInt32(39), 0x2019].contains(scalars[at].value), at + 1 < scalars.count, MetricText.word(scalars[at + 1]) { at += 2 }
                    else { break }
                }
                let word = String(String.UnicodeScalarView(scalars[start..<at])), skip = exempt.contains(Array(word.utf8))
                if style == "lowercase" || style == "uppercase" {
                    let expected = style == "lowercase" ? word.lowercased() : word.uppercased()
                    if !skip && !word.utf8.elementsEqual(expected.utf8) { invalid = true }
                } else {
                    let cased = scalars[start..<at].first { !String($0).lowercased().utf8.elementsEqual(String($0).uppercased().utf8) }
                    if let cased {
                        if !skip && (style == "title" || !seen), !String(cased).utf8.elementsEqual(String(cased).uppercased().utf8) { invalid = true }
                        seen = true
                    }
                }
            }
            if invalid { try emit(.source(facts.document.nodes[index].range), style, setting: setting, sink: &sink) }
        }
    }
}
