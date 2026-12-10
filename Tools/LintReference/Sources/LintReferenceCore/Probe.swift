import Foundation
import GMSetzer

/// JSON input for independently authored, single-document reference cases.
/// Missing facts stay missing; a skip must not become an apparent clean pass.
struct ProbeCase: Decodable {
    let id: String
    let rule: String
    let source: String?
    let bytes: [UInt8]?
    let options: [String: Value]?
    let extensions: [String]?
    let dialect: String?
    let key: String?
    let expectedTitle: String?
    let expectedTimestamp: String?
    let lexicons: [String: [String]]?
    let schema: Value?
    let tokenCount: Int?
    let tokenizerName: String?
    let documents: [WorkspaceInput]?
    let resources: [ResourceInput]?
    let receipts: [ReceiptInput]?
    let navigation: [NavigationInput]?
    let generatedContent: [String: String]?
    let complete: Bool?
    let mode: String?
    let alsoEnabled: [String]?
    let profile: String?
}

indirect enum Value: Decodable {
    case null, boolean(Bool), integer(Int), number(Double), string(String), array([Value]), object([String: Value])

    init(from decoder: any Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let value = try? c.decode(Bool.self) { self = .boolean(value) }
        else if let value = try? c.decode(Int.self) { self = .integer(value) }
        else if let value = try? c.decode(Double.self), value.isFinite { self = .number(value) }
        else if let value = try? c.decode(String.self) { self = .string(value) }
        else if let value = try? c.decode([Value].self) { self = .array(value) }
        else { self = .object(try c.decode([String: Value].self)) }
    }
    var lint: LintValue {
        switch self {
        case .null: .null
        case .boolean(let v): .boolean(v)
        case .integer(let v): .integer(v)
        case .number(let v): .number(v)
        case .string(let v): .string(v)
        case .array(let v): .array(v.map(\.lint))
        case .object(let v): .object(LintObject(v.keys.sorted().map { ($0, v[$0]!.lint) })!)
        }
    }
}

public struct ProbeError: Error, CustomStringConvertible {
    public let description: String
}

