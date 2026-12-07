import SetzerSyntax

private enum GeneratedComparisonStop: Error { case limit }

extension CompletionRule {
    func generated(_ walk: LintWalk, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let facts = walk.recommended
        if id == .tocSync, setting.options.integer("minimum_level") > setting.options.integer("maximum_level") {
            throw LintUnsupportedSyntax(detail: "TOC minimum level exceeds maximum level.")
        }
        let declared = try facts.generatedRegions(isCancelled: sink.isCancelled)
        let kind: LintGeneratedRegionKind = id == .tocSync ? .toc : id == .catalogSync ? .catalog : id == .includeSync ? .include : .build
        let regions = declared.regions.filter { $0.kind == kind }
        if regions.isEmpty {
            if id == .tocSync && setting.options.flag("required") { try emit(.document, "TOC", setting: setting, sink: &sink) }
            return
        }
        let ending = Self.generatedLineEnding(facts.document.source)
        var toc: [UInt8]?, workBytes = 0, entries = 0, incomplete: String?
        for region in regions {
            if sink.isCancelled() { throw LintStop.cancelled }
            do {
                guard region.range.count <= 1_000_000 else { throw LintUnsupportedSyntax(detail: "Generated body exceeds 1000000 source bytes.") }
                let expected: [UInt8]
                var related: [LintLocation] = []
                if kind == .toc {
                    guard region.inputs.isEmpty, region.inputRange == nil, region.contentKey == nil, region.inputSnapshots.isEmpty else {
                        throw LintUnsupportedSyntax(detail: "TOC regions have no external inputs or output receipt.")
                    }
                    if let toc { expected = toc }
                    else {
                        expected = try tocBytes(facts, declared, setting, policy: walk.workspace?.snapshot.slugPolicy ?? .native, ending: ending, isCancelled: sink.isCancelled)
                        toc = expected
                    }
                    if let workspace = walk.workspace, let key = walk.context.key {
                        try workspace.edge(from: key, to: key, kind: .toc, location: .source(region.range))
                    }
                } else {
                    guard let workspace = walk.workspace, let key = walk.context.key else { return }
                    guard Set(region.inputs).count == region.inputs.count else { throw LintUnsupportedSyntax(detail: "Generated region repeats an input key.") }
                    entries += region.inputs.count
                    guard entries <= 100_000 else { throw LintUnsupportedSyntax(detail: "Generated rule exceeds 100000 input visits.") }
                    for input in region.inputs {
                        if sink.isCancelled() { throw LintStop.cancelled }
                        try workspace.edge(from: key, to: input, kind: kind == .catalog ? .catalog : kind == .include ? .include : .build, location: .source(region.range))
                    }
                    if kind == .catalog {
                        guard region.inputRange == nil, region.contentKey == nil, region.inputSnapshots.isEmpty else {
                            throw LintUnsupportedSyntax(detail: "Catalog regions take document keys only.")
                        }
                        var lines: [String] = [], bytes = 0
                        for input in region.inputs {
                            try workspace.poll()
                            guard workspace.byKey[input] != nil else { throw LintUnsupportedSyntax(detail: "Catalog input parse was not supplied: " + input.rawValue) }
                            let source = workspace.facts(input), excluded = try source.generatedRegions(isCancelled: sink.isCancelled).ranges
                            guard let heading = source.nodes(.heading).first(where: { source.parents[$0] == 0 && !excluded.intersects(source.document.nodes[$0].range) }) else {
                                throw LintUnsupportedSyntax(detail: "Catalog input has no top-level title outside generated regions: " + input.rawValue)
                            }
                            let title = try Self.generatedLabel(source.text(heading))
                            let line = "- [" + title + "](" + (try Self.relativeDestination(from: key, to: input)) + ")"
                            bytes += line.utf8.count + ending.count
                            guard bytes <= 1_000_000 else { throw LintUnsupportedSyntax(detail: "Catalog output exceeds 1000000 bytes.") }
                            lines.append(line); related.append(.init(document: input, location: .source(source.document.nodes[heading].range)))
                        }
                        expected = Self.generatedLines(lines, ending: ending)
                    } else if kind == .include {
                        guard region.inputs.count == 1, region.contentKey == nil, region.inputSnapshots.isEmpty else {
                            throw LintUnsupportedSyntax(detail: "Include regions need exactly one current source input.")
                        }
                        let input = region.inputs[0]
                        guard let document = workspace.byKey[input]?.document else { throw LintUnsupportedSyntax(detail: "Include input parse was not supplied: " + input.rawValue) }
                        let range = region.inputRange ?? SourceRange(0, document.source.count)
                        try workspace.validateInputRange(range, key: input)
                        guard range.count <= 1_000_000 else { throw LintUnsupportedSyntax(detail: "Included source slice exceeds 1000000 bytes.") }
                        guard range.count <= (16 << 20) - workBytes,
                              region.range.count <= (16 << 20) - workBytes - range.count else { throw GeneratedComparisonStop.limit }
                        expected = Array(document.source[range.lowerBound..<range.upperBound]); related = [.init(document: input, location: .source(range))]
                    } else {
                        guard region.inputRange == nil, let contentKey = region.contentKey,
                              Set(region.inputSnapshots.keys) == Set(region.inputs) else {
                            throw LintUnsupportedSyntax(detail: "Build regions require output and exact identities for every declared input.")
                        }
                        for input in region.inputs {
                            try workspace.poll()
                            guard workspace.byKey[input] != nil else { throw LintUnsupportedSyntax(detail: "Build input parse was not supplied: " + input.rawValue) }
                            let identity = workspace.identity(input)
                            try workspace.poll()
                            guard identity == region.inputSnapshots[input] else { throw LintUnsupportedSyntax(detail: "Build receipt input is stale: " + input.rawValue) }
                        }
                        guard let output = workspace.snapshot.generatedContent[contentKey] else { throw LintUnsupportedSyntax(detail: "Build output bytes were not supplied: " + contentKey.rawValue) }
                        guard output.count <= 1_000_000 else { throw LintUnsupportedSyntax(detail: "Build output exceeds 1000000 bytes.") }
                        expected = output
                        related = region.inputs.map { .init(document: $0, location: .document) }
                    }
                }
                guard expected.count <= (16 << 20) - workBytes,
                      region.range.count <= (16 << 20) - workBytes - expected.count else { throw GeneratedComparisonStop.limit }
                workBytes += expected.count + region.range.count
                if !facts.document.source[region.range.lowerBound..<region.range.upperBound].elementsEqual(expected) {
                    try emit(.source(region.range), kind.rawValue, setting: setting, related: related, sink: &sink)
                }
            } catch GeneratedComparisonStop.limit {
                throw LintUnsupportedSyntax(detail: "Generated comparison exceeds 16 MiB per rule and document.")
            } catch let problem as LintUnsupportedSyntax { incomplete = problem.detail }
        }
        if let incomplete { throw LintUnsupportedSyntax(detail: incomplete) }
    }

