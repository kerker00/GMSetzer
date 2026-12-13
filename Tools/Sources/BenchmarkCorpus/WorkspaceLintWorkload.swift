import GMSetzer

/// Closed synthetic ring, separate from the single-document native profile.
public enum WorkspaceLintWorkload {
    public static let name = "workspace-ring-v1"
    public static let destination = "https://example.com/workspace"
    public static let output = Array("Build verified.\n".utf8)
    public static let rules: [LintRuleID] = [.crossFileLinks, .siteNavigationTargets,
        .externalLinkStatus, .crossFileUniqueFrontmatter, .includeSync, .buildSectionSync]

    public struct Input: Sendable {
        public let key: LintDocumentKey
        public let source: String
        public let next: LintDocumentKey
        public let includeRange: SourceRange
        public let buildRange: SourceRange
    }

    public static func key(_ index: Int) -> LintDocumentKey {
        LintDocumentKey(path: "record-\(index).md")!
    }

    public static func configuration() -> LintConfigurationResult {
        LintConfigurationCompiler.compile([.init(origin: name, assignments: rules.map {
            .init(selector: $0.rawValue, setting: .init(enabled: true,
                options: $0 == .crossFileUniqueFrontmatter
                    ? LintObject([("fields", .array([.string("id")]))])! : .empty))
        })])
    }

    /// Generation/loading is setup; parsing is a separate setup phase.
    public static func inputs(count: Int) -> [Input] {
        precondition((2...10_000).contains(count))
        return (0..<count).map { index in
            let nextIndex = (index + 1) % count
            let next = key(nextIndex)
            var source = "---\nid: record-\(index)\n---\n\n# Record \(index)\n\n"
            source += "[Next](\(next.rawValue)#record-\(nextIndex))\n\n"
            source += "[Manual](\(destination))\n\n"
            if index == 0 { source += "[Missing](missing.md#absent)\n\n" }
            let start = source.utf8.count
            source += "# Record \(nextIndex)\n"
            let include = SourceRange(start, source.utf8.count)
            source += "\n"
            let buildStart = source.utf8.count
            source += String(decoding: output, as: UTF8.self)
            let build = SourceRange(buildStart, source.utf8.count)
            return Input(key: key(index), source: source, next: next,
                         includeRange: include, buildRange: build)
        }
    }

    public static func parse(_ inputs: [Input]) throws -> [Document] {
        let parser = try NativeLintWorkload.parser()
        return inputs.map { parser.parse($0.source) }
    }

    /// Counted scope for future measurement: supplied-context/receipt construction,
    /// followed by LintWorkspaceAnalyzer's internal indexes, facts and rules.
    /// Source loading, parsing and exported-corpus fingerprinting are excluded.
    /// Build-receipt snapshot hashing below belongs to the counted operation.
    public static func snapshot(_ inputs: [Input], documents: [Document]) -> LintWorkspaceSnapshot {
        precondition(inputs.count == documents.count)
        let supplied = inputs.indices.map { index -> LintWorkspaceDocument in
            let input = inputs[index], document = documents[index]
            let next = (index + 1) % inputs.count
            let target = documents[next]
            let heading = target.nodes.first { $0.kind == .heading }!.range
            // Heading node ranges include exactly the generated heading line.
            var context = LintContext()
            context.key = input.key
            context.dialect = .gfm
            context.extensions = [FrontMatter.implementation.identifier]
            context.generatedRegions = [
                .init(kind: .include, range: input.includeRange, inputs: [input.next], inputRange: heading),
                .init(kind: .build, range: input.buildRange, inputs: [input.key], contentKey: key(10_000),
                      inputSnapshots: [input.key: LintSnapshotIdentity(document.source)])]
            return .init(key: input.key, document: document, context: context)
        }
        return .init(documents: supplied,
            resources: inputs.map { .init(key: $0.key, status: .present) },
            linkReceipts: [.init(destination: destination, outcome: .reachable, statusCode: 200)],
            generatedContent: [key(10_000): output], isComplete: true,
            navigation: inputs.map { .init(source: .init(document: $0.key, location: .document),
                                          destination: $0.next.rawValue) })
    }

    public static func eligible(_ report: WorkspaceLintReport, count: Int) -> Bool {
        report.completeness == .complete && report.documents.count == count
            && report.codedIssues.isEmpty
            && report.documents.allSatisfy { $0.report.completeness == .complete
                && $0.report.skippedRules.isEmpty && $0.report.directiveIssues.isEmpty }
            && report.documents.allSatisfy { $0.report.findings.isEmpty }
            && report.crossDocumentFindings.count == 1
            && report.crossDocumentFindings.allSatisfy {
                $0.finding.rule == .crossFileLinks && $0.location.document == key(0)
            }
            && report.dependencies.count == 4 * count + 1
    }
}
