import SetzerSyntax

/// Anchor identifiers compare their encoded scalars, without Swift String's
/// canonical-equivalence matching. Browsers do not normalise HTML IDs.
private struct LintAnchor: Hashable {
    let bytes: [UInt8]
    init(_ text: String) { bytes = Array(text.utf8) }
    var text: String { String(decoding: bytes, as: UTF8.self) }
}

extension RecommendedRule {
    func links(_ facts: RecommendedFacts, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        if id == .imageAltText {
            for index in facts.nodes(.image) where facts.text(index).isEmpty {
                try emit(facts.document.nodeRange(at: index), setting: setting, sink: &sink)
            }
            for element in facts.html where element.name == "img" {
                if element.attributes["aria-hidden"]?.lowercased() == "true" { continue }
                if element.attributes["alt"]?.isEmpty != false { try emit(element.range, setting: setting, sink: &sink) }
            }
            return
        }
        let links = facts.nodes(.link).filter { index in
            guard id == .linkFragments else { return true }
            if case .link(let destination, _) = facts.document.nodes[index].data { return destination.hasPrefix("#") && destination.count > 1 }
            return false
        }
        guard !links.isEmpty else { return }
        var anchors = Set<LintAnchor>(), foldedAnchors: [LintAnchor: Set<LintAnchor>] = [:]
        if id == .linkFragments {
            for element in facts.html {
                if let value = element.attributes["id"] { anchors.insert(LintAnchor(value)) }
                if element.name == "a", let value = element.attributes["name"] { anchors.insert(LintAnchor(value)) }
            }
            var slugs = Set<LintAnchor>(), suffixes: [LintAnchor: Int] = [:]
            for index in facts.nodes(.heading) {
                let title = facts.text(index)
                let base = Self.slug(title)
                let key = LintAnchor(base)
                var number = suffixes[key] ?? 0
                var slug = number == 0 ? base : base + "-" + String(number)
                while slugs.contains(LintAnchor(slug)) { number += 1; slug = base + "-" + String(number) }
                suffixes[key] = number + 1
                slugs.insert(LintAnchor(slug)); anchors.insert(LintAnchor(slug))
                if let opening = title.lastIndex(of: "{"), title[opening...].hasPrefix("{#"), title.last == "}" {
                    let custom = String(title[title.index(opening, offsetBy: 2)..<title.index(before: title.endIndex)])
                    if !custom.isEmpty, custom.utf8.allSatisfy({ (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 95 }) {
                        anchors.insert(LintAnchor(custom))
                    }
                }
            }
            for anchor in anchors { foldedAnchors[LintAnchor(anchor.text.lowercased()), default: []].insert(anchor) }
        }
        let prohibited = Set(setting.options.strings("prohibited_texts").map(Self.linkWords))
        let ignored = setting.options.text("ignored_pattern")
        let regex = ignored.isEmpty ? nil : try? Regex<AnyRegexOutput>(ignored)
        for index in links {
            guard !sink.isCancelled() else { throw LintStop.cancelled }
            let node = facts.document.nodes[index]
            guard case .link(let destination, _) = node.data else { continue }
            switch id {
            case .emptyLink:
                if destination.isEmpty || destination == "#" { try emit(node.range, setting: setting, sink: &sink) }
            case .descriptiveLinkText:
                guard let label = Self.plainLabel(facts.document, link: index) else { continue }
                let raw = String(decoding: facts.document.source[label.lowerBound..<label.upperBound], as: UTF8.self)
                if prohibited.contains(Self.linkWords(raw)) {
                    try emit(label, setting: setting, sink: &sink, arguments: ["text": .string(facts.text(index))])
                }
            case .linkFragments:
                guard destination.hasPrefix("#"), destination.count > 1 else { continue }
                let fragment = Self.unescapeFragment(String(destination.dropFirst()))
                if let regex, fragment.firstMatch(of: regex) != nil { continue }
                if fragment == "top" || Self.lineFragment(fragment) || anchors.contains(LintAnchor(fragment)) { continue }
                let candidates = foldedAnchors[LintAnchor(fragment.lowercased())] ?? []
                if setting.options.flag("ignore_case") && !candidates.isEmpty { continue }
                var fix: (SourceRange, [UInt8], LintFixSafety)?
                if candidates.count == 1, let target = candidates.first {
                    let raw = LintProjection(facts.document, node: index)
                    let spelling = Array(destination.utf8)
                    let children = facts.document.children(of: index)
                    let contentEnd = children.last.map { facts.document.nodeRange(at: $0).upperBound } ?? node.range.lowerBound
                    if let start = Self.inlineDestination(spelling, in: raw.bytes, after: raw.logical(contentEnd) ?? 0) {
                        fix = (raw.range(start, start + spelling.count), Array(("#" + target.text).utf8), .reviewRequired)
                    }
                }
                try emit(node.range, setting: setting, sink: &sink, arguments: ["fragment": .string(fragment)],
                         fix: fix, consent: fix == nil ? [] : [.linkRewrite])
            default: break
            }
        }
    }

    /// The source range of a bracketed link's text when it holds only text,
    /// emphasis, strikethrough and breaks. Autolinks and labels containing
    /// code, HTML, images or extension nodes are not judged.
    static func plainLabel(_ document: Document, link: Int) -> SourceRange? {
        let node = document.nodes[link]
        guard node.range.lowerBound < document.source.count, document.source[node.range.lowerBound] == 91 else { return nil }
        let children = document.children(of: link)
        guard let first = children.first, let last = children.last else { return nil }
        var pending = children
        while let next = pending.popLast() {
            switch document.nodes[next].data {
            case .text, .softBreak, .hardBreak: break
            case .emphasis, .strong, .strikethrough: pending += document.children(of: next)
            default: return nil
            }
        }
        return SourceRange(document.nodeRange(at: first).lowerBound, document.nodeRange(at: last).upperBound)
    }

    /// Lowercased words of a link text: every scalar that is not a letter or
    /// number separates words, so markup, punctuation and spacing are ignored.
    static func linkWords(_ text: String) -> String {
        var words: [String] = [], word = ""
        for scalar in text.lowercased().unicodeScalars {
            switch scalar.properties.generalCategory {
            case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
                 .decimalNumber, .letterNumber, .otherNumber:
                word.unicodeScalars.append(scalar)
            default:
                if !word.isEmpty { words.append(word); word = "" }
            }
        }
        if !word.isEmpty { words.append(word) }
        return words.joined(separator: " ")
    }

    /// Named native GitHub-style slug profile: lowercase letters/numbers/marks,
    /// underscores and hyphens; each ASCII space or tab becomes a hyphen.
    static func slug(_ text: String) -> String {
        var output = ""
        for scalar in text.lowercased().unicodeScalars {
            if scalar == " " || scalar == "\t" { output += "-"; continue }
            switch scalar.properties.generalCategory {
            case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
                 .decimalNumber, .letterNumber, .otherNumber, .nonspacingMark, .spacingMark, .enclosingMark:
                output.unicodeScalars.append(scalar)
            default:
                if scalar == "-" || scalar == "_" { output.unicodeScalars.append(scalar) }
            }
        }
        return output
    }

    private static func unescapeFragment(_ text: String) -> String {
        let bytes = Array(text.utf8)
        func digit(_ value: UInt8) -> UInt8? {
            if (48...57).contains(value) { return value - 48 }
            if (65...70).contains(value) { return value - 55 }
            if (97...102).contains(value) { return value - 87 }
            return nil
        }
        var result: [UInt8] = [], at = 0
        while at < bytes.count {
            if bytes[at] == 37, at + 2 < bytes.count, let a = digit(bytes[at + 1]), let b = digit(bytes[at + 2]) {
                result.append(a * 16 + b); at += 3
            } else { result.append(bytes[at]); at += 1 }
        }
        return String(decoding: result, as: UTF8.self)
    }

    private static func lineFragment(_ text: String) -> Bool {
        text.wholeMatch(of: /L[0-9]+(?:C[0-9]+)?(?:-L[0-9]+(?:C[0-9]+)?)?/) != nil
    }

    private static func inlineDestination(_ needle: [UInt8], in bytes: [UInt8], after content: Int) -> Int? {
        guard bytes.last == 41 else { return nil }
        var at = content
        while at < bytes.count, bytes[at] != 93 { at += 1 }
        at += 1
        guard at < bytes.count, bytes[at] == 40 else { return nil }
        at += 1
        while at < bytes.count, [UInt8(32), 9, 10, 13].contains(bytes[at]) { at += 1 }
        if at < bytes.count, bytes[at] == 60 { at += 1 }
        guard !needle.isEmpty, needle.count <= bytes.count - at,
              bytes[at..<(at + needle.count)].elementsEqual(needle) else { return nil }
        return at
    }
}
