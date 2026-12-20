import GMSetzer
import Foundation
#if GMSETZER_LINT_PROTOTYPE
@testable import SetzerAnalysis
#endif

/// Release-acceptance operations only. No library defaults or old inputs change.
public enum ReleaseLintWorkload {
    public enum Failure: Error {
        case unknownCase, configuration, incomplete, changedResult
        case invalidPrototypeControl, prototypeControlUnavailable
    }
    public enum Output: Sendable {
        case analysis(LintReport)
        case workspace(WorkspaceLintReport)
        case composed(Document, SourceIndex, DocumentIndex, [OutlineEntry], LintReport)
        case composedWorkspace(Document, SourceIndex, DocumentIndex, [OutlineEntry], WorkspaceLintReport)
        case plan(LintFixPlan)
        case applied([LintDocumentKey?: [UInt8]])
        case fixed(LintFixAllResult)
    }
    public typealias Trace = @Sendable (String, Duration) -> Void
    public typealias PrototypeOperation = @Sendable (Int, Trace?) async throws -> Output
    public struct Case: Sendable {
        public let inventory: [String: String]
        public let run: @Sendable () throws -> Output
        public let prototype: PrototypeOperation?
        init(inventory: [String: String], run: @escaping @Sendable () throws -> Output,
             prototype: PrototypeOperation? = nil) {
            self.inventory = inventory; self.run = run; self.prototype = prototype
        }
        public var id: String { inventory["id"]! }
        public var name: String { "GMSetzer release " + id }
    }
    public static let sizes = [100_000, 1_000_000, 5_000_000]
    public static var identifiers: [String] {
        var result = sizes.map { "off.analysis.\($0)" }
        for family in ["recommended", "markdownlint", "native-prose", "native-code"] {
            for phase in ["analysis", "composed"] {
                result += (family == "native-prose" ? Array(sizes.prefix(2)) : sizes).map { "\(family).\(phase).\($0)" }
            }
        }
        result += [1_000, 10_000].map { "workspace.analysis.\($0)" }
        for phase in ["plan", "apply", "whitespace", "chain"] {
            result += [100, 1_000].map { "fix.\(phase).\($0)" }
        }
        return result
    }

    /// Dedicated short-line corpus for the frozen 53-rule compatibility profile.
    /// It is not a replacement for any old overload control or reference corpus.
    public static func compatibilityDocument(minimumBytes: Int) -> String {
        precondition(sizes.contains(minimumBytes))
        var text = "# Release compatibility qualification\n\n", count = text.utf8.count, index = 1
        while count < minimumBytes {
            let block = """
            ## Entry \(index)

            A field record with *emphasis*, **strong text** and `inline code`.
            Read [record \(index)](https://example.com/records/\(index)).
            Unicode äöü, emoji 😀, 日本語 and עברית retain their source bytes.

            - first item
            - second item
              - nested item

            > A quoted observation
            > continues on another line.

            ```swift
            let record = \(index)
            print(record)
            ```

            | Key | Data |
            | --- | ---- |
            | one | text |


            """
            text += block; count += block.utf8.count; index += 1
        }
        return text
    }

    /// Strict development-tool input; no environment access occurs in a timed operation.
    public static func preparedMessagesOverride(_ value: String?) throws -> Bool? {
        switch value {
        case nil: nil
        case "0": false
        case "1": true
        default: throw Failure.invalidPrototypeControl
        }
    }

    public static func wordRepetitionOverride(_ value: String?) throws -> Bool? {
        try preparedMessagesOverride(value)
    }

    public static func completionHeadingsOverride(_ value: String?) throws -> Bool? {
        try preparedMessagesOverride(value)
    }