/// Native side of the differential protocol. Parsing and analysis are executed
/// once per case. Evidence retains byte coordinates and explicit completeness.
public enum LintReferenceProbe {
    static func finding(_ finding: LintFinding, index: SourceIndex, document: String? = nil) -> [String: Any] {
        var location: [String: Any]
        switch finding.diagnostic.location {
        case .document: location = ["kind": "document", "line": 0]
        case .line(let offset): location = ["kind": "line", "offset": offset, "line": index.position(atUTF8Offset: offset)!.line]
        case .source(let range):
            let start = index.position(atUTF8Offset: range.lowerBound)
            location = ["kind": "source", "lower": range.lowerBound, "upper": range.upperBound,
                "line": start?.line as Any? ?? NSNull(), "column": start?.column as Any? ?? NSNull()]
        }
        if let document { location["document"] = document }
        return ["location": location, "severity": finding.diagnostic.severity.rawValue,
            "fixes": finding.fixes.map { descriptor -> [String: Any] in
                ["safety": descriptor.safety.rawValue, "consent": descriptor.consent.map(\.rawValue).sorted(),
                 "edits": descriptor.fix.edits.map { edit -> [String: Any] in
                     ["lower": edit.range.lowerBound, "upper": edit.range.upperBound,
                      "expected": edit.expected, "replacement": edit.replacement]
                 }]
            }]
    }
    static func selectedParser(_ selected: [String], dialect: MarkdownDialect) throws -> (MarkdownParser, [String]) {
        let implementations = [FrontMatter.implementation, Footnotes.implementation, Math.implementation, Alert.implementation, Callout.implementation]
        let known = Set(Profile.gfm.extensions.map(\.identifier) + implementations.map(\.identifier))
        var selections = dialect == .gfm ? Profile.gfm.extensions : []
        for name in selected where known.contains(name) && !selections.contains(where: { $0.identifier == name }) { selections.append(.init(name)) }
        let parser = try MarkdownParser(profile: Profile(name: "reference-case", extensions: selections), extensions: implementations).validated()
        return (parser, selected.filter { !known.contains($0) })
    }
    private static func encode(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .prettyPrinted])
    }
    private static func json(_ value: LintValue) -> Any {
        switch value {
        case .null: NSNull()
        case .boolean(let v): v
        case .integer(let v): v
        case .number(let v): v
        case .string(let v): v
        case .array(let v): v.map(json)
        case .object(let v): Dictionary(uniqueKeysWithValues: v.map { ($0.key, json($0.value)) })
        }
    }
    private static func kind(_ value: LintOptionKind) -> [String: Any] {
        var result: [String: Any] = ["control": value.control.rawValue]
        if let range = value.integerRange { result["minimum"] = range.lowerBound; result["maximum"] = range.upperBound }
        if let range = value.numberRange { result["minimum"] = range.lowerBound; result["maximum"] = range.upperBound }
        if let pattern = value.stringPattern { result["pattern"] = pattern }
        if let choices = value.choices { result["choices"] = choices }
        if let element = value.element { result["element"] = kind(element) }
        if let fields = value.fields { result["fields"] = fields.map(option) }
        if let alternatives = value.alternatives { result["alternatives"] = alternatives.map(kind) }
        return result
    }
    private static func option(_ value: LintOptionDescriptor) -> [String: Any] {
        ["name": value.name, "kind": kind(value.kind), "default": json(value.defaultValue)]
    }
    public static func catalogue() throws -> Data {
        let rules: [[String: Any]] = LintRuleCatalog.builtIn.descriptors.map { rule in
            ["id": rule.id.rawValue, "scope": rule.scope.rawValue, "options": rule.options.map(option),
             "requirements": rule.requirements.map(\.rawValue).sorted(),
             "extensions": rule.requiredExtensions.sorted(), "fixes": rule.fixes.rawValue,
             "markdownlintOptions": LintRuleCatalog.builtIn.descriptor(for: rule.id, profile: .markdownlint)?.options.map(option) as Any? ?? NSNull(),
             "references": rule.references.map { ref -> [String: Any] in
                 ["catalogue": ref.catalogue, "identifier": ref.identifier, "revision": ref.revision,
                  "optionParity": ref.equivalence.optionParity.rawValue,
                  "findingParity": ref.equivalence.findingParity.rawValue,
                  "fixParity": ref.equivalence.fixParity.rawValue,
                  "profile": ref.profile as Any? ?? NSNull(),
                  "executableAlias": ref.equivalence.isExecutableAlias]
             }]
        }
        return try encode(["schemaVersion": 1, "rules": rules])
    }
    public static func run(_ input: Data) throws -> Data {
        guard input.count <= 16 << 20 else { throw ProbeError(description: "case input exceeds 16 MiB") }
        let cases = try JSONDecoder().decode([ProbeCase].self, from: input)
        guard cases.count <= 10_000, Set(cases.map(\.id)).count == cases.count else {
            throw ProbeError(description: "case IDs must be unique; at most 10,000 cases")
        }
        let results = try cases.map { item -> [String: Any] in
            if item.documents != nil {
                guard item.source == nil && item.bytes == nil else { throw ProbeError(description: "\(item.id): ambiguous workspace/source input") }
                return try workspace(item)
            }
            guard (item.source == nil) != (item.bytes == nil) else { throw ProbeError(description: "\(item.id): supply exactly one source or bytes") }
            guard let rule = LintRuleID(item.rule), LintRuleCatalog.builtIn.descriptor(for: rule) != nil else {
                throw ProbeError(description: "\(item.id): unknown canonical rule")
            }
            let source = item.bytes ?? Array(item.source!.utf8)
            guard source.count <= 1_000_000 else { throw ProbeError(description: "\(item.id): source exceeds 1 MB") }
            let options = LintObject((item.options ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value.lint) })!
            let additional = try (item.alsoEnabled ?? []).map { name -> LintRuleAssignment in
                guard let id = LintRuleID(name), LintRuleCatalog.builtIn.descriptor(for: id) != nil else { throw ProbeError(description: "unknown companion rule") }
                return .init(selector: id.rawValue, setting: .init(enabled: true))
            }
            let selector: String
            if item.profile == "markdownlint" {
                guard let ref = LintRuleCatalog.builtIn.descriptor(for: rule)?.references.first(where: { $0.catalogue == "markdownlint" }) else { throw ProbeError(description: "rule has no markdownlint profile") }
                selector = ref.qualifiedName
            } else if item.profile == nil || item.profile == "native" { selector = rule.rawValue }
            else { throw ProbeError(description: "unknown behaviour profile") }
            let compiled = LintConfigurationCompiler.compile([.init(origin: "reference-case", assignments: [
                .init(selector: selector, setting: .init(enabled: true, options: options))] + additional)])
            var result: [String: Any] = ["id": item.id, "rule": rule.rawValue,
                "configurationIssues": compiled.issues.map { $0.code.rawValue }]
            guard compiled.issues.isEmpty else { result["status"] = "configuration-error"; return result }
            guard item.dialect == nil || item.dialect == "gfm" || item.dialect == "commonmark" else {
                throw ProbeError(description: "\(item.id): unknown dialect")
            }
            let selected = item.extensions ?? []
            let dialect: MarkdownDialect = item.dialect == "commonmark" ? .commonMark : .gfm
            let (parser, unsupported) = try selectedParser(selected, dialect: dialect)
            result["unsupportedContextExtensions"] = unsupported
            var context = LintContext()
            context.dialect = dialect; context.extensions = Set(selected)
            if let key = item.key {
                guard let value = LintDocumentKey(path: key) else { throw ProbeError(description: "\(item.id): invalid logical key") }
                context.key = value
            }
            context.expectedTitle = item.expectedTitle; context.expectedTimestamp = item.expectedTimestamp
            context.lexicons = item.lexicons ?? [:]
            if let schema = item.schema {
                let parsed = LintSchema.read(schema.lint)
                guard parsed.issues.isEmpty else { throw ProbeError(description: "\(item.id): invalid supplied schema") }
                context.schema = parsed.schema
            }
            if let count = item.tokenCount {
                context.tokenizer = LintTokenizer(name: item.tokenizerName ?? "fixture-counter", count: { _ in count })
            }
            let document = parser.parse(bytes: source)
            let report = try LintAnalyzer.analyze(document, context: context, configuration: compiled.configuration)
            result["status"] = document.diagnostics.isEmpty ? report.completeness.rawValue : "parse-diagnostics"
            result["parseDiagnostics"] = document.diagnostics.map { diagnostic -> String in
                switch diagnostic.code {
                case .invalidExtensionResult: "invalid-extension-result"
                case .extensionFinding: "extension-finding"
                case .nestingLimitExceeded: "nesting-limit-exceeded"
                }
            }
            result["skippedRules"] = report.skippedRules.map { ["rule": $0.rule.rawValue, "reason": $0.reason.rawValue] }
            result["directiveIssues"] = report.directiveIssues.map { $0.code.rawValue }
            let index = SourceIndex(source)
            result["findings"] = report.findings.filter { $0.rule == rule }.map { finding($0, index: index) }
            return result
        }
        return try encode(["schemaVersion": 1, "cases": results])
    }
}
