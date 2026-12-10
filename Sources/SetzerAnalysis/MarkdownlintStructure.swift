import SetzerSyntax

extension RecommendedRule {
    /// A sequential heading contract, authored from the documented token
    /// language. Wildcards commit to the first next match; loops have a fixed
    /// bound. Native heading matching keeps its own backtracking policy.
    func markdownlintHeadings(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard case .array = setting.options["headings"] else { return }
        let patterns = setting.options.strings("headings")
        try MetricMatcher.checkSize(patterns)
        let sensitive = setting.options.flag("match_case")
        enum Token {
            case exact(Int, String), regex(Int, Regex<AnyRegexOutput>), any, star, plus, loop(String)
        }
        var tokens: [Token] = []
        for pattern in patterns {
            switch pattern {
            case "*": tokens.append(.star)
            case "+": tokens.append(.plus)
            case "?": tokens.append(.any)
            default:
                if !pattern.isEmpty && pattern.allSatisfy({ $0 == "^" }) { tokens.append(.loop(pattern)); continue }
                let bytes = Array(pattern.utf8), marker = bytes.first ?? 0
                let level = bytes.prefix(while: { $0 == marker }).count
                guard [UInt8(35), 37].contains(marker), (1...6).contains(level), level < bytes.count,
                      HeadingATX.space(bytes[level]) else { throw LintUnsupportedSyntax(detail: "Invalid markdownlint heading pattern.") }
                let text = String(decoding: bytes.dropFirst(level), as: UTF8.self).trimmingASCIIWhitespace
                if marker == 35 { tokens.append(.exact(level, sensitive ? text : text.lowercased())) }
                else {
                    guard let regex = try? Regex<AnyRegexOutput>(text).matchingSemantics(.unicodeScalar) else {
                        throw LintUnsupportedSyntax(detail: "Unsupported markdownlint heading regular expression.")
                    }
                    tokens.append(.regex(level, sensitive ? regex : regex.ignoresCase()))
                }
            }
        }
        let headings = facts.nodes(.heading).compactMap { index -> (Int, String, SourceRange)? in
            let node = facts.document.nodes[index]
            guard case .heading(let level) = node.data else { return nil }
            let projection = LintProjection(facts.document, node: index)
            let raw = String(decoding: projection.bytes, as: UTF8.self)
            var lines = raw.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "\n" || $0 == "\r" }).map(String.init)
            while lines.last == "" { lines.removeLast() }
            var text = lines.joined(separator: "\n").trimmingASCIIWhitespace
            if text.hasPrefix("#") {
                text = String(text.drop(while: { $0 == "#" })).trimmingASCIIWhitespace
                if let match = text.firstMatch(of: try! Regex<AnyRegexOutput>(#"[ \t]+#+[ \t]*$"#)) {
                    text.removeSubrange(match.range)
                }
            } else if lines.count > 1 { text = lines.dropLast().joined(separator: "\n").trimmingASCIIWhitespace }
            return (level, sensitive ? text : text.lowercased(), node.range)
        }
        func matches(_ token: Token, _ at: Int) -> Bool {
            guard at < headings.count else { return false }
            switch token {
            case .exact(let level, let text): return headings[at].0 == level && headings[at].1.utf8.elementsEqual(text.utf8)
            case .regex(let level, let regex): return headings[at].0 == level && headings[at].1.contains(regex)
            case .any: return true
            default: return false
            }
        }
        var open: [String: Int] = [:], back: [Int: Int] = [:]
        for (index, token) in tokens.enumerated() {
            if case .loop(let name) = token {
                if let start = open.removeValue(forKey: name) { back[index] = start + 1 }
                else { open[name] = index }
            }
        }
        guard open.isEmpty else { throw LintUnsupportedSyntax(detail: "Heading loop markers must be paired.") }
        var p = 0, a = 0, loops = 0
        while p < tokens.count {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            switch tokens[p] {
            case .loop:
                if let target = back[p], a < headings.count,
                   p + 1 == tokens.count || !matches(tokens[p + 1], a) {
                    loops += 1
                    if loops > 1000 { break }
                    p = target
                    continue
                }
                p += 1
                continue
            case .star, .plus:
                if case .plus = tokens[p] {
                    guard a < headings.count else { break }
                    a += 1
                }
                p += 1
                if p < tokens.count {
                    switch tokens[p] { case .star, .plus: continue; default: break }
                }
                while a < headings.count && (p == tokens.count || !matches(tokens[p], a)) {
                    guard !sink.isCancelled() else { throw LintStop.cancelled }
                    a += 1
                }
                continue
            default:
                if matches(tokens[p], a) { p += 1; a += 1; continue }
            }
            break
        }
        if p != tokens.count || a != headings.count || loops > 1000 {
            let source = facts.document.source
            let range = a < headings.count ? headings[a].2 : SourceRange(source.count, source.count)
            try emit(range, setting: setting, sink: &sink,
                     arguments: ["expected": .string(p < patterns.count ? patterns[p] : "<end>")])
        }
    }
}

private extension String {
    var trimmingASCIIWhitespace: String {
        let scalars = unicodeScalars
        let white: (Unicode.Scalar) -> Bool = { [UInt32(32), 9, 10, 13].contains($0.value) }
        return String(String.UnicodeScalarView(scalars.drop(while: white).reversed().drop(while: white).reversed()))
    }
}
