import SetzerSyntax

extension RecommendedRule {
    func metricFileLength(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let count = source.isEmpty || source == [0xEF, 0xBB, 0xBF] ? 0 : facts.contentLines.count
        let maximum = setting.options.integer("maximum")
        if count > maximum {
            let range = maximum < facts.contentLines.count ? facts.contentLines[maximum].range : SourceRange(source.count, source.count)
            try emit(range, setting: setting, sink: &sink, arguments: ["actual": .integer(count), "maximum": .integer(maximum)])
        }
    }

    func metricTokenBudget(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard !sink.isCancelled() else { throw LintStop.cancelled }
        let source = facts.document.source, count: Int, name: String
        if setting.options.text("mode") == "estimate" {
            let divisor = setting.options.integer("bytes_per_token")
            count = source.count / divisor + (source.count % divisor == 0 ? 0 : 1)
            name = "estimate:utf8-bytes/" + String(divisor)
        } else {
            guard let tokenizer = facts.context.tokenizer, !tokenizer.name.isEmpty else { throw LintUnsupportedSyntax(.missingNamedTokenizer) }
            count = tokenizer.count(source[...]); name = tokenizer.name
            guard count >= 0 else { throw LintUnsupportedSyntax(.negativeTokenizerCount) }
        }
        guard !sink.isCancelled() else { throw LintStop.cancelled }
        let maximum = setting.options.integer("maximum")
        if count > maximum {
            try emit(SourceRange(0, source.count), setting: setting, sink: &sink,
                     arguments: ["actual": .integer(count), "maximum": .integer(maximum), "counter": .string(name)])
        }
    }

    func metricTables(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        for table in facts.nodes(.table) {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[table], rows = facts.document.children(of: table)
            guard case .table(let attributes) = node.data else { continue }
            for (option, unit, count) in [("maximum_columns", "columns", attributes.alignments.count), ("maximum_rows", "body-rows", max(0, rows.count - 1))] {
                let maximum = setting.options.integer(option)
                if maximum > 0, count > maximum { try emit(node.range, setting: setting, sink: &sink, arguments: ["actual": .integer(count), "maximum": .integer(maximum), "unit": .string(unit)]) }
            }
            let maximum = setting.options.integer("maximum_cell_length")
            guard maximum > 0 else { continue }
            for row in rows {
                for cell in facts.document.children(of: row) {
                    guard !sink.isCancelled() else { throw LintStop.cancelled }
                    let count = facts.text(cell).count
                    if count > maximum { try emit(facts.document.nodes[cell].range, setting: setting, sink: &sink,
                                                 arguments: ["actual": .integer(count), "maximum": .integer(maximum), "unit": .string("cell-graphemes")]) }
                }
            }
        }
    }

    func metricEmptySections(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        guard !sink.isCancelled() else { throw LintStop.cancelled }
        guard !facts.nodes(.heading).isEmpty else { return }
        let sections = try facts.metricSections(isCancelled: sink.isCancelled)
        var budget = MetricBudget(isCancelled: sink.isCancelled)
        let subsections = setting.options.flag("include_subsections")
        for section in sections.sections {
            try budget.step()
            if !sections.hasContent(section, subsections: subsections) {
                try emit(facts.document.nodes[section.heading].range, setting: setting, sink: &sink,
                         arguments: ["section": .string(section.title)])
            }
        }
    }

