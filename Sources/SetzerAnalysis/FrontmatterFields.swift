import SetzerSyntax

extension RecommendedRule {
    func metadataFields(_ facts: RecommendedFacts, _ view: NativeMetadataView, _ setting: LintEffectiveRule, _ sink: inout LintSink) throws {
        if id == .frontmatterRequiredFields {
            var defaults: [[[UInt8]]: String] = [:]
            if case .array(let array) = setting.options["defaults"] {
                for value in array {
                    guard case .object(let pair) = value, case .string(let name) = pair["field"], case .string(let text) = pair["value"] else { continue }
                    let path = try NativeMetadataView.path(name)
                    let identity = path.map { Array($0.utf8) }
                    guard !path.isEmpty, defaults[identity] == nil else { throw LintUnsupportedSyntax(detail: "Duplicate or root metadata default.") }
                    defaults[identity] = text
                }
            }
            let paths = try setting.options.strings("fields").map { ($0, try NativeMetadataView.path($0)) }
            guard paths.allSatisfy({ !$0.1.isEmpty }) else { throw LintUnsupportedSyntax(detail: "A required field cannot be the metadata root.") }
            for (name, path) in paths {
                let index = view.lookup(path)
                if let index, setting.options.flag("allow_empty") || !Self.emptyMetadata(view.fields[index].node.value) { continue }
                let range = index.map { view.fields[$0].node.range } ?? view.fields[0].node.range
                let fix = defaults[path.map { Array($0.utf8) }].flatMap { metadataStringFix($0, index: index, path: path, facts: facts, view: view) }
                try emit(range, setting: setting, sink: &sink, arguments: ["field": .string(name)], fix: fix)
            }
            return
        }
        if id == .frontmatterTitle || id == .frontmatterTimestamp || id == .frontmatterTitleAlias {
            let name = setting.options.text("key"), path = try NativeMetadataView.path(name)
            guard !path.isEmpty else { throw LintUnsupportedSyntax(detail: "A title/timestamp field cannot be the metadata root.") }
            let expected = id == .frontmatterTimestamp ? facts.context.expectedTimestamp : facts.context.expectedTitle
            guard let expected, !expected.isEmpty else { throw LintUnsupportedSyntax(detail: "A nonempty host title/timestamp is required.") }
            let index = view.lookup(path), field = index.map { view.fields[$0] }
            let range = field?.node.range ?? view.fields[0].node.range
            var consent: Set<LintFixConsent> = id == .frontmatterTimestamp ? [.clockEdit] : []
            var fix: (SourceRange, [UInt8], LintFixSafety)?
            if id == .frontmatterTitleAlias {
                let old: [String]
                if let field {
                    switch field.node.value {
                    case .string(let text): old = [text]
                    case .array(let array):
                        old = array.compactMap { if case .string(let text) = $0.value { text } else { nil } }
                        guard old.count == array.count else { throw LintUnsupportedSyntax(detail: "Aliases must be strings.") }
                    default: throw LintUnsupportedSyntax(detail: "Aliases must be a string or string array.")
                    }
                } else { old = [] }
                let sensitive = setting.options.flag("case_sensitive")
                if old.contains(where: { Array((sensitive ? $0 : $0.lowercased()).utf8) == Array((sensitive ? expected : expected.lowercased()).utf8) }) { return }
                if expected.utf8.count <= 4096 {
                    let value = LintMetadataValue.array((old + [expected]).map { .init(.string($0), range: range) })
                    let bytes = NativeMetadataView.serialized(value)
                    if let field, ![LintMetadataStyle.literalBlock, .foldedBlock].contains(field.node.style),
                       !facts.document.source[range.lowerBound..<range.upperBound].contains(35), bytes.count <= 4096 {
                        fix = (range, bytes, .reviewRequired)
                    } else if field == nil { fix = metadataInsert(bytes, path: path, facts: facts, view: view) }
                }
            } else {
                if let field, case .string(let old) = field.node.value {
                    if old.utf8.elementsEqual(expected.utf8) { return }
                    if id == .frontmatterTitle, old.lowercased().utf8.elementsEqual(expected.lowercased().utf8) { consent.insert(.caseChange) }
                }
                fix = metadataStringFix(expected, index: index, path: path, facts: facts, view: view)
            }
            try emit(range, setting: setting, sink: &sink, arguments: ["field": .string(name)], fix: fix, consent: consent)
            return
        }
        let selected = try view.selected(setting.options.strings("keys"))
        let indices = view.fields.indices.filter { selected?.contains($0) ?? true }
        if id == .frontmatterTagFormat {
            var scalars: [Int] = []
            for index in indices {
                switch view.fields[index].node.value {
                case .string: scalars.append(index)
                case .array(let array):
                    guard array.allSatisfy({ if case .string = $0.value { true } else { false } }) else { throw LintUnsupportedSyntax(detail: "Tags must be strings.") }
                    scalars.append(contentsOf: array.indices.compactMap { view.lookup(view.fields[index].path + [String($0)]) })
                default: throw LintUnsupportedSyntax(detail: "Tags must be a string or string array.")
                }
            }
            for index in Set(scalars).sorted() {
                let field = view.fields[index]
                guard case .string(let text) = field.node.value else { continue }
                let base = String(decoding: text.utf8.drop(while: { $0 == 35 }), as: UTF8.self)
                let wanted = setting.options.text("style") == "hash" ? "#" + base : base
                guard !text.utf8.elementsEqual(wanted.utf8) else { continue }
                let fix = base.isEmpty ? nil : metadataStringFix(wanted, index: index, path: field.path, facts: facts, view: view)
                try emit(field.node.range, setting: setting, sink: &sink, fix: fix)
            }
        } else if id == .frontmatterValueEscaping {
            var first: LintMetadataStyle?
            for index in indices {
                let field = view.fields[index]
                guard case .string(let text) = field.node.value, field.node.style != .literalBlock, field.node.style != .foldedBlock else { continue }
                if first == nil { first = field.node.style }
                let option = setting.options.text("style")
                let wanted: LintMetadataStyle = option == "consistent" ? first! : option == "plain" ? .plain : option == "single" ? .singleQuoted : .doubleQuoted
                guard wanted != field.node.style else { continue }
                let bytes: [UInt8]?
                switch wanted {
                case .plain:
                    // A plain scalar in a flow container has additional syntax
                    // delimiters. Never strip quotes based on a block-only probe.
                    let flow = field.parent.map { view.fields[$0].node.style == .flow } ?? false
                    bytes = Self.metadataPlain(text, flow: flow, format: view.metadata?.format) ? Array(text.utf8) : nil
                    if bytes == nil { continue }
                case .singleQuoted:
                    if text.utf8.contains(where: { $0 < 32 || $0 == 127 }) { bytes = nil }
                    else if view.metadata?.format == "toml" { bytes = text.contains("'") ? nil : [39] + Array(text.utf8) + [39] }
                    else { bytes = [39] + text.utf8.flatMap { $0 == 39 ? [UInt8(39), 39] : [$0] } + [39] }
                default: bytes = NativeMetadataView.quoted(text)
                }
                try emit(field.node.range, setting: setting, sink: &sink, arguments: ["style": .string(wanted.rawValue)],
                    fix: bytes.flatMap { $0.count <= 4096 ? (field.node.range, $0, .reviewRequired) : nil })
            }
        }
    }