    public static func make(_ id: String, preparedMessages: Bool? = nil, wordRepetition: Bool? = nil,
                            completionHeadings: Bool? = nil) throws -> Case {
        guard identifiers.contains(id) else { throw Failure.unknownCase }
        let parts = id.split(separator: ".").map(String.init), count = Int(parts[2])!
#if !GMSETZER_PREPARED_MESSAGES_PROTOTYPE || !GMSETZER_LINT_PROTOTYPE
        guard preparedMessages == nil else { throw Failure.prototypeControlUnavailable }
#endif
#if !GMSETZER_WORD_REPETITION_PROTOTYPE || !GMSETZER_LINT_PROTOTYPE
        guard wordRepetition == nil else { throw Failure.prototypeControlUnavailable }
#endif
        #if !GMSETZER_COMPLETION_HEADINGS_PROTOTYPE || !GMSETZER_LINT_PROTOTYPE
        guard completionHeadings == nil else { throw Failure.prototypeControlUnavailable }
#endif
        guard (preparedMessages == nil && wordRepetition == nil && completionHeadings == nil) || ["native-prose", "native-code", "markdownlint", "recommended"].contains(parts[0])
        else { throw Failure.prototypeControlUnavailable }
        if parts[0] == "workspace" { return try workspace(count: count, id: id) }
        if parts[0] == "fix" { return try fix(count: count, phase: parts[1], id: id) }
        return try document(family: parts[0], composed: parts[1] == "composed", bytes: count, id: id,
                            preparedMessages: preparedMessages, wordRepetition: wordRepetition, completionHeadings: completionHeadings)
    }

    private static func row(_ id: String, corpus: String, source: [UInt8], configuration: String,
                            findings: Int) -> [String: String] {
        ["id": id, "name": "GMSetzer release " + id, "corpus": corpus,
         "bytes": String(source.count), "inputSHA512": FixLintWorkload.digest(source),
         "configurationSHA512": FixLintWorkload.digest(Array(configuration.utf8)), "findings": String(findings), "completeness": "complete"]
    }
    private static func clean(_ report: LintReport) -> Bool {
        report.completeness == .complete && report.skippedRules.isEmpty && report.directiveIssues.isEmpty
    }
    private static func clean(_ report: WorkspaceLintReport) -> Bool {
        report.completeness == .complete && report.codedIssues.isEmpty && report.documents.count == 1
            && report.documents.allSatisfy { clean($0.report) } && report.crossDocumentFindings.isEmpty
    }
    private static func snapshot(_ document: Document, context: LintContext) -> LintWorkspaceSnapshot {
        .init(documents: [.init(key: NativeLintWorkload.key, document: document, context: context)],
              linkReceipts: [.init(destination: NativeLintWorkload.destination, outcome: .reachable, statusCode: 200)],
              isComplete: true, navigation: [])
    }

