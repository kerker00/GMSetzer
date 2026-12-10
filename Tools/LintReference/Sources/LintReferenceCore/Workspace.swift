import GMSetzer

struct RegionInput: Decodable {
    let kind: String
    let lower: Int
    let upper: Int
    let inputs: [String]
    let inputLower: Int?
    let inputUpper: Int?
    let contentKey: String?
    let snapshots: [String: String]?

    func region() throws -> LintGeneratedRegion {
        guard lower >= 0, upper >= lower, (inputLower == nil) == (inputUpper == nil),
              inputLower.map({ $0 >= 0 && inputUpper! >= $0 }) ?? true else {
            throw ProbeError(description: "invalid supplied generated-region range")
        }
        let identities = try (snapshots ?? [:]).map { (try logicalKey($0.key), LintSnapshotIdentity(Array($0.value.utf8))) }
        return .init(kind: .init(rawValue: kind), range: .init(lower, upper), inputs: try inputs.map(logicalKey),
            inputRange: inputLower.map { .init($0, inputUpper!) }, contentKey: try contentKey.map(logicalKey),
            inputSnapshots: try uniqueKeys(identities))
    }
}
struct WorkspaceInput: Decodable {
    let path: String
    let source: String
    let extensions: [String]?
    let regions: [RegionInput]?
}
struct ResourceInput: Decodable { let path: String; let status: String; let directory: Bool? }
struct ReceiptInput: Decodable { let destination: String; let outcome: String; let status: Int? }
struct NavigationInput: Decodable { let path: String; let destination: String }

func logicalKey(_ path: String) throws -> LintDocumentKey {
    guard let key = LintDocumentKey(path: path) else { throw ProbeError(description: "invalid logical key: \(path)") }
    return key
}

func uniqueKeys<T>(_ pairs: [(LintDocumentKey, T)]) throws -> [LintDocumentKey: T] {
    var result: [LintDocumentKey: T] = [:]
    for (key, value) in pairs {
        guard result.updateValue(value, forKey: key) == nil else { throw ProbeError(description: "duplicate normalized logical key") }
    }
    return result
}

extension LintReferenceProbe {
    static func workspace(_ item: ProbeCase) throws -> [String: Any] {
        let inputs = item.documents!
        guard !inputs.isEmpty, inputs.count <= 1000, inputs.reduce(0, { $0 + $1.source.utf8.count }) <= 1_000_000,
              item.mode == nil || item.mode == "workspace" else { throw ProbeError(description: "invalid workspace input or mode") }
        guard let id = LintRuleID(item.rule), let descriptor = LintRuleCatalog.builtIn.descriptor(for: id) else {
            throw ProbeError(description: "unknown canonical workspace rule")
        }
        let options = LintObject((item.options ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value.lint) })!
        let compiled = LintConfigurationCompiler.compile([.init(origin: "reference-case", assignments: [
            .init(selector: id.rawValue, setting: .init(enabled: true, options: options))])])
        var result: [String: Any] = ["id": item.id, "rule": id.rawValue, "configurationIssues": compiled.issues.map { $0.code.rawValue }]
        guard compiled.issues.isEmpty else { result["status"] = "configuration-error"; return result }
        guard item.dialect == nil || item.dialect == "gfm" || item.dialect == "commonmark" else { throw ProbeError(description: "unknown workspace dialect") }
        let dialect: MarkdownDialect = item.dialect == "commonmark" ? .commonMark : .gfm
        let documents = try inputs.map { input -> LintWorkspaceDocument in
            let source = Array(input.source.utf8), selected = input.extensions ?? item.extensions ?? []
            let (parser, _) = try selectedParser(selected, dialect: dialect)
            var context = LintContext()
            context.key = try logicalKey(input.path); context.dialect = dialect; context.extensions = Set(selected)
            context.generatedRegions = try input.regions?.map { try $0.region() }
            return .init(key: context.key!, document: parser.parse(bytes: source), context: context)
        }
        guard Set(documents.map(\.key)).count == documents.count else { throw ProbeError(description: "duplicate logical document key") }
        let indexes = Dictionary(uniqueKeysWithValues: documents.map { ($0.key, SourceIndex($0.document)) })
        var reports: [(key: LintDocumentKey, report: LintReport)], findings: [[String: Any]], completeness: LintCompleteness
        if item.mode == "workspace" || descriptor.scope == .workspace {
            let resources = try (item.resources ?? []).map { input in
                LintResourceFact(key: try logicalKey(input.path), isDirectory: input.directory ?? false, status: .init(rawValue: input.status))
            }
            let content = try (item.generatedContent ?? [:]).map { (try logicalKey($0.key), Array($0.value.utf8)) }
            let navigation = try item.navigation?.map { input in
                LintNavigationEntry(source: .init(document: try logicalKey(input.path), location: .document), destination: input.destination)
            }
            let snapshot = LintWorkspaceSnapshot(documents: documents, resources: resources,
                linkReceipts: (item.receipts ?? []).map { .init(destination: $0.destination, outcome: .init(rawValue: $0.outcome), statusCode: $0.status) },
                generatedContent: try uniqueKeys(content), isComplete: item.complete ?? true, navigation: navigation)
            let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: compiled.configuration)
            reports = report.documents.map { ($0.key, $0.report) }; completeness = report.completeness
            findings = report.crossDocumentFindings.map { finding($0.finding, index: indexes[$0.location.document]!, document: $0.location.document.rawValue) }
            result["workspaceIssues"] = report.issues
        } else {
            reports = try documents.map { input in (input.key, try LintAnalyzer.analyze(input.document, context: input.context, configuration: compiled.configuration)) }
            completeness = reports.map(\.report.completeness).first { $0 != .complete } ?? .complete
            findings = []
        }
        let local = reports.flatMap { report in report.report.findings.map { finding($0, index: indexes[report.key]!, document: report.key.rawValue) } }
        result["findings"] = local + findings
        result["status"] = documents.contains { !$0.document.diagnostics.isEmpty } ? "parse-diagnostics" : completeness.rawValue
        result["skippedRules"] = reports.flatMap { $0.report.skippedRules }.map { ["rule": $0.rule.rawValue, "reason": $0.reason.rawValue] }
        result["directiveIssues"] = reports.flatMap { $0.report.directiveIssues }.map { $0.code.rawValue }
        return result
    }
}
