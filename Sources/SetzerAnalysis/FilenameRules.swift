import SetzerSyntax

extension ProjectRule {
    func filename(_ key: LintDocumentKey, setting: LintEffectiveRule, sink: inout LintSink) throws {
        let name = Array(key.fileName.utf8), dot = name.lastIndex(of: 46)
        let stem = String(decoding: dot.map { name[..<$0] } ?? name[...], as: UTF8.self)
        let suffix = dot.map { String(decoding: name[($0 + 1)...], as: UTF8.self) } ?? ""
        var invalid = false
        switch id {
        case .allowedDirectories:
            let configured = setting.options.strings("directories")
            try Self.validateList(configured)
            if configured.isEmpty { return }
            let parent = Array(key.rawValue.utf8.split(separator: 47).dropLast().joined(separator: [47]))
            var allowed = false
            for directory in configured {
                let root = directory.utf8.elementsEqual([46])
                guard root || LintDocumentKey(path: directory)?.rawValue.utf8.elementsEqual(directory.utf8) == true else {
                    throw LintUnsupportedSyntax(.invalidRelativeDirectory)
                }
                let bytes = root ? [] : Array(directory.utf8)
                if parent == bytes || (setting.options.flag("recursive") && (bytes.isEmpty || parent.starts(with: bytes + [47]))) { allowed = true }
            }
            invalid = !allowed
        case .fileExtension:
            let allowed = setting.options.strings("extensions")
            try Self.validateList(allowed)
            guard !allowed.isEmpty, allowed.allSatisfy({ !$0.isEmpty && !$0.utf8.contains(46) && !$0.utf8.contains(47) }) else {
                throw LintUnsupportedSyntax(.invalidExtensionSuffix)
            }
            invalid = dot == nil || !allowed.contains { $0.utf8.elementsEqual(suffix.utf8) }
        case .fileNameArticles:
            let articles = setting.options.strings("articles")
            try Self.validateList(articles)
            guard articles.allSatisfy({ !$0.isEmpty }) else { throw LintUnsupportedSyntax(.emptyArticles) }
            let bytes = Array(stem.lowercased().utf8)
            invalid = articles.contains { value in
                let article = Array(value.lowercased().utf8)
                return bytes.count > article.count && bytes.starts(with: article) && [32, 45, 95].contains(bytes[article.count])
            }
        case .fileNameCharacters:
            invalid = stem.isEmpty || stem.unicodeScalars.contains { scalar in
                let n = scalar.value
                if (65...90).contains(n) || (97...122).contains(n) || (48...57).contains(n) || [45, 46, 95].contains(n) { return false }
                guard setting.options.flag("unicode") else { return true }
                switch scalar.properties.generalCategory {
                case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
                     .decimalNumber, .letterNumber, .otherNumber, .nonspacingMark, .spacingMark, .enclosingMark: return false
                default: return true
                }
            }
            if setting.options.flag("portable") {
                invalid = invalid || key.rawValue.split(separator: "/").contains { !Self.portableComponent($0) }
            }
        case .fileNameConsecutiveDashes: invalid = stem.utf8.containsSequence([45, 45])
        case .fileNameOuterDashes: invalid = stem.utf8.first == 45 || stem.utf8.last == 45
        case .fileNameMixedCase:
            let lower = stem.utf8.elementsEqual(stem.lowercased().utf8), upper = stem.utf8.elementsEqual(stem.uppercased().utf8)
            invalid = setting.options.text("style") == "either" ? !(lower || upper) : setting.options.text("style") == "uppercase" ? !upper : !lower
        default: return
        }
        if invalid { try emit(.document, key.rawValue, setting: setting, sink: &sink) }
    }
    static func validateList(_ values: [String]) throws {
        guard values.count <= 256, values.reduce(0, { $0 + $1.utf8.count }) <= 16_384 else {
            throw LintUnsupportedSyntax(.projectOptionListLimit)
        }
    }

    /// Logical spelling checks only; no filesystem lookup or path rewriting.
    private static func portableComponent(_ component: Substring) -> Bool {
        guard let last = component.utf8.last, last != 32, last != 46,
              !component.unicodeScalars.contains(where: {
                  $0.value < 32 || [UInt32(60), 62, 58, 34, 47, 92, 124, 63, 42].contains($0.value)
              }) else { return false }
        var base = component.prefix { $0 != "." }
        while base.last == " " { base = base.dropLast() }
        let folded = String(decoding: base.utf8.map { (97...122).contains($0) ? $0 - 32 : $0 }, as: UTF8.self)
        if ["CON", "PRN", "AUX", "NUL"].contains(folded) { return false }
        if folded.hasPrefix("COM") || folded.hasPrefix("LPT") {
            let scalars = folded.unicodeScalars
            if scalars.count == 4, let suffix = scalars.last,
               (49...57).contains(suffix.value) || [UInt32(185), 178, 179].contains(suffix.value) { return false }
        }
        return true
    }
}

private extension String.UTF8View {
    func containsSequence(_ bytes: [UInt8]) -> Bool {
        var previous: UInt8?
        for byte in self { if previous == bytes[0] && byte == bytes[1] { return true }; previous = byte }
        return false
    }
}
