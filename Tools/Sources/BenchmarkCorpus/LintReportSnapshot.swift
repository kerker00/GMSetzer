import GMSetzer

/// Exact diagnostic output oracle for development probes. Never used in timed
/// iterations. Every string is compared as UTF-8, including dictionary keys.
public struct LintReportSnapshot: Sendable {
    public enum Failure: Error { case unsupportedErrorType }
    struct Field: Sendable {
        let path: String
        let type: UInt8
        let value: [UInt8]
    }
    let fields: [Field]

    /// Unknown thrown types must be audited instead of compared by display text.
    public init(error: any Error) throws {
        var e = LintReportEncoder()
        switch error {
        case let error as DiagnosticError:
            e.text("DiagnosticError", "error.type")
            let code: String
            switch error {
            case .invalidIdentifier: code = "invalidIdentifier"
            case .invalidLocation: code = "invalidLocation"
            case .emptyFix: code = "emptyFix"
            case .invalidEdit: code = "invalidEdit"
            case .overlappingEdits: code = "overlappingEdits"
            case .staleEdit: code = "staleEdit"
            }
            e.text(code, "error.code")
        case let error as LintWorkspaceError:
            e.text("LintWorkspaceError", "error.type"); e.text(error.code.rawValue, "error.code")
            e.message(error.message, "error.message"); e.text(error.detail, "error.detail")
        default: throw Failure.unsupportedErrorType
        }
        fields = e.fields
    }

    public init(_ report: LintReport) {
        var encoder = LintReportEncoder()
        encoder.report(report, "report")
        fields = encoder.fields
    }

    public init(_ report: WorkspaceLintReport) {
        var e = LintReportEncoder()
        e.text(report.completeness.rawValue, "workspace.completeness")
        e.list(report.documents, "workspace.documents") { e, item, p in
            e.text(item.key.rawValue, p + ".key"); e.report(item.report, p + ".report")
        }
        e.list(report.crossDocumentFindings, "workspace.crossDocumentFindings") { e, item, p in
            e.finding(item.finding, p + ".finding"); e.location(item.location, p + ".location")
            e.list(item.related, p + ".related") { $0.location($1, $2) }
        }
        e.list(report.dependencies, "workspace.dependencies") { e, item, p in
            e.text(item.source.rawValue, p + ".source"); e.text(item.target.rawValue, p + ".target")
            e.text(item.kind.rawValue, p + ".kind")
            e.optional(item.sourceRange, p + ".sourceRange") { $0.range($1, $2) }
        }
        e.list(report.codedIssues, "workspace.codedIssues") { e, item, p in
            e.text(item.code.rawValue, p + ".code"); e.message(item.message, p + ".message")
        }
        e.list(report.issues, "workspace.issues") { $0.text($1, $2) }
        fields = e.fields
    }

    init(fields: [Field]) { self.fields = fields }

    /// Schema version followed by typed, length-prefixed path/value records.
    public var bytes: [UInt8] {
        var result: [UInt8] = [1]
        for field in fields {
            let path = Array(field.path.utf8)
            result += LintReportEncoder.word(UInt64(path.count)); result += path
            result.append(field.type)
            result += LintReportEncoder.word(UInt64(field.value.count)); result += field.value
        }
        return result
    }

    /// First differing field, preserving array order and exact byte spelling.
    public func firstDifference(from other: Self) -> String? {
        for (a, b) in zip(fields, other.fields) {
            if !a.path.utf8.elementsEqual(b.path.utf8) { return a.path + " (field path)" }
            if a.type != b.type || !a.value.elementsEqual(b.value) { return a.path }
        }
        return fields.count == other.fields.count ? nil : "field count"
    }
}

