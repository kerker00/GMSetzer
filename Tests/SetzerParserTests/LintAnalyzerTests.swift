import GMSetzer
@testable import SetzerAnalysis
import Testing

/// A test rule that emits fixed findings, optionally reading the shared walk.
private struct EmittingRule: LintRule {
    let descriptor: LintRuleDescriptor
    let locations: [(DiagnosticLocation, String)]
    let unsupportedSyntax: Bool
    var messages: [LintMessageTemplate] {
        testMessages(for: descriptor) + [LintMessageTemplate(descriptor.id.rawValue, english: "finding", german: "Befund")]
    }

    init(_ name: String, scope: LintRuleScope = .document, requirements: Set<LintContextRequirement> = [],
         extensions: Set<String> = [], locations: [(DiagnosticLocation, String)] = [], unsupportedSyntax: Bool = false) {
        descriptor = LintRuleDescriptor(id: LintRuleID("gmsetzer.lint." + name)!,
            displayName: DiagnosticMessage("gmsetzer.lint.\(name).name", defaultText: name),
            explanation: DiagnosticMessage("gmsetzer.lint.\(name).explanation", defaultText: name),
            category: .structure, scope: scope, requirements: requirements, requiredExtensions: extensions)
        self.locations = locations
        self.unsupportedSyntax = unsupportedSyntax
    }

    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        if unsupportedSyntax { throw LintUnsupportedSyntax(message: .init("test.grammar", defaultText: "test grammar")) }
        for (location, discriminator) in locations {
            let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: descriptor.id.rawValue,
                category: .style, severity: setting.severity,
                message: DiagnosticMessage(descriptor.id.rawValue, defaultText: "finding"), location: location)
            try sink.emit(LintFinding(rule: descriptor.id, diagnostic: diagnostic, discriminator: discriminator))
        }
    }
}

private func enable(_ names: [String], severity: DiagnosticSeverity = .warning) -> LintConfiguration {
    LintConfiguration(rules: names.map {
        LintEffectiveRule(id: LintRuleID($0.hasPrefix("gmsetzer.") ? $0 : "gmsetzer.lint." + $0)!, severity: severity)
    })
}

struct LintAnalyzerTests {
    @Test func offModeProducesNoFindingsAndDoesNoWork() throws {
        let document = MarkdownParser().parse("# A\n\n### B \t\n")
        let report = try LintAnalyzer.analyze(document, configuration: .off)
        #expect(report.findings.isEmpty)
        #expect(report.completeness == .complete)
        #expect(report.skippedRules.isEmpty)
        #expect(report.configurationIdentity == "lint-v1|")
        #expect(report.diagnosticReport.provider == LintAnalyzer.provider)
        #expect(report.diagnosticReport.findings.isEmpty)
    }

    @Test func legacyRulesKeepTheirNativeFindings() throws {
        let source = "# A *one*\n\n### `B`\n\n# A one\n\ntext \t\nhard  \nbreak\n"
        let document = MarkdownParser().parse(source)
        let native = try NativeAnalyzer.analyze(document,
            configuration: NativeAnalysisConfiguration(rules: Set(NativeRule.allCases)))
        let configuration = enable(NativeRule.allCases.map(\.rawValue), severity: .error)
        let report = try LintAnalyzer.analyze(document, configuration: configuration)
        #expect(report.completeness == .complete)
        #expect(report.findings.count == native.findings.count)
        for (lint, legacy) in zip(report.findings.map(\.diagnostic), native.findings) {
            #expect(lint.provider == LintAnalyzer.provider)
            #expect(lint.severity == .error)
            #expect(lint.code == legacy.code)
            #expect(lint.message == legacy.message)
            #expect(lint.location == legacy.location)
            #expect(lint.related == legacy.related)
            #expect(lint.fixes == legacy.fixes)
        }
        let trailing = try #require(report.findings.last)
        #expect(trailing.rule == LintRuleID(.trailingWhitespace))
        #expect(trailing.fixes.map(\.safety) == [.safe])
        #expect(trailing.fixes.map(\.fix) == trailing.diagnostic.fixes)
    }