    private func tocBytes(_ facts: RecommendedFacts, _ declared: GeneratedRegionFacts, _ setting: LintEffectiveRule,
                          policy: LintSlugPolicy, ending: [UInt8], isCancelled: @escaping @Sendable () -> Bool) throws -> [UInt8] {
        let anchors = try LintHeadingAnchors(facts, policy: policy, excluding: declared.ranges, isCancelled: isCancelled)
        guard anchors.complete else { throw LintUnsupportedSyntax(detail: "TOC slug policy declined a heading.") }
        let minimum = setting.options.integer("minimum_level"), maximum = setting.options.integer("maximum_level")
        var lines: [String] = [], bytes = 0
        for index in facts.nodes(.heading) where !declared.ranges.intersects(facts.document.nodes[index].range) {
            if isCancelled() { throw LintStop.cancelled }
            guard case .heading(let level) = facts.document.nodes[index].data, level >= minimum && level <= maximum else { continue }
            guard let slug = anchors.headings[index], !slug.isEmpty else { throw LintUnsupportedSyntax(detail: "TOC heading has no nonempty slug.") }
            let line = String(repeating: "  ", count: level - minimum) + "- [" + (try Self.generatedLabel(facts.text(index))) + "](#" + Self.encodeDestination(slug) + ")"
            bytes += line.utf8.count + ending.count
            guard lines.count < 100_000, bytes <= 1_000_000 else { throw LintUnsupportedSyntax(detail: "TOC output exceeds 100000 entries or 1000000 bytes.") }
            lines.append(line)
        }
        return Self.generatedLines(lines, ending: ending)
    }
    static func generatedLineEnding(_ source: [UInt8]) -> [UInt8] {
        for (index, byte) in source.enumerated() {
            if byte == 10 { return [10] }
            if byte == 13 { return index + 1 < source.count && source[index + 1] == 10 ? [13, 10] : [13] }
        }
        return [10]
    }
    static func generatedLines(_ lines: [String], ending: [UInt8]) -> [UInt8] {
        guard !lines.isEmpty else { return [] }
        return Array(lines.map { Array($0.utf8) }.joined(separator: ending)) + ending
    }
    static func generatedLabel(_ title: String) throws -> String {
        guard title.utf8.count <= 16_384 else { throw LintUnsupportedSyntax(detail: "Generated label exceeds 16384 bytes.") }
        let bytes = Array(title.utf8.split(whereSeparator: { [UInt8(32), 9, 10, 13].contains($0) }).joined(separator: [32]))
        guard !bytes.isEmpty, !bytes.contains(where: { $0 < 32 || $0 == 127 }) else { throw LintUnsupportedSyntax(detail: "Generated label is empty or contains controls.") }
        var output: [UInt8] = []
        for byte in bytes {
            if (33...47).contains(byte) || (58...64).contains(byte) || (91...96).contains(byte) || (123...126).contains(byte) { output.append(92) }
            output.append(byte)
        }
        return String(decoding: output, as: UTF8.self)
    }
    static func encodeDestination(_ text: String, path: Bool = false) -> String {
        let digits = Array("0123456789ABCDEF".utf8)
        var bytes: [UInt8] = []
        for byte in text.utf8 {
            if (65...90).contains(byte) || (97...122).contains(byte) || (48...57).contains(byte) || [45, 46, 95, 126].contains(byte) || (path && byte == 47) { bytes.append(byte) }
            else { bytes.append(contentsOf: [37, digits[Int(byte >> 4)], digits[Int(byte & 15)]]) }
        }
        return String(decoding: bytes, as: UTF8.self)
    }
    static func relativeDestination(from source: LintDocumentKey, to target: LintDocumentKey) throws -> String {
        guard !source.rawValue.utf8.contains(where: { $0 < 32 || $0 == 127 }), !target.rawValue.utf8.contains(where: { $0 < 32 || $0 == 127 }) else {
            throw LintUnsupportedSyntax(detail: "Generated paths cannot contain controls.")
        }
        let parent = source.rawValue.utf8.split(separator: 47).dropLast().map(Array.init), parts = target.rawValue.utf8.split(separator: 47).map(Array.init)
        var common = 0
        while common < min(parent.count, parts.count - 1), parent[common] == parts[common] { common += 1 }
        let path = String(repeating: "../", count: parent.count - common) + String(decoding: Array(parts.dropFirst(common).joined(separator: [47])), as: UTF8.self)
        return encodeDestination(path, path: true)
    }
}