/// Explicit field inventory: no reflection, process-random hashing or canonical
/// String equality. Type tags distinguish scalar kinds, nil, present and arrays.
struct LintReportEncoder {
    var fields: [LintReportSnapshot.Field] = []
    static func word(_ value: UInt64) -> [UInt8] { (0..<8).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) } }
    mutating func raw(_ value: [UInt8], _ p: String, type: UInt8 = 0) { fields.append(.init(path: p, type: type, value: value)) }
    mutating func text(_ value: String, _ p: String) { raw(Array(value.utf8), p, type: 1) }
    mutating func integer(_ value: Int, _ p: String) { raw(Self.word(UInt64(bitPattern: Int64(value))), p, type: 2) }
    mutating func list<T>(_ items: [T], _ p: String, _ write: (inout Self, T, String) -> Void) {
        raw(Self.word(UInt64(items.count)), p + ".count", type: 3)
        for (i, item) in items.enumerated() { write(&self, item, p + "[\(i)]") }
    }
    mutating func optional<T>(_ item: T?, _ p: String, _ write: (inout Self, T, String) -> Void) {
        raw([item == nil ? 0 : 1], p + ".present", type: 4)
        if let item { write(&self, item, p) }
    }
    mutating func value(_ v: SyntaxValue, _ p: String) {
        switch v {
        case .string(let s): text("string", p + ".kind"); text(s, p)
        case .integer(let n): text("integer", p + ".kind"); integer(n, p)
        case .boolean(let b): text("boolean", p + ".kind"); raw([b ? 1 : 0], p, type: 5)
        case .array(let a): text("array", p + ".kind"); list(a, p) { $0.value($1, $2) }
        case .object(let o): text("object", p + ".kind"); object(o, p)
        }
    }
    mutating func object(_ values: [String: SyntaxValue], _ p: String) {
        let keys = values.keys.sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
        list(keys, p) { e, key, path in
            e.text(key, path + ".key"); e.value(values[key]!, path + ".value")
        }
    }
    mutating func message(_ v: DiagnosticMessage, _ p: String) {
        text(v.key, p + ".key"); text(v.defaultText, p + ".defaultText"); object(v.arguments, p + ".arguments")
    }
    mutating func range(_ v: SourceRange, _ p: String) { integer(v.lowerBound, p + ".lowerBound"); integer(v.upperBound, p + ".upperBound") }
    mutating func location(_ v: DiagnosticLocation, _ p: String) {
        switch v {
        case .document: text("document", p + ".kind")
        case .line(let start): text("line", p + ".kind"); integer(start, p + ".start")
        case .source(let r): text("source", p + ".kind"); range(r, p + ".range")
        }
    }
    mutating func location(_ v: LintLocation, _ p: String) { text(v.document.rawValue, p + ".document"); location(v.location, p + ".location") }
    mutating func fix(_ v: SuggestedFix, _ p: String) {
        message(v.message, p + ".message")
        list(v.edits, p + ".edits") { e, edit, path in
            e.range(edit.range, path + ".range"); e.raw(edit.expected, path + ".expected"); e.raw(edit.replacement, path + ".replacement")
        }
    }
    mutating func diagnostic(_ v: DocumentDiagnostic, _ p: String) {
        text(v.provider, p + ".provider"); text(v.code, p + ".code"); text(v.category.rawValue, p + ".category")
        integer(v.severity.rawValue, p + ".severity"); message(v.message, p + ".message"); location(v.location, p + ".location")
        list(v.related, p + ".related") { e, item, path in
            e.location(item.location, path + ".location"); e.optional(item.message, path + ".message") { $0.message($1, $2) }
        }
        list(v.fixes, p + ".fixes") { $0.fix($1, $2) }
    }
    mutating func finding(_ v: LintFinding, _ p: String) {
        text(v.rule.rawValue, p + ".rule"); text(v.discriminator, p + ".discriminator"); diagnostic(v.diagnostic, p + ".diagnostic")
        list(v.fixes, p + ".fixes") { e, item, path in
            e.fix(item.fix, path + ".fix"); e.text(item.safety.rawValue, path + ".safety")
            e.optional(item.reason, path + ".reason") { $0.message($1, $2) }
            e.list(item.consent.map(\.rawValue).sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }, path + ".consent") { $0.text($1, $2) }
        }
    }
    mutating func report(_ v: LintReport, _ p: String) {
        raw(v.source, p + ".source"); text(v.configurationIdentity, p + ".configurationIdentity")
        text(v.completeness.rawValue, p + ".completeness")
        list(v.findings, p + ".findings") { $0.finding($1, $2) }
        list(v.skippedRules, p + ".skippedRules") { e, item, path in
            e.text(item.rule.rawValue, path + ".rule"); e.text(item.reason.rawValue, path + ".reason")
            e.text(item.detail, path + ".detail"); e.message(item.message, path + ".message")
        }
        list(v.directiveIssues, p + ".directiveIssues") { e, item, path in
            e.text(item.code.rawValue, path + ".code"); e.range(item.range, path + ".range"); e.message(item.message, path + ".message")
        }
        let d = v.diagnosticReport, q = p + ".diagnosticReport"
        raw(d.source, q + ".source"); text(d.provider, q + ".provider"); text(d.providerVersion, q + ".providerVersion")
        text(d.dialect, q + ".dialect"); text(d.configurationID, q + ".configurationID")
        list(d.findings, q + ".findings") { $0.diagnostic($1, $2) }
    }
}
