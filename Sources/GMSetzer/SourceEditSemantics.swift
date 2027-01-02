import SetzerSyntax

/// A canonical tree stream: adjacent text leaves coalesce, but structural
/// enter/leave events and reference identities remain distinct. A command may
/// replace only its admitted exact slice with a hole, or omit one wrapper.
internal enum SourceEditSemanticEvent: Equatable {
    case open(NodeData, reference: [UInt8]?, form: Int, fallback: [UInt8]?)
    case close
    case text([UInt8])
    case hole
}

internal enum SourceEditSemantics {
    static func events(_ facts: InlineSourceEditing.Facts, root: Int = 0, unwrapping: Int? = nil,
                       replacements: [Int: [SourceEditSemanticEvent]] = [:],
                       budget: inout DocumentServiceBudget) throws -> [SourceEditSemanticEvent] {
        let doc = facts.document
        var events: [SourceEditSemanticEvent] = [], text: [UInt8] = []
        var pending: [(Int, Bool)] = [(root, false)]
        func flush(_ events: inout [SourceEditSemanticEvent], _ text: inout [UInt8],
                   _ budget: inout DocumentServiceBudget) throws {
            if !text.isEmpty { try budget.emit(); events.append(.text(text)); text = [] }
        }
        while let (i, leaving) = pending.popLast() {
            try budget.visit()
            if leaving {
                try flush(&events, &text, &budget)
                try budget.emit(); events.append(.close); continue
            }
            let node = doc.nodes[i]
            if i != root, let sibling = node.nextSibling { pending.append((sibling, false)) }
            if let replacement = replacements[i] {
                for event in replacement {
                    try budget.step()
                    if case .text(let bytes) = event { try budget.write(bytes.count); text.append(contentsOf: bytes) }
                    else { try flush(&events, &text, &budget); try budget.emit(); events.append(event) }
                }
                continue
            }
            if case .text(let literal) = node.data {
                try budget.write(literal.utf8.count); text.append(contentsOf: literal.utf8); continue
            }
            if i != unwrapping {
                try flush(&events, &text, &budget)
                let (reference, form) = try reference(node: i, facts: facts, budget: &budget)
                try chargePayload(node.data, budget: &budget)
                let fallback = doc.customLeafFallbacks[i]
                if let fallback { try budget.write(fallback.utf8.count) }
                try budget.emit()
                events.append(.open(node.data, reference: reference, form: form, fallback: fallback.map { Array($0.utf8) }))
                pending.append((i, true))
            }
            if let child = node.firstChild { pending.append((child, false)) }
        }
        try flush(&events, &text, &budget)
        return events
    }

    /// Payload comparisons are admitted by size/shape too, including trusted
    /// extension attributes outside the edited region. Avoid recursive walks.
    static func chargePayload(_ data: NodeData, budget: inout DocumentServiceBudget) throws {
        func text(_ value: String?, _ budget: inout DocumentServiceBudget) throws {
            if let value { try budget.step(value.utf8.count) }
        }
        switch data {
        case .code(let value), .htmlInline(let value): try text(value, &budget)
        case .codeBlock(let info, let literal): try text(info, &budget); try text(literal, &budget)
        case .htmlBlock(let block): try text(block.literal, &budget)
        case .link(let destination, let title), .image(let destination, let title):
            try text(destination, &budget); try text(title, &budget)
        case .referenceDefinition(let definition):
            try text(definition.rawLabel, &budget); try text(definition.rawDestination, &budget); try text(definition.rawTitle, &budget)
        case .custom(_, _, let attributes):
            var pending: [(SyntaxValue, Int)] = []
            for (key, value) in attributes { try text(key, &budget); try budget.emit(); pending.append((value, 0)) }
            while let (value, depth) = pending.popLast() {
                try budget.step()
                guard depth <= 64 else {
                    throw DocumentServiceIssue("limit.attributeDepth", "Semantic attributes exceed the comparison depth limit.", status: .limited)
                }
                switch value {
                case .string(let value): try text(value, &budget)
                case .array(let array):
                    try budget.emit(array.count)
                    for child in array { pending.append((child, depth + 1)) }
                case .object(let object):
                    try budget.emit(object.count)
                    for (key, child) in object { try text(key, &budget); pending.append((child, depth + 1)) }
                case .integer, .boolean: break
                }
            }
        case .table(let attributes): try budget.step(attributes.alignments.count)
        default: break
        }
    }

    /// Explicit/collapsed/shortcut reference keys are native byte identities.
    /// Equal destinations alone cannot prove that the same label stayed bound.
    static func reference(node: Int, facts: InlineSourceEditing.Facts,
                          budget: inout DocumentServiceBudget) throws -> ([UInt8]?, Int) {
        let kind = facts.document.nodes[node].kind
        guard kind == .link || kind == .image else { return (nil, 0) }
        let tokens = facts.tokens[node] ?? []
        var labels: [SourceRange] = [], explicit: [SourceRange] = [], components = false, inline = false
        var automatic = false, labelClose: Int?
        for token in tokens {
            try budget.step()
            if token.role == "core.link.destination" { inline = true }
            if token.role == "gfm.autolink" { automatic = true }
            if token.role == "core.link.close" { labelClose = token.range.upperBound }
            if token.role == "core.link.label" { labels.append(token.range) }
            if token.role == "core.link.reference" {
                components = true
                if !token.range.isEmpty { explicit.append(token.range) }
            }
        }
        guard !inline && !automatic else { return (nil, 0) }
        guard !labels.isEmpty, let labelClose,
              components || labelClose == facts.document.nodes[node].range.upperBound else {
            throw InlineSourceEditing.issue("missingBindings", "A link or image requires its native destination or complete reference components.")
        }
        let selected = explicit.isEmpty ? labels : explicit
        var spelling: [UInt8] = []
        for range in selected {
            try budget.write(range.count)
            spelling.append(contentsOf: facts.document.source[range.lowerBound..<range.upperBound])
        }
        let key = InlineDecoding.label(String(decoding: spelling, as: UTF8.self)).bytes
        try budget.write(key.count)
        return (key, components ? (explicit.isEmpty ? 2 : 1) : 3)
    }

    static func equal(_ lhs: [SourceEditSemanticEvent], _ rhs: [SourceEditSemanticEvent],
                      budget: inout DocumentServiceBudget) throws -> Bool {
        guard lhs.count == rhs.count else { return false }
        for i in lhs.indices {
            try budget.step()
            if lhs[i] != rhs[i] { return false }
        }
        try budget.check()
        return true
    }
}