    func metricSections(_ facts: RecommendedFacts, _ metrics: MetricFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        var budget = MetricBudget(isCancelled: sink.isCancelled)
        if id == .requiredHeadings {
            let patterns = setting.options.strings("headings"), sensitive = setting.options.flag("match_case")
            guard !patterns.isEmpty else { return }
            guard patterns.count <= 256, patterns.reduce(0, { $0 + min($1.utf8.count, 16_385) }) <= 16_384 else { throw LintUnsupportedSyntax(.requiredHeadingPatternLimit) }
            var expected: [(Int, [UInt32])?] = []
            for pattern in patterns {
                if pattern == "*" || pattern == "+" { expected.append(nil); continue }
                let bytes = Array(pattern.utf8), hashes = bytes.prefix(while: { $0 == 35 }).count
                guard (1...6).contains(hashes), hashes < bytes.count, bytes[hashes] == 32 else { throw LintUnsupportedSyntax(.invalidRequiredHeadingSyntax) }
                expected.append((hashes, MetricMatcher.scalars(String(decoding: bytes.dropFirst(hashes + 1), as: UTF8.self), sensitive: sensitive)))
            }
            let actual = metrics.sections.map { ($0.level, MetricMatcher.scalars($0.title, sensitive: sensitive)) }
            var a = 0, b = 0, star: Int?, resume = 0
            while b < actual.count {
                try budget.step()
                if a < patterns.count, patterns[a] == "+" || (expected[a].map { $0.0 == actual[b].0 && $0.1 == actual[b].1 } ?? false) { a += 1; b += 1 }
                else if a < patterns.count, patterns[a] == "*" { star = a; resume = b; a += 1 }
                else if let last = star { resume += 1; b = resume; a = last + 1 }
                else { break }
            }
            while a < patterns.count, patterns[a] == "*" { a += 1 }
            if a != patterns.count || b != actual.count {
                let range = b < metrics.sections.count ? facts.document.nodes[metrics.sections[b].heading].range : SourceRange(facts.document.source.count, facts.document.source.count)
                try emit(range, setting: setting, sink: &sink, arguments: ["expected": .string(a < patterns.count ? patterns[a] : "<end>")])
            }
            return
        }
        let subsections = setting.options.flag("include_subsections")
        if id == .maxSectionLength {
            for section in metrics.sections {
                try budget.step()
                let node = facts.document.nodes[section.heading]
                let end = subsections ? section.end : section.directEnd
                let lines = end > section.bodyStart ? metricLineIndex(facts, end - 1) - metricLineIndex(facts, section.bodyStart) + 1 : 0
                let words = metrics.wordCount(metrics.blockRange(section, subsections: subsections))
                for (option, unit, count) in [("maximum_lines", "source-lines", lines), ("maximum_words", "prose-words", words)] {
                    let maximum = setting.options.integer(option)
                    if maximum > 0, count > maximum { try emit(node.range, setting: setting, sink: &sink,
                        arguments: ["section": .string(section.title), "actual": .integer(count), "maximum": .integer(maximum), "unit": .string(unit)]) }
                }
            }
            return
        }
        let required = setting.options.strings("required"), patterns = setting.options.strings("patterns")
        try MetricMatcher.checkSize(patterns)
        let sensitive = setting.options.flag("match_case"), matcher = try MetricMatcher(required, sensitive: sensitive)
        let selected = setting.options.strings("headings")
        try MetricMatcher.checkSize(selected)
        let titles = Set(selected.map { MetricMatcher.scalars($0, sensitive: sensitive) })
        guard !required.isEmpty || !patterns.isEmpty else { return }
        // Validate every glob even when there are no eligible prose blocks.
        for pattern in patterns { _ = try budget.glob(pattern, "", sensitive: sensitive) }
        var matches = Array(repeating: [Int](), count: required.count + patterns.count)
        for (index, block) in metrics.blocks.enumerated() where block.kind != .heading {
            let found = try matcher.matches(block.text, wholeWords: false, budget: &budget)
            for pattern in Set(found.map(\.pattern)).sorted() { matches[pattern].append(index) }
            for (pattern, glob) in patterns.enumerated() where try budget.glob(glob, block.text.text, sensitive: sensitive) { matches[required.count + pattern].append(index) }
        }
        for section in metrics.sections {
            try budget.step()
            if !titles.isEmpty && !titles.contains(MetricMatcher.scalars(section.title, sensitive: sensitive)) { continue }
            let blocks = metrics.blockRange(section, subsections: subsections)
            for (index, values) in matches.enumerated() {
                try budget.step()
                let at = MetricFacts.lowerBound(values, blocks.lowerBound)
                if at == values.count || values[at] >= blocks.upperBound {
                    try emit(facts.document.nodes[section.heading].range, setting: setting, sink: &sink,
                             arguments: ["section": .string(section.title), "required": .string(index < required.count ? required[index] : patterns[index - required.count])])
                }
            }
        }
    }