    private static func document(family: String, composed: Bool, bytes: Int, id: String,
                                 preparedMessages: Bool?, wordRepetition: Bool?, completionHeadings: Bool?) throws -> Case {
        let native = family.hasPrefix("native-")
        let text: String, corpus: String
        switch family {
        case "native-prose": text = NativeLintWorkload.document(minimumBytes: bytes); corpus = NativeLintWorkload.name
        case "native-code": text = NativeCodeLintWorkload.input(minimumBytes: bytes).source; corpus = NativeCodeLintWorkload.name
        case "markdownlint": text = compatibilityDocument(minimumBytes: bytes); corpus = "lint-compatibility-v1"
        default: text = LintWorkload.document(minimumBytes: bytes); corpus = LintWorkload.name
        }
        let parser = try native ? NativeLintWorkload.parser()
            : MarkdownParser(profile: .gfm, collectSyntaxDetails: composed).validated()
        let parsed = parser.parse(text)
        guard parsed.diagnostics.isEmpty else { throw Failure.incomplete }
        let configuration: LintConfiguration
        if native { configuration = NativeLintWorkload.configuration().configuration }
        else if family == "off" { configuration = .off }
        else {
            let result = LintConfigurationCompiler.compile([.init(origin: "release-acceptance",
                preset: family == "markdownlint" ? .markdownlint : .recommended)])
            guard result.issues.isEmpty else { throw Failure.configuration }
            configuration = result.configuration
        }
        if native, configuration.effectiveRules(for: NativeLintWorkload.key).count != 168 { throw Failure.configuration }
        if family == "markdownlint", configuration.effectiveRules(for: nil).count != 53 { throw Failure.configuration }
        var supplied = LintContext()
        supplied.dialect = .gfm; supplied.extensions = Set(Profile.gfm.extensions.map(\.identifier))
        let context = native ? NativeLintWorkload.context(for: parsed) : supplied
        let prepared = snapshot(parsed, context: context)
        let expected: Int
        if native {
            let report = try LintWorkspaceAnalyzer.analyze(prepared, configuration: configuration)
            guard clean(report) else { throw Failure.incomplete }
            expected = report.documents[0].report.findings.count
        } else {
            let report = try LintAnalyzer.analyze(parsed, context: context, configuration: configuration)
            guard clean(report) else { throw Failure.incomplete }
            expected = report.findings.count
        }
        var inventory = row(id, corpus: corpus, source: parsed.source, configuration: configuration.identity, findings: expected)
        inventory["syntaxDetails"] = String(native || composed)
        inventory["schemaValidationProfile"] = "standard"
        inventory["phase"] = composed ? "parse+syntax+positions+tree+outline+analysis" : "analysis-only"
        let prototype: PrototypeOperation?
#if GMSETZER_LINT_PROTOTYPE
        prototype = { workers, trace in
            var options = LintPrototypeOptions(workers: workers); options.trace = trace
#if GMSETZER_PREPARED_MESSAGES_PROTOTYPE
            if let preparedMessages { options.preparedMessages = preparedMessages }
            trace?(options.preparedMessages ? "prepared-messages:on" : "prepared-messages:off", .zero)
#endif
#if GMSETZER_WORD_REPETITION_PROTOTYPE
            if let wordRepetition { options.wordRepetition = wordRepetition }
            trace?(options.wordRepetition ? "word-repetition:on" : "word-repetition:off", .zero)
#endif
#if GMSETZER_COMPLETION_HEADINGS_PROTOTYPE
            if let completionHeadings { options.completionHeadings = completionHeadings }
            trace?(options.completionHeadings ? "completion-headings:on" : "completion-headings:off", .zero)
#endif
            let document = composed ? parser.parse(text) : parsed
            if !document.diagnostics.isEmpty { throw Failure.changedResult }
            let positions = composed ? SourceIndex(document) : nil
            let tree = composed ? DocumentIndex(document) : nil
            let outline = tree?.outline()
            if native {
                let report = try await LintWorkspaceAnalyzer.prototype(composed ? snapshot(document, context: context) : prepared,
                                                               configuration: configuration, options: options)
                guard clean(report), report.documents[0].report.findings.count == expected else { throw Failure.changedResult }
                if composed {
                    return .composedWorkspace(document, positions!, tree!, outline!, report)
                }
                return .workspace(report)
            }
            let report = try await LintAnalyzer.prototype(document, context: context, configuration: configuration, options: options)
            guard clean(report), report.findings.count == expected else { throw Failure.changedResult }
            if composed {
                return .composed(document, positions!, tree!, outline!, report)
            }
            return .analysis(report)
        }
#else
        prototype = nil
#endif
        return Case(inventory: inventory, run: {
            let document = composed ? parser.parse(text) : parsed
            if !document.diagnostics.isEmpty { throw Failure.changedResult }
            let positions = composed ? SourceIndex(document) : nil
            let tree = composed ? DocumentIndex(document) : nil
            let outline = tree?.outline()
            if native {
                let report = try LintWorkspaceAnalyzer.analyze(composed ? snapshot(document, context: context) : prepared,
                                                               configuration: configuration)
                guard clean(report), report.documents[0].report.findings.count == expected else { throw Failure.changedResult }
                if composed {
                    return .composedWorkspace(document, positions!, tree!, outline!, report)
                }
                return .workspace(report)
            }
            let report = try LintAnalyzer.analyze(document, context: context, configuration: configuration)
            guard clean(report), report.findings.count == expected else { throw Failure.changedResult }
            if composed {
                return .composed(document, positions!, tree!, outline!, report)
            }
            return .analysis(report)
        }, prototype: prototype)
    }