    private static func emptyMetadata(_ value: LintMetadataValue) -> Bool {
        switch value {
        case .null: true
        case .string(let text): text.allSatisfy(\.isWhitespace)
        case .array(let array): array.isEmpty
        case .object(let members): members.isEmpty
        default: false
        }
    }

    private func metadataStringFix(_ value: String, index: Int?, path: [String], facts: RecommendedFacts, view: NativeMetadataView) -> (SourceRange, [UInt8], LintFixSafety)? {
        guard value.utf8.count <= 4096 else { return nil }
        let bytes = NativeMetadataView.quoted(value)
        if let index {
            let node = view.fields[index].node
            guard [.plain, .singleQuoted, .doubleQuoted].contains(node.style) else { return nil }
            let replacement = node.range.isEmpty ? [32] + bytes : bytes
            guard replacement.count <= 4096 else { return nil }
            return (node.range, replacement, .reviewRequired)
        }
        return metadataInsert(bytes, path: path, facts: facts, view: view)
    }

    private func metadataInsert(_ bytes: [UInt8], path: [String], facts: RecommendedFacts, view: NativeMetadataView) -> (SourceRange, [UInt8], LintFixSafety)? {
        guard path.count == 1, path[0].utf8.count <= 4096 else { return nil }
        let eol = metadataEOL(facts)
        var insertion: Int, replacement: [UInt8]
        if let metadata = view.metadata {
            guard metadata.root.style == .block, metadata.format == "yaml" else { return nil }
            // TOML's trailing section can change an appended key's meaning.
            // YAML edge bytes remain verbatim; insert before the closing fence.
            insertion = metadata.contentRange.upperBound
            let prefix: [UInt8] = insertion > metadata.contentRange.lowerBound && ![UInt8(10), 13].contains(facts.document.source[insertion - 1]) ? eol : []
            replacement = prefix + NativeMetadataView.quoted(path[0]) + [58, 32] + bytes + eol
        } else {
            insertion = view.fields[0].node.range.lowerBound
            replacement = Array("---".utf8) + eol + NativeMetadataView.quoted(path[0]) + [58, 32] + bytes + eol + Array("---".utf8) + eol + eol
        }
        guard replacement.count <= 4096 else { return nil }
        return (SourceRange(insertion, insertion), replacement, .reviewRequired)
    }

    private static func metadataPlain(_ text: String, flow: Bool, format: String?) -> Bool {
        guard format == "yaml", !text.isEmpty, text.utf8.count <= 4096,
              !text.utf8.contains(where: { $0 < 32 || $0 == 127 }),
              text.first?.isWhitespace == false, text.last?.isWhitespace == false,
              !"!&*{}[],#|>@`\"'%".contains(text.first!),
              !text.contains(": "), !text.hasSuffix(":"), !text.contains(" #"),
              !(flow && text.utf8.contains(where: { [UInt8(44), 91, 93, 123, 125].contains($0) })) else { return false }
        if ["-", "?", ":"].contains(String(text.first!)), text.count == 1 || text.dropFirst().first?.isWhitespace == true { return false }
        var parser = ConfigurationYAML(bytes: Array(("value: " + text + "\n").utf8), maximumDepth: 4, preserveMembers: true)
        guard let parsed = try? parser.parse(), case .object(let members) = parsed.value, members.count == 1,
              case .string(let decoded) = members[0].node.value else { return false }
        return decoded.utf8.elementsEqual(text.utf8)
    }
}
