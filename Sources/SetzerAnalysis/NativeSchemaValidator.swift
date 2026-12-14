import SetzerSyntax

struct NativeSchemaValidator {
    let limits: SchemaValidationLimits
    let isCancelled: @Sendable () -> Bool
    private var remaining = 0
    private var issues: [LintDataIssue] = []
    private struct Stop: Error { let code: LintDataIssueCode }
    init(limits: SchemaValidationLimits, isCancelled: @escaping @Sendable () -> Bool) { self.limits = limits; self.isCancelled = isCancelled }

    private mutating func step(_ count: Int = 1) throws {
        if isCancelled() { throw Stop(code: .cancelled) }
        guard count <= remaining else { throw Stop(code: .limitExceeded) }
        remaining -= count
    }
    private mutating func issue(_ code: LintDataIssueCode, _ path: [String], _ range: SourceRange, _ detail: String) throws {
        guard issues.count < limits.findings else { throw Stop(code: .limitExceeded) }
        issues.append(.init(code, path: path, range: range, detail: detail))
    }
    mutating func validate(_ data: LintMetadataNode, schema: NativeSchemaNode) -> LintSchemaValidationResult {
        remaining = limits.checks
        do {
            // Validate supplied data too: programmatic values must not smuggle
            // duplicate keys, non-finite numbers or excessive depth into lookup.
            var input: [(LintMetadataNode, [String], Int)] = [(data, [], 0)], count = 0, bytes = 0
            while let (node, path, depth) = input.popLast() {
                try step(); count += 1
                guard count <= limits.nodes, depth <= limits.depth else { throw Stop(code: .limitExceeded) }
                switch node.value {
                case .number(let number) where !number.isFinite:
                    try issue(.invalidSyntax, path, node.range, "non-finite supplied value"); throw Stop(code: .invalidSyntax)
                case .string(let text): bytes += text.utf8.count
                case .array(let array):
                    guard array.count <= limits.nodes - count - input.count else { throw Stop(code: .limitExceeded) }
                    input.append(contentsOf: array.enumerated().reversed().map { ($0.element, path + [String($0.offset)], depth + 1) })
                case .object(let members):
                    guard members.count <= limits.nodes - count - input.count else { throw Stop(code: .limitExceeded) }
                    var names = Set<[UInt8]>()
                    for member in members {
                        bytes += member.name.utf8.count
                        if !names.insert(Array(member.name.utf8)).inserted {
                            try issue(.duplicateKey, path + [member.name], member.range, member.name); throw Stop(code: .duplicateKey)
                        }
                    }
                    input.append(contentsOf: members.reversed().map { ($0.node, path + [$0.name], depth + 1) })
                default: break
                }
                guard bytes <= limits.bytes else { throw Stop(code: .limitExceeded) }
            }
            var pending: [(LintMetadataNode, NativeSchemaNode, [String])] = [(data, schema, [])]
            while let (node, rule, path) = pending.popLast() {
                try step()
                let definition = rule.definition, actualType = MetadataSemantics.type(node.value)
                let expected: [String]
                if case .string(let type) = definition["type"] { expected = [type] }
                else { expected = definition.strings("type") }
                if !expected.isEmpty, !expected.contains(actualType), !(actualType == "integer" && expected.contains("number")) {
                    try issue(.type, path, node.range, expected.joined(separator: "|")); continue
                }
                if let enumerations = rule.enumerations {
                    let fingerprint = MetadataSemantics.fingerprint(node.value)
                    try step(fingerprint.count)
                    var matches = false
                    for candidate in enumerations {
                        try step(candidate.count == fingerprint.count ? candidate.count : 1)
                        if candidate == fingerprint { matches = true; break }
                    }
                    if !matches { try issue(.enumeration, path, node.range, "enum") }
                }
                if let number = MetadataSemantics.number(node.value) {
                    for (key, forbidden) in [("minimum", -1), ("maximum", 1)] {
                        if let bound = definition[key], MetadataSemantics.compareNumbers(number, bound) == forbidden { try issue(.range, path, node.range, key) }
                    }
                }
                if case .string(let text) = node.value {
                    try counts(text.count, min: "minLength", max: "maxLength", definition, path, node.range)
                    if case .string(let literal) = definition["literal"], !text.utf8.elementsEqual(literal.utf8) { try issue(.pattern, path, node.range, "literal") }
                    if case .string(let pattern) = definition["glob"], try !glob(pattern, text) { try issue(.pattern, path, node.range, "glob") }
                }
                if case .array(let array) = node.value {
                    try counts(array.count, min: "minItems", max: "maxItems", definition, path, node.range)
                    if let items = rule.items { pending.append(contentsOf: array.enumerated().reversed().map { ($0.element, items, path + [String($0.offset)]) }) }
                }
                if case .object(let members) = node.value {
                    try step(members.count)
                    let byName = Dictionary(uniqueKeysWithValues: members.map { (Array($0.name.utf8), $0) })
                    for required in definition.strings("required") where byName[Array(required.utf8)] == nil {
                        try issue(.required, path + [required], SourceRange(node.range.lowerBound, node.range.lowerBound), required)
                    }
                    for member in members {
                        if let slot = rule.indices[Array(member.name.utf8)] {
                            pending.append((member.node, rule.properties[slot].schema, path + [member.name]))
                        } else if definition["additionalProperties"] == .boolean(false) { try issue(.additional, path + [member.name], member.range, member.name) }
                    }
                    if case .array(let agreements) = definition["agreements"] {
                        for item in agreements {
                            guard case .object(let pair) = item else { continue }
                            let left = pair.strings("left"), right = pair.strings("right")
                            let a = try lookup(node, path: left), b = try lookup(node, path: right)
                            let first = a.map { MetadataSemantics.fingerprint($0.value) }, second = b.map { MetadataSemantics.fingerprint($0.value) }
                            try step((first?.count ?? 0) + (second?.count ?? 0))
                            if first == nil || second == nil || first != second {
                                try issue(.agreement, path, a?.range ?? b?.range ?? node.range,
                                    LintDataIssue.pointer(left) + " = " + LintDataIssue.pointer(right))
                            }
                        }
                    }
                }
            }
            return .init(isComplete: true, stopReason: nil, issues: issues)
        } catch let stop as Stop { return .init(isComplete: false, stopReason: stop.code, issues: issues) }
        catch { return .init(isComplete: false, stopReason: .invalidSyntax, issues: issues) }
    }
    private mutating func counts(_ value: Int, min lower: String, max upper: String, _ rule: LintObject,
                                 _ path: [String], _ range: SourceRange) throws {
        if case .integer(let limit) = rule[lower], value < limit { try issue(.count, path, range, lower + "=" + String(limit)) }
        if case .integer(let limit) = rule[upper], value > limit { try issue(.count, path, range, upper + "=" + String(limit)) }
    }
    private mutating func lookup(_ root: LintMetadataNode, path: [String]) throws -> LintMetadataNode? {
        var current = root
        for segment in path {
            try step()
            switch current.value {
            case .object(let members):
                try step(members.count)
                guard let member = members.first(where: { $0.name.utf8.elementsEqual(segment.utf8) }) else { return nil }
                current = member.node
            case .array(let values):
                guard let index = Int(segment), String(index) == segment, values.indices.contains(index) else { return nil }
                current = values[index]
            default: return nil
            }
        }
        return current
    }
    /// Glob * spans graphemes and ? consumes exactly one. Literal graphemes
    /// match their bytes, so canonically equivalent spellings stay distinct.
    private mutating func glob(_ pattern: String, _ value: String) throws -> Bool {
        let tokens = pattern.map(String.init), text = value.map(String.init)
        var p = 0, t = 0, star: Int?, resume = 0
        while t < text.count {
            try step()
            if p < tokens.count, tokens[p] == "?" || tokens[p].utf8.elementsEqual(text[t].utf8) { p += 1; t += 1 }
            else if p < tokens.count, tokens[p] == "*" { star = p; resume = t; p += 1 }
            else if let last = star { resume += 1; t = resume; p = last + 1 }
            else { return false }
        }
        while p < tokens.count, tokens[p] == "*" { try step(); p += 1 }
        return p == tokens.count
    }
}
