import SetzerSyntax

extension RecommendedRule {
    func extensionBoundaries(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let document = facts.document
        switch id {
        case .calloutType:
            let allowed = Set(setting.options.strings("allowed_types").map(Self.asciiLowercased))
            for index in facts.nodes(NodeKind("callouts.block")) {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                guard case .custom(_, _, let attributes) = document.nodes[index].data,
                      case .string(let type) = attributes["type"] else {
                    throw LintUnsupportedSyntax(.missingCalloutType)
                }
                if !allowed.contains(Self.asciiLowercased(type)) {
                    try emit(Self.firstLine(facts, of: index), setting: setting, sink: &sink, arguments: ["type": .string(type)])
                }
            }
        case .blankLinesAroundMath, .mathBlockDelimiterLines:
            for index in facts.nodes(NodeKind("math.block")) {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                let node = document.nodes[index]
                guard case .custom(_, _, let attributes) = node.data, case .string(let format) = attributes["format"],
                      ["display", "fenced"].contains(format) else { throw LintUnsupportedSyntax(.unknownDisplayMathFormat) }
                let first = facts.line(containing: node.range.lowerBound)
                let last = facts.line(containing: max(node.range.lowerBound, node.range.upperBound - 1))
                if id == .blankLinesAroundMath {
                    try codeBoundaries(facts, node: index, first: first, last: last, sink: &sink, setting: setting)
                } else if format == "display", first.start == last.start { try emit(Self.firstLine(facts, of: index), setting: setting, sink: &sink) }
            }
        case .tocDirectiveLiteral:
            let tokens = Set(setting.options.strings("directives").map(Self.asciiLowercased))
            let excluded = LintRanges((facts.nodes(.code) + facts.nodes(.link) + facts.nodes(.image) + facts.nodes(.htmlInline)).map { document.nodeRange(at: $0) }
                + facts.indices.compactMap { index -> SourceRange? in
                    if case .custom = document.nodes[index].data { return document.nodeRange(at: index) }
                    return nil
                })
            for index in facts.nodes(.paragraph) {
                for segment in document.nodes[index].sourceSegments {
                    guard !sink.isCancelled() else { throw LintStop.cancelled }
                    var start = segment.lowerBound, end = segment.upperBound
                    while start < end, HeadingATX.space(document.source[start]) { start += 1 }
                    while end > start, [UInt8(32), 9, 10, 13].contains(document.source[end - 1]) { end -= 1 }
                    let range = SourceRange(start, end), value = facts.sourceText(range)
                    if !range.isEmpty, tokens.contains(Self.asciiLowercased(value)), !excluded.intersects(range) {
                        try emit(range, setting: setting, sink: &sink, arguments: ["directive": .string(value)])
                    }
                }
            }
        case .flavorCompatibility:
            let policy = FlavorPolicy(setting)
            for index in facts.indices {
                try flavorItem(facts, setting, &sink, index: index, policy: policy)
            }
        default: break
        }
    }

    struct FlavorPolicy: Sendable {
        let target: String
        let allowed: Set<String>
        let gfm: Set<String> = ["table", "tasklist", "strikethrough", "autolink"]
        init(_ setting: LintEffectiveRule) {
            target = setting.options.text("target"); allowed = Set(setting.options.strings("allowed_extensions"))
        }
    }

    func flavorItem(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink, index: Int, policy: FlavorPolicy) throws {
        guard !sink.isCancelled() else { throw LintStop.cancelled }
        let document = facts.document
        let target = policy.target, allowed = policy.allowed, gfm = policy.gfm
        let node = document.nodes[index]
        let feature: String?
        switch node.data {
        case .table: feature = "table"
        case .taskListItem: feature = "tasklist"
        case .strikethrough: feature = "strikethrough"
        case .link:
            let start = node.range.lowerBound
            feature = start < document.source.count && document.source[start] != 91 && document.source[start] != 60 ? "autolink" : nil
        case .custom(let kind, _, _):
            feature = ["frontmatter", "footnotes", "math", "alerts", "callouts"].first { kind.description.hasPrefix($0 + ".") }
        default: feature = nil
        }
        if let feature, !allowed.contains(feature), !(target == "gfm" && gfm.contains(feature)) {
            try emit(node.range, setting: setting, sink: &sink, arguments: ["feature": .string(feature), "target": .string(target)])
        }
    }