    private static func workspace(count: Int, id: String) throws -> Case {
        let inputs = WorkspaceLintWorkload.inputs(count: count), documents = try WorkspaceLintWorkload.parse(inputs)
        let compiled = WorkspaceLintWorkload.configuration()
        guard compiled.issues.isEmpty, documents.allSatisfy({ $0.diagnostics.isEmpty }) else { throw Failure.configuration }
        let configuration = compiled.configuration
        let before = try LintWorkspaceAnalyzer.analyze(WorkspaceLintWorkload.snapshot(inputs, documents: documents), configuration: configuration)
        guard WorkspaceLintWorkload.eligible(before, count: count) else { throw Failure.incomplete }
        let bytes = inputs.flatMap { Array("\($0.key.rawValue.utf8.count):\($0.key.rawValue)\($0.source.utf8.count):".utf8) + Array($0.source.utf8) }
        var inventory = row(id, corpus: WorkspaceLintWorkload.name, source: bytes, configuration: configuration.identity, findings: 1)
        inventory["bytes"] = String(inputs.reduce(0) { $0 + $1.source.utf8.count })
        inventory["documents"] = String(count); inventory["edges"] = String(before.dependencies.count)
        let graph = before.dependencies.map { edge in
            [edge.source.rawValue, edge.target.rawValue, edge.kind.rawValue,
             edge.sourceRange.map { "\($0.lowerBound):\($0.upperBound)" } ?? "document"]
        }
        inventory["graphSHA512"] = FixLintWorkload.digest(Array(try JSONSerialization.data(withJSONObject: graph, options: [.sortedKeys])))
        inventory["generatedOutputSHA512"] = FixLintWorkload.digest(WorkspaceLintWorkload.output)
        inventory["phase"] = "supplied-context+receipts+workspace-indexes+analysis"
        return Case(inventory: inventory, run: {
            let report = try LintWorkspaceAnalyzer.analyze(WorkspaceLintWorkload.snapshot(inputs, documents: documents), configuration: configuration)
            guard WorkspaceLintWorkload.eligible(report, count: count) else { throw Failure.changedResult }
            return .workspace(report)
        })
    }

    private static func fix(count: Int, phase: String, id: String) throws -> Case {
        if phase == "plan" || phase == "apply" {
            let input = try FixLintWorkload.planInput(count: count), plan = LintFixPlanner.plan(input.selections)
            guard FixLintWorkload.eligible(plan, input: input, kind: .clean), try plan.applying(to: input.snapshots) == input.expected else { throw Failure.incomplete }
            var inventory = row(id, corpus: FixLintWorkload.name, source: FixLintWorkload.snapshotBytes(input.snapshots), configuration: try FixLintWorkload.whitespaceConfiguration().identity, findings: 0)
            inventory["phase"] = phase; inventory["documents"] = String(count)
            inventory["bytes"] = String(input.snapshots.values.reduce(0) { $0 + $1.count })
            inventory["outputSHA512"] = FixLintWorkload.digest(FixLintWorkload.snapshotBytes(input.expected))
            inventory["planSHA512"] = FixLintWorkload.digest(FixLintWorkload.planBytes(plan))
            return Case(inventory: inventory, run: {
                if phase == "plan" {
                    let result = LintFixPlanner.plan(input.selections)
                    guard FixLintWorkload.eligible(result, input: input, kind: .clean) else { throw Failure.changedResult }
                    return .plan(result)
                }
                let result = try plan.applying(to: input.snapshots)
                guard result == input.expected else { throw Failure.changedResult }
                return .applied(result)
            })
        }
        let input = try FixLintWorkload.allInput(count: count, kind: phase == "chain" ? .chain : .whitespace)
        let preflight = try FixLintWorkload.run(input)
        guard FixLintWorkload.eligible(preflight, input: input) else { throw Failure.incomplete }
        var inventory = row(id, corpus: FixLintWorkload.name, source: input.source, configuration: input.configuration.identity, findings: 0)
        inventory["phase"] = "fix-all-" + phase; inventory["paragraphs"] = String(count)
        inventory["outputSHA512"] = FixLintWorkload.digest(input.expected)
        inventory["rounds"] = String(preflight.rounds)
        inventory["maximumRounds"] = "3"
        inventory["termination"] = preflight.stopReason.rawValue
        inventory["allowReviewRequired"] = String(input.policy.allowReviewRequired)
        let history = preflight.history.flatMap {
            [$0.before.digest.map(String.init).joined(separator: ","), $0.after.digest.map(String.init).joined(separator: ","),
             String($0.fixesApplied), String($0.deferredFixes)]
        }
        inventory["historySHA512"] = FixLintWorkload.digest(FixLintWorkload.framed(history))
        return Case(inventory: inventory, run: {
            let result = try FixLintWorkload.run(input)
            guard FixLintWorkload.eligible(result, input: input) else { throw Failure.changedResult }
            return .fixed(result)
        })
    }
}
