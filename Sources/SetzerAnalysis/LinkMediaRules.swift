import SetzerSyntax

extension RecommendedRule {
    func mediaDetails(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        let source = facts.document.source
        let includesDefinitions = [.linkTitleStyle, .linkDestinationWhitespace, .linkConfusables].contains(id)
        let values = (facts.linkSource.media + (includesDefinitions ? facts.linkSource.definitions : [])).sorted {
            facts.document.nodeRange(at: $0.node).lowerBound < facts.document.nodeRange(at: $1.node).lowerBound
        }
        let labels = id == .referenceLikeURL ? Set(facts.references.definitions.map(\.label)) : []
        let confusables = id == .linkConfusables ? setting.options.strings("characters") : []
        // The finite built-in warning list has no canonical ASCII equivalent.
        // Custom patterns retain String's canonical-equivalence search.
        let defaultConfusables = confusables == Self.linkConfusableCharacters
        var firstMarker: UInt8?
        for value in values {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[value.node], bytes = value.projection.bytes
            switch id {
            case .linkImageStyle:
                guard value.style != "bare" else { continue }
                let destination = Self.linkDestination(node.data)
                let urlInline = value.style == "inline" && node.kind == .link && Self.http(destination)
                    && Array(facts.text(value.node).utf8) == Array(destination.utf8) && Self.linkTitle(node.data) == nil
                let style = !setting.options.flag(value.style) ? value.style : urlInline && !setting.options.flag("url_inline") ? "url_inline" : nil
                if let style { try emit(node.range, setting: setting, sink: &sink, arguments: ["style": .string(style)]) }
            case .shortcutReference:
                if value.style == "shortcut" { try emit(node.range, setting: setting, sink: &sink) }
            case .unneededFullReference:
                if value.style == "full", let label = value.label, let reference = value.reference,
                   InlineDecoding.label(value.text(label)) == InlineDecoding.label(value.text(reference)) {
                    try emit(value.range(reference), setting: setting, sink: &sink,
                        fix: value.direct(reference) ? (value.range(reference), [], .reviewRequired) : nil)
                }
            case .linkTextWhitespace:
                guard node.kind == .link, let label = value.label else { continue }
                var start = label.lowerBound, end = label.upperBound
                while start < label.upperBound, LintLinkSource.white(bytes[start]) { start += 1 }
                while end > label.lowerBound, LintLinkSource.white(bytes[end - 1]) { end -= 1 }
                let gaps = [label.lowerBound..<start, end..<label.upperBound].filter { !$0.isEmpty }
                let unique = Array(Set(gaps)).sorted { $0.lowerBound < $1.lowerBound }
                let edits = unique.filter(value.direct).map { part in
                    let range = value.range(part)
                    return SuggestedEdit(range: range, expected: Array(source[range.lowerBound..<range.upperBound]), replacement: [])
                }
                for gap in gaps {
                    let range = value.range(gap), paired = edits.filter { $0.range != range }
                    let canFix = edits.count == unique.count
                    try emit(range, setting: setting, sink: &sink, fix: canFix ? (range, [], .reviewRequired) : nil,
                             additionalEdits: canFix ? paired : [])
                }
            case .linkTitleStyle:
                guard let title = value.title, let actual = value.titleMarker else { continue }
                if firstMarker == nil { firstMarker = actual }
                let style = setting.options.text("style"), expected: UInt8 = style == "double" ? 34 : style == "single" ? 39 : style == "parenthesis" ? 40 : firstMarker!
                guard actual != expected else { continue }
                let close: UInt8 = expected == 40 ? 41 : expected
                let canFix = !bytes[title].contains(expected) && !bytes[title].contains(close)
                let opening = value.projection.range(title.lowerBound - 1, title.lowerBound)
                let closing = value.projection.range(title.upperBound, title.upperBound + 1)
                try emit(opening, setting: setting, sink: &sink, arguments: ["style": .string(style)],
                    fix: canFix ? (opening, [expected], .reviewRequired) : nil,
                    additionalEdits: canFix ? [.init(range: closing, expected: Array(source[closing.lowerBound..<closing.upperBound]), replacement: [close])] : [])
            case .linkDestinationWhitespace, .linkConfusables:
                // Reference forms share their definition's destination, which is reported once there.
                guard !["full", "collapsed", "shortcut"].contains(value.style) else { continue }
                let decoded = Self.percentDecoded(Self.linkDestination(node.data))
                let range = value.destination.map(value.range) ?? node.range
                if id == .linkDestinationWhitespace {
                    guard decoded.first?.isWhitespace == true || decoded.last?.isWhitespace == true else { continue }
                    var fix: (SourceRange, [UInt8], LintFixSafety)?
                    if let part = value.destination, value.direct(part) {
                        var start = part.lowerBound, end = part.upperBound
                        while start < end, LintLinkSource.white(bytes[start]) { start += 1 }
                        while end > start, LintLinkSource.white(bytes[end - 1]) { end -= 1 }
                        if start != part.lowerBound || end != part.upperBound { fix = (range, Array(bytes[start..<end]), .reviewRequired) }
                    }
                    try emit(range, setting: setting, sink: &sink, fix: fix, consent: fix == nil ? [] : [.linkRewrite])
                } else {
                    if defaultConfusables && decoded.utf8.allSatisfy({ $0 < 128 }) { continue }
                    if confusables.contains(where: { !$0.isEmpty && decoded.contains($0) }) {
                        try emit(range, setting: setting, sink: &sink)
                    }
                }
            case .referenceLikeURL:
                if value.style == "inline", let destination = value.destination,
                   labels.contains(InlineDecoding.label(Self.linkDestination(node.data))) {
                    try emit(value.range(destination), setting: setting, sink: &sink)
                }
            default: break
            }
        }
    }

    static func linkDestination(_ data: NodeData) -> String {
        switch data {
        case .link(let destination, _), .image(let destination, _): destination
        case .referenceDefinition(let value): InlineDecoding.decode(Array(value.rawDestination.utf8))
        default: ""
        }
    }
    private static func linkTitle(_ data: NodeData) -> String? {
        switch data {
        case .link(_, let title), .image(_, let title): title
        default: nil
        }
    }
    static func http(_ value: String) -> Bool {
        let lower = asciiLowercased(value)
        return lower.hasPrefix("http://") || lower.hasPrefix("https://")
    }
    static func percentDecoded(_ value: String) -> String {
        let bytes = Array(value.utf8)
        var output: [UInt8] = [], at = 0
        func digit(_ b: UInt8) -> UInt8? { (48...57).contains(b) ? b - 48 : (65...70).contains(b) ? b - 55 : (97...102).contains(b) ? b - 87 : nil }
        while at < bytes.count {
            if bytes[at] == 37, at + 2 < bytes.count, let a = digit(bytes[at + 1]), let b = digit(bytes[at + 2]) { output.append(a * 16 + b); at += 3 }
            else { output.append(bytes[at]); at += 1 }
        }
        return String(decoding: output, as: UTF8.self)
    }
}
