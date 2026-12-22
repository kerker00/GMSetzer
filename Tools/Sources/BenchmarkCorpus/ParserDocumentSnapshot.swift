import GMSetzer

/// Versioned, exact-byte field inventory for untimed parser equivalence checks.
/// Reuses the report encoder, but includes all public document payload fields.
public struct ParserDocumentSnapshot {
    private let encoded: LintReportSnapshot
    public var bytes: [UInt8] { encoded.bytes }
    public func firstDifference(from other: Self) -> String? { encoded.firstDifference(from: other.encoded) }
    public init(_ document: Document) {
        var e = LintReportEncoder()
        e.text("parser-document-v1", "schema")
        e.raw(document.source, "source")
        e.integer(Int(document.renderingPolicy.rawValue), "renderingPolicy")
        e.list(document.nodes, "nodes") { e, node, p in
            e.text(node.kind.name, p + ".kind"); e.range(node.range, p + ".range")
            e.list(node.sourceSegments, p + ".segments") { $0.range($1, $2) }
            e.optional(node.firstChild, p + ".firstChild") { $0.integer($1, $2) }
            e.optional(node.nextSibling, p + ".nextSibling") { $0.integer($1, $2) }
            e.parserData(node.data, p + ".data")
        }
        e.optional(document.tokens, "tokens") { e, tokens, p in
            e.list(tokens, p) { e, token, p in
                e.text(token.role, p + ".role"); e.range(token.range, p + ".range"); e.integer(token.owner, p + ".owner")
            }
        }
        e.list(document.customLeafFallbacks.keys.sorted(), "fallbacks") { e, key, p in
            e.integer(key, p + ".node"); e.text(document.customLeafFallbacks[key]!, p + ".text")
        }
        e.list(document.diagnostics, "diagnostics") { e, diagnostic, p in
            e.range(diagnostic.range, p + ".range")
            switch diagnostic.code {
            case .invalidExtensionResult(let owner): e.text("invalidExtensionResult", p + ".code"); e.text(owner, p + ".owner")
            case .extensionFinding(let owner, let code, let message):
                e.text("extensionFinding", p + ".code"); e.text(owner, p + ".owner")
                e.text(code, p + ".findingCode"); e.text(message, p + ".message")
            case .nestingLimitExceeded(let depth): e.text("nestingLimitExceeded", p + ".code"); e.integer(depth, p + ".depth")
            }
        }
        encoded = LintReportSnapshot(fields: e.fields)
    }
}

extension LintReportEncoder {
    mutating func parserData(_ data: NodeData, _ p: String) {
        // Node kind above distinguishes every semantic case. Enumerations with
        // no payload use their fixed spelling; no reflection of arbitrary data.
        switch data {
        case .document, .paragraph, .softBreak, .hardBreak, .emphasis, .strong,
             .thematicBreak, .blockQuote, .listItem, .strikethrough: break
        case .heading(let level): integer(level, p + ".level")
        case .text(let s), .code(let s), .htmlInline(let s): text(s, p + ".literal")
        case .link(let destination, let title), .image(let destination, let title):
            text(destination, p + ".destination"); optional(title, p + ".title") { $0.text($1, $2) }
        case .codeBlock(let info, let literal):
            optional(info, p + ".info") { $0.text($1, $2) }; text(literal, p + ".literal")
        case .referenceDefinition(let r):
            text(r.rawLabel, p + ".rawLabel"); text(r.rawDestination, p + ".rawDestination")
            optional(r.rawTitle, p + ".rawTitle") { $0.text($1, $2) }
        case .list(let list):
            raw([list.isTight ? 1 : 0], p + ".isTight")
            switch list.style {
            case .bullet(let marker): text("bullet", p + ".style"); integer(Int(marker), p + ".marker")
            case .ordered(let start, let delimiter): text("ordered", p + ".style"); integer(start, p + ".start"); integer(Int(delimiter), p + ".delimiter")
            }
        case .htmlBlock(let h): text(String(describing: h.kind), p + ".kind"); text(h.literal, p + ".literal")
        case .table(let t): list(t.alignments, p + ".alignments") { $0.text(String(describing: $1), $2) }
        case .tableRow(let header): raw([header ? 1 : 0], p + ".isHeader")
        case .tableCell(let alignment): text(String(describing: alignment), p + ".alignment")
        case .taskListItem(let checked): raw([checked ? 1 : 0], p + ".checked")
        case .custom(let kind, let role, let attributes):
            text(kind.name, p + ".kind"); text(String(describing: role), p + ".role"); object(attributes, p + ".attributes")
        }
    }
}