    @Test func findingsFollowLocationThenRuleThenDiscriminator() throws {
        let document = MarkdownParser().parse("a\nb\nc\n")
        let late = EmittingRule("b-rule", locations: [
            (.source(SourceRange(2, 3)), "y"), (.source(SourceRange(2, 3)), "x"), (.line(start: 2), ""),
            (.source(SourceRange(0, 4)), ""), (.document, ""),
        ])
        let early = EmittingRule("a-rule", locations: [(.source(SourceRange(2, 3)), "z"), (.source(SourceRange(0, 1)), "")])
        let catalog = try LintRuleCatalog(rules: [late, early])
        let report = try LintAnalyzer.analyze(document, configuration: enable(["b-rule", "a-rule"]), catalog: catalog)
        let order = report.findings.map { ($0.rule.rawValue.dropFirst(14).prefix(1), $0.diagnostic.location, $0.discriminator) }
        #expect(order.map(\.0) == ["b", "a", "b", "b", "a", "b", "b"])
        #expect(order.map(\.1) == [.document, .source(SourceRange(0, 1)), .source(SourceRange(0, 4)), .line(start: 2),
                                   .source(SourceRange(2, 3)), .source(SourceRange(2, 3)), .source(SourceRange(2, 3))])
        #expect(order.map(\.2) == ["", "", "", "", "z", "x", "y"])
        // Input order of configuration does not change identity or output.
        let reversed = try LintAnalyzer.analyze(document, configuration: enable(["a-rule", "b-rule"]), catalog: catalog)
        #expect(reversed.findings == report.findings)
        #expect(reversed.configurationIdentity == report.configurationIdentity)
    }

    @Test func findingLimitAndCancellationAreNeverACleanPass() throws {
        let document = MarkdownParser().parse("text\n")
        let rule = EmittingRule("many", locations: (0..<5).map { (.source(SourceRange($0, $0)), "") })
        let catalog = try LintRuleCatalog(rules: [rule])
        var control = LintRunControl()
        control.maximumFindings = 2
        let limited = try LintAnalyzer.analyze(document, configuration: enable(["many"]), catalog: catalog, control: control)
        #expect(limited.findings.count == 2)
        #expect(limited.completeness == .findingLimitReached)
        control.maximumFindings = 5
        #expect(try LintAnalyzer.analyze(document, configuration: enable(["many"]), catalog: catalog,
                                         control: control).completeness == .complete)
        control.maximumFindings = 1_000_000
        #expect(control.findingLimit == LintRunControl.defaultMaximumFindings)
        control.isCancelled = { true }
        let cancelled = try LintAnalyzer.analyze(document, configuration: enable(["many"]), catalog: catalog, control: control)
        #expect(cancelled.completeness == .cancelled)
        #expect(cancelled.findings.isEmpty)
    }

    @Test func rulesWithMissingFactsAreSkippedAndReported() throws {
        let document = MarkdownParser().parse("text\n")
        let finding: [(DiagnosticLocation, String)] = [(.document, "")]
        let catalog = try LintRuleCatalog(rules: [
            EmittingRule("needs-key", requirements: [.documentKey], locations: finding),
            EmittingRule("needs-footnotes", extensions: ["footnotes"], locations: finding),
            EmittingRule("needs-clock", requirements: [.clock], locations: finding),
            EmittingRule("project", scope: .workspace, locations: finding),
            EmittingRule("plain", locations: finding),
        ])
        let configuration = enable(["needs-key", "needs-footnotes", "needs-clock", "project", "plain", "not-in-catalog"])
        let report = try LintAnalyzer.analyze(document, configuration: configuration, catalog: catalog)
        #expect(report.findings.map(\.rule.rawValue) == ["gmsetzer.lint.plain"])
        #expect(report.completeness == .incompleteContext)
        #expect(report.skippedRules.map { "\($0.rule.rawValue.dropFirst(14)) \($0.reason.rawValue) \($0.detail)" } == [
            "needs-clock missing-requirement clock",
            "needs-footnotes missing-extension footnotes",
            "needs-key missing-requirement document-key",
            "not-in-catalog unknown-rule ",
            "project workspace-scope workspace",
        ])
        var context = LintContext()
        context.key = LintDocumentKey(path: "docs/a.md")
        context.extensions = ["footnotes"]
        let supplied = try LintAnalyzer.analyze(document, context: context, configuration: configuration, catalog: catalog)
        #expect(supplied.findings.count == 3)
        #expect(supplied.skippedRules.map(\.reason) == [.missingRequirement, .unknownRule, .workspaceScope])
    }

    @Test(arguments: [false, true])
    func unusedSuppressionSkipExplainsAnIncompleteOrdinaryRun(_ unsupported: Bool) throws {
        let rule = EmittingRule("failing", unsupportedSyntax: unsupported)
        let catalog = try LintRuleCatalog(rules: [rule, UnusedSuppressionRule()])
        let document = MarkdownParser().parse("<!-- gmsetzer-disable gmsetzer.lint.failing -->\ntext\n")
        let report = try LintAnalyzer.analyze(document, configuration: enable(["failing", "unused-suppression"]), catalog: catalog)
        if unsupported {
            #expect(report.completeness == .incompleteContext)
            #expect(report.findings.isEmpty)
            #expect(report.skippedRules.map(\.rule) == [rule.descriptor.id, .unusedSuppression])
            #expect(report.skippedRules.map { $0.reason.rawValue } == ["unsupported-syntax", "incomplete-run"])
            #expect(report.skippedRules.first?.message.key == "test.grammar")
            let message = try #require(report.skippedRules.first?.message)
            #expect(message.defaultText == "test grammar")
            #expect(LintMessages.text(for: message, languageTag: "de") == "test grammar")
            #expect(report.skippedRules.last?.detail == LintCompleteness.incompleteContext.rawValue)
        } else {
            #expect(report.completeness == .complete)
            #expect(report.findings.map(\.rule) == [.unusedSuppression])
            #expect(report.skippedRules.isEmpty)
        }
        let withoutUnused = try LintAnalyzer.analyze(document, configuration: enable(["failing"]), catalog: catalog)
        #expect(!withoutUnused.skippedRules.contains { $0.rule == .unusedSuppression })
    }

    @Test func preflightSkipsAlsoExplainWhyUnusedSuppressionDidNotRun() throws {
        let rule = EmittingRule("needs-key", requirements: [.documentKey])
        let catalog = try LintRuleCatalog(rules: [rule, UnusedSuppressionRule()])
        let document = MarkdownParser().parse("text\n")
        let report = try LintAnalyzer.analyze(document, configuration: enable(["needs-key", "unused-suppression"]), catalog: catalog)
        #expect(report.completeness == .incompleteContext)
        #expect(report.skippedRules.map(\.rule) == [rule.descriptor.id, .unusedSuppression])
        #expect(report.skippedRules.last?.reason.rawValue == "incomplete-run")
        #expect(report.skippedRules.last?.detail == LintCompleteness.incompleteContext.rawValue)
        let absentCatalog = try LintRuleCatalog(rules: [rule])
        let absent = try LintAnalyzer.analyze(document, configuration: enable(["needs-key", "unused-suppression"]), catalog: absentCatalog)
        #expect(absent.skippedRules.filter { $0.rule == .unusedSuppression }.map(\.reason) == [.unknownRule])
    }

    @Test func sharedWalkListsNodesInPreorderAndKeepsCustomContentOpaque() throws {
        let document = MarkdownParser().parse("# A\n\n> ## B\n\n# C\n")
        let walk = LintWalk(document: document, context: LintContext(), enabled: [])
        let headings = walk.nodes(of: .heading)
        #expect(headings.map { document.nodes[$0].range.lowerBound } == [0, 7, 13])
        #expect(walk.nodes(of: .table).isEmpty)
        let bytes = Array("# X\n".utf8)
        var builder = DocumentBuilder(source: bytes)
        let custom = try builder.append(.custom(kind: NodeKind("test.box"), role: .block, attributes: [:]), range: SourceRange(0, bytes.count))
        try builder.append(.heading(level: 1), range: SourceRange(0, bytes.count), to: custom)
        let opaque = LintWalk(document: try builder.build(), context: LintContext(), enabled: [])
        #expect(opaque.nodes(of: .heading).isEmpty)
        #expect(opaque.nodes(of: NodeKind("test.box")).count == 1)
    }

    @Test func sharedStructuralViewKeepsFootnotesAndUnknownContentOpaque() throws {
        var builder = DocumentBuilder(source: Array("abcdefghijkl".utf8))
        let boxKind = NodeKind("test.box"), noteKind = NodeKind("footnotes.definition")
        let box = try builder.append(.custom(kind: boxKind, role: .block, attributes: [:]), range: SourceRange(0, 4))
        try builder.append(.heading(level: 1), range: SourceRange(0, 1), to: box)
        let hiddenNote = try builder.append(.custom(kind: noteKind, role: .block, attributes: [:]), range: SourceRange(1, 4), to: box)
        try builder.append(.heading(level: 1), range: SourceRange(1, 4), to: hiddenNote)
        let note = try builder.append(.custom(kind: noteKind, role: .block, attributes: [:]), range: SourceRange(4, 8))
        let noteHeading = try builder.append(.heading(level: 1), range: SourceRange(4, 5), to: note)
        let innerBox = try builder.append(.custom(kind: boxKind, role: .block, attributes: [:]), range: SourceRange(5, 8), to: note)
        try builder.append(.heading(level: 1), range: SourceRange(5, 8), to: innerBox)
        let heading = try builder.append(.heading(level: 1), range: SourceRange(8, 12))
        let document = try builder.build()
        let legacy = LintWalk(document: document, context: .init(), enabled: [])
        let shared = LintWalk(document: document, context: .init(), enabled: [], preferRecommendedIndex: true)
        #expect(shared.nodes(of: .heading) == [heading])
        #expect(shared.nodes(of: noteKind) == [note])
        #expect(shared.nodes(of: boxKind) == [box])
        for kind in [NodeKind.document, .heading, boxKind, noteKind, .htmlBlock, .htmlInline] {
            #expect(shared.nodes(of: kind) == legacy.nodes(of: kind))
            // Repeated requests exercise the cached opaque view.
            #expect(shared.nodes(of: kind) == legacy.nodes(of: kind))
        }
        #expect(shared.recommended.nodes(.heading) == [noteHeading, heading])
    }

    @Test func footnoteBodyCommentsStayOutsideDirectiveScopeWithSharedFacts() throws {
        let source = "body [^n]\n\n[^n]: <!-- gmsetzer-disable gmsetzer.lint.trailing-spaces -->\n\nlast \t\n"
        let document = lintParser(["footnotes"]).parse(source)
        var context = LintContext(); context.extensions = ["footnotes"]; context.dialect = .gfm
        let configuration = enable(["gmsetzer.lint.trailing-spaces"])
        let report = try LintAnalyzer.analyze(document, context: context, configuration: configuration)
        #expect(report.completeness == .complete)
        #expect(report.directiveIssues.isEmpty)
        #expect(report.findings.count == 1)
        #expect(report.findings.first?.rule == .trailingSpaces)
    }

    @Test func documentKeysAreNormalisedRelativePaths() {
        #expect(LintDocumentKey(path: "./docs//guide/./a.md")?.rawValue == "docs/guide/a.md")
        #expect(LintDocumentKey(path: "docs/a.md")?.fileName == "a.md")
        for invalid in ["", "/abs.md", "../a.md", "docs/../a.md", "a\\b.md", ".", "a\u{0}.md"] {
            #expect(LintDocumentKey(path: invalid) == nil, "\(invalid)")
        }
        #expect(LintDocumentKey(path: "B.md")! < LintDocumentKey(path: "a.md")!)
    }

    @Test func configurationIdentityIsCanonical() throws {
        let options = try #require(LintObject([("style", .string("a\"b\n")), ("max", .integer(3)), ("r", .number(0.5)),
                                               ("list", .array([.null, .boolean(true)]))]))
        let id = LintRuleID("gmsetzer.lint.x")!
        let configuration = LintConfiguration(rules: [LintEffectiveRule(id: id, severity: .error, options: options)])
        #expect(configuration.identity ==
            #"lint-v1|gmsetzer.lint.x:error:{"style":"a\"b\n","max":3,"r":0.5,"list":[null,true]}"#)
        #expect(LintValue.string("\u{1}").canonicalJSON == #""\u0001""#)
        let origin = LintEffectiveRule(id: id, severity: .error, options: options,
                                       origins: [LintSettingOrigin(layer: "host", selector: "x", range: nil)])
        #expect(LintConfiguration(rules: [origin]).identity == configuration.identity)
    }
}