    func metricLineIndex(_ facts: RecommendedFacts, _ offset: Int) -> Int {
        let lines = facts.lines
        var a = 0, b = lines.count
        while a < b { let mid = (a + b) / 2; if lines[mid].start <= offset { a = mid + 1 } else { b = mid } }
        return max(0, a - 1)
    }

    func metricParagraphBoundaries(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let document = facts.document, source = document.source, lines = facts.lines
        var budget = MetricBudget(isCancelled: sink.isCancelled)
        var prefix = [0]
        for line in lines { prefix.append(prefix.last! + (LintListFacts.blank(facts, line) ? 1 : 0)) }
        var siblings: [Int: [Int]] = [:]
        for paragraph in facts.nodes(.paragraph) {
            let parent = facts.parents[paragraph]
            if siblings[parent] == nil { siblings[parent] = document.children(of: parent) }
        }
        var seen = Set<[Int]>()
        for parent in siblings.keys.sorted() {
            let values = siblings[parent]!
            var ancestor = parent, inList = false
            while ancestor > 0 {
                try budget.step()
                if document.nodes[ancestor].kind == .listItem || document.nodes[ancestor].kind == .taskListItem { inList = true }
                ancestor = facts.parents[ancestor]
            }
            if inList && !setting.options.flag("list_items") { continue }
            for index in values.indices.dropFirst() {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                let prior = document.nodes[values[index - 1]], next = document.nodes[values[index]]
                guard prior.kind == .paragraph || next.kind == .paragraph,
                      prior.kind != NodeKind("frontmatter.block"), next.kind != NodeKind("frontmatter.block"),
                      seen.insert([values[index - 1], values[index]]).inserted else { continue }
                let a = metricLineIndex(facts, max(prior.range.lowerBound, prior.range.upperBound - 1)) + 1
                let b = metricLineIndex(facts, next.range.lowerBound)
                guard b >= a else { continue }
                let count = prefix[b] - prefix[a]
                guard count != 1 else { continue }
                var fix: (SourceRange, [UInt8], LintFixSafety)?
                if count == 0 {
                    let line = lines[b], before = Array(source[line.start..<next.range.lowerBound])
                    if before.allSatisfy({ HeadingATX.space($0) || $0 == 62 }) {
                        var markers = before
                        while markers.last.map(HeadingATX.space) == true { markers.removeLast() }
                        let eol = line.next > line.end ? Array(source[line.end..<line.next]) : metadataEOL(facts)
                        fix = (SourceRange(line.start, line.start), markers + eol, .reviewRequired)
                    }
                } else if count == b - a {
                    let range = SourceRange(lines[a + 1].start, lines[b - 1].next)
                    fix = (range, [], .reviewRequired)
                }
                try emit(next.kind == .paragraph ? next.range : prior.range, setting: setting, sink: &sink,
                         arguments: ["actual": .integer(count)], fix: fix, consent: [.reflow])
            }
        }
    }