    func htmlPolicy(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        if id == .inlineHTML {
            let allowed = Set(setting.options.strings("allowed_elements").map(Self.asciiLowercased))
            let tableAllowed = Set(setting.options.strings("table_allowed_elements").map(Self.asciiLowercased))
            let tables = LintRanges(facts.nodes(.table).map { facts.document.nodeRange(at: $0) })
            for element in setting.profile == .markdownlint ? LintHTMLFacts.elements(facts, protectingRawText: false) : facts.html {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                if allowed.contains(element.name) || (tables.contains(element.range) && tableAllowed.contains(element.name)) { continue }
                let first = facts.line(containing: element.range.lowerBound)
                try emit(SourceRange(element.range.lowerBound, min(first.end, element.range.upperBound)), setting: setting, sink: &sink,
                         arguments: ["element": .string(element.name)])
            }
            return
        }
        let byOwner = Dictionary(grouping: facts.html, by: \.owner)
        for index in facts.nodes(.htmlBlock) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[index]
            guard case .htmlBlock(let block) = node.data, [.blockTag, .completeTag].contains(block.kind) else { continue }
            let projection = LintProjection(facts.document, node: index), bytes = projection.bytes
            var excluded: [SourceRange] = []
            try LintCommentScanner.scan(bytes, isCancelled: sink.isCancelled) { range, _ in excluded.append(projection.range(range.lowerBound, range.upperBound)) }
            for element in byOwner[index] ?? [] {
                excluded.append(element.range)
                if ["script", "style", "textarea", "title", "pre"].contains(element.name), let start = projection.logical(element.range.upperBound) {
                    let close = Array(("</" + element.name).utf8)
                    var at = start
                    while at < bytes.count {
                        if at & 1023 == 0, sink.isCancelled() { throw LintStop.cancelled }
                        if close.count < bytes.count - at,
                           close.enumerated().allSatisfy({ bytes[at + $0.offset] | 0x20 == $0.element }),
                           [UInt8(32), 9, 10, 13, 62].contains(bytes[at + close.count]) { break }
                        at += 1
                    }
                    excluded.append(projection.range(start, at))
                }
            }
            let protected = LintRanges(excluded)
            var start = 0
            while start < bytes.count {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                var end = start
                while end < bytes.count, bytes[end] != 10, bytes[end] != 13 { end += 1 }
                let next = end < bytes.count ? end + (bytes[end] == 13 && end + 1 < bytes.count && bytes[end + 1] == 10 ? 2 : 1) : end
                defer { start = next }
                var first = start, last = end
                while first < last, HeadingATX.space(bytes[first]) { first += 1 }
                while last > first, HeadingATX.space(bytes[last - 1]) { last -= 1 }
                let range = projection.range(first, last)
                if range.isEmpty || protected.intersects(range) { continue }
                let value = String(decoding: bytes[first..<last], as: UTF8.self)
                if Self.markdownLooking(value) { try emit(range, setting: setting, sink: &sink) }
            }
        }
    }

    private static func markdownLooking(_ value: String) -> Bool {
        if value.hasPrefix("# ") || value.hasPrefix("## ") || value.hasPrefix("- ") || value.hasPrefix("* ") || value.hasPrefix("> ") { return true }
        if value.hasPrefix("**"), value.hasSuffix("**"), value.utf8.count > 4 { return true }
        if value.hasPrefix("__"), value.hasSuffix("__"), value.utf8.count > 4 { return true }
        if value.hasPrefix("["), value.contains("]("), value.hasSuffix(")") { return true }
        return false
    }
}