    func metricParagraphIndent(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let document = facts.document, source = document.source
        var budget = MetricBudget(isCancelled: sink.isCancelled), baselines: [Int: Int] = [:]
        let hasFootnotes = !facts.nodes(NodeKind("footnotes.definition")).isEmpty
        var footnotes = FootnoteParagraphGeometry(facts)
        for paragraph in facts.nodes(.paragraph) {
            let node = document.nodes[paragraph]
            if hasFootnotes, let prefixes = try footnotes.prefixes(for: paragraph, budget: &budget) {
                let firstLine = facts.line(containing: node.range.lowerBound).start
                for segment in node.sourceSegments where facts.line(containing: segment.lowerBound).start > firstLine {
                    let indent = try footnotes.indentation(prefixes, segment: segment, budget: &budget)
                    guard indent.columns > 0 else { continue }
                    try emit(indent.range, setting: setting, sink: &sink, arguments: ["actual": .integer(indent.columns)],
                             fix: indent.canFix && !indent.range.isEmpty ? (indent.range, [], .reviewRequired) : nil, consent: [.reflow])
                }
                continue
            }
            var ancestor = facts.parents[paragraph], baseline = 0
            while ancestor > 0 {
                try budget.step()
                if document.nodes[ancestor].kind == .listItem || document.nodes[ancestor].kind == .taskListItem {
                    if let cached = baselines[ancestor] { baseline = cached; break }
                    let item = document.nodes[ancestor], line = facts.line(containing: item.range.lowerBound)
                    var at = item.range.lowerBound == 0 && source.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : item.range.lowerBound
                    while at < line.end, HeadingATX.space(source[at]) { try budget.step(); at += 1 }
                    let start = at
                    while at < line.end, (48...57).contains(source[at]), at - start < 9 { at += 1 }
                    let numeric = at > start
                    guard at < line.end, (numeric ? [UInt8(41), 46] : [UInt8(42), 43, 45]).contains(source[at]) else {
                        throw LintUnsupportedSyntax(.missingListMarkerSpelling)
                    }
                    at += 1
                    let afterMarker = at
                    guard at == line.end || HeadingATX.space(source[at]) else {
                        throw LintUnsupportedSyntax(.missingListMarkerSeparator)
                    }
                    while at < line.end, HeadingATX.space(source[at]) { try budget.step(); at += 1 }
                    try budget.step(at - line.start)
                    let markerColumn = LintListFacts.column(source, line: line, to: afterMarker)
                    let padding = LintListFacts.column(source, line: line, to: at) - markerColumn
                    // Empty marker lines and gaps over four columns reserve
                    // one structural padding column, regardless of spelling.
                    baseline = markerColumn + (at == line.end || padding > 4 || padding == 0 ? 1 : padding)
                    baselines[ancestor] = baseline
                    break
                }
                ancestor = facts.parents[ancestor]
            }
            let firstLine = facts.line(containing: node.range.lowerBound).start
            for segment in node.sourceSegments {
                guard !sink.isCancelled() else { throw LintStop.cancelled }
                let line = facts.line(containing: segment.lowerBound)
                guard line.start > firstLine else { continue }
                try budget.step(segment.lowerBound - line.start)
                let actual = LintListFacts.column(source, line: line, to: segment.lowerBound)
                guard actual > baseline else { continue }
                var from = segment.lowerBound
                while from > line.start, HeadingATX.space(source[from - 1]) { from -= 1 }
                // Keep required list indentation and the quote's one optional
                // separator. A tab that straddles the boundary has no proposal.
                if from > line.start, source[from - 1] == 62, from < segment.lowerBound, HeadingATX.space(source[from]) { from += 1 }
                var logical = LintListFacts.column(source, line: line, to: from), physical = 0
                var at = line.start
                while at < from { physical += source[at] == 9 ? 4 - physical % 4 : 1; at += 1 }
                while from < segment.lowerBound, logical < baseline {
                    let width = source[from] == 9 ? 4 - physical % 4 : 1
                    logical += width; physical += width; from += 1
                }
                let range = SourceRange(from, segment.lowerBound)
                try emit(range, setting: setting, sink: &sink, arguments: ["actual": .integer(actual - baseline)],
                         fix: logical == baseline && !range.isEmpty ? (range, [], .reviewRequired) : nil, consent: [.reflow])
            }
        }
    }
}
