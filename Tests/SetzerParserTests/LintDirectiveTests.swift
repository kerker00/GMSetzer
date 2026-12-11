import GMSetzer
@testable import SetzerAnalysis
import Testing

private let trailing = LintRuleID(.trailingWhitespace)

private func directiveReport(_ source: String, rules: [LintRuleID] = [trailing],
                             policy: LintDirectivePolicy = .native,
                             control: LintRunControl = .init()) throws -> LintReport {
    let layer = LintConfigurationLayer(origin: "host", assignments: rules.map {
        LintRuleAssignment(selector: $0.rawValue, setting: LintRuleSetting(enabled: true))
    }, directives: policy)
    return try LintAnalyzer.analyze(MarkdownParser().parse(source),
        configuration: LintConfigurationCompiler.compile([layer]).configuration, control: control)
}

private func findingLines(_ report: LintReport) -> [Int] {
    let index = SourceIndex(report.source)
    return report.findings.compactMap {
        if case .source(let range) = $0.diagnostic.location { return index.position(atUTF8Offset: range.lowerBound)?.line }
        return nil
    }
}

private struct LocatedDirectiveRule: LintRule {
    let locations: [DiagnosticLocation]
    let references: [LintForeignRuleReference]
    var descriptor: LintRuleDescriptor {
        LintRuleDescriptor(id: LintRuleID("gmsetzer.lint.fixture")!,
            displayName: DiagnosticMessage("fixture.name", defaultText: "Fixture"),
            explanation: DiagnosticMessage("fixture.explanation", defaultText: "Fixture"),
            category: .structure, tags: ["fixture"], references: references)
    }
    var messages: [LintMessageTemplate] {
        testMessages(for: descriptor) + [LintMessageTemplate("fixture.finding", english: "Finding", german: "Befund")]
    }
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        for location in locations {
            try sink.emit(LintFinding(rule: descriptor.id, diagnostic: DocumentDiagnostic(
                provider: LintAnalyzer.provider, code: descriptor.id.rawValue, category: .style, severity: .warning,
                message: DiagnosticMessage("fixture.finding", defaultText: "Finding"), location: location)))
        }
    }
}

private func locatedReport(_ source: String, locations: [DiagnosticLocation],
                           references: [LintForeignRuleReference] = []) throws -> LintReport {
    let rule = LocatedDirectiveRule(locations: locations, references: references)
    return try LintAnalyzer.analyze(MarkdownParser().parse(source),
        configuration: LintConfiguration(rules: [LintEffectiveRule(id: rule.descriptor.id, severity: .warning)]),
        catalog: LintRuleCatalog(rules: [rule]))
}

struct LintDirectiveTests {
    @Test func disableAndEnableAreScopedAndLeaveNativeAnalyzerUnchanged() throws {
        let source = "one \t\n<!-- gmsetzer-disable gmsetzer.trailing-whitespace -->\ntwo \t\n<!-- gmsetzer-enable gmsetzer.trailing-whitespace -->\nthree \t\n"
        let report = try directiveReport(source)
        #expect(findingLines(report) == [1, 5])
        #expect(report.directiveIssues.isEmpty)
        #expect(report.completeness == .complete)
        let old = try NativeAnalyzer.analyze(MarkdownParser().parse(source),
            configuration: NativeAnalysisConfiguration(rules: [.trailingWhitespace]))
        #expect(old.findings.count == 3)
        #expect(String(decoding: report.source, as: UTF8.self) == source)
    }

    @Test func lineAndNextLineUsePhysicalOriginalCoordinates() throws {
        let report = try directiveReport("ä <!-- gmsetzer-disable-line whitespace --> \t\r\n<!-- gmsetzer-disable-next-line -->\r\n😀 \t\r\nlast \t\r\n")
        #expect(findingLines(report) == [4])
        #expect(report.directiveIssues.isEmpty)
        let kept = try #require(report.findings.first)
        #expect(kept.fixes.count == 1)
        #expect(kept.fixes.first?.fix.edits.first?.expected == [32, 9])
    }

    @Test func fileDirectivesAlsoCoverEarlierTextAndEnableCannotEnableARule() throws {
        #expect(try directiveReport("before \t\n<!-- gmsetzer-disable-file whitespace -->\nafter \t\n").findings.isEmpty)
        #expect(try directiveReport("<!-- gmsetzer-enable -->\ntext \t\n", rules: []).findings.isEmpty)
    }

    @Test(arguments: ["`<!-- gmsetzer-disable -->`", "\\<!-- gmsetzer-disable -->", "&lt;!-- gmsetzer-disable -->",
                      "```\n<!-- gmsetzer-disable -->\n```", "    <!-- gmsetzer-disable -->",
                      "<script>\n<!-- gmsetzer-disable -->\n</script>", "<![CDATA[<!-- gmsetzer-disable -->]]>",
                      "<div title='<!-- gmsetzer-disable -->'></div>"])
    func literalsAndProtectedHTMLCannotSuppress(_ prefix: String) throws {
        let report = try directiveReport(prefix + "\n\ntext \t\n")
        #expect(report.findings.count == 1)
        #expect(report.directiveIssues.isEmpty)
    }

    @Test func commentsInsideHTMLAndProjectedContainersAreEligible() throws {
        let html = try directiveReport("<div>\n<!-- gmsetzer-disable -->\n</div>\n\ntext \t\n")
        #expect(html.findings.isEmpty)
        #expect(try directiveReport("<script>ignored</script><!-- gmsetzer-disable -->\n\ntext \t\n").findings.isEmpty)
        let quote = try directiveReport("> <!-- gmsetzer-disable-next-line\r\n> whitespace -->\r\n> ä \t\r\n\nlast \t\r\n")
        #expect(findingLines(quote) == [5])
        #expect(quote.directiveIssues.isEmpty)
    }

    @Test func selectorsAreAtomicAndIssuesAreSeparateAndTranslated() throws {
        let source = "<!-- gmsetzer-disable whitespace missing-rule -->\ntext \t\n"
        let report = try directiveReport(source)
        #expect(report.findings.count == 1)
        #expect(report.diagnosticReport.findings.count == 1)
        let issue = try #require(report.directiveIssues.first)
        #expect(issue.code == .unknownRule)
        #expect(String(decoding: report.source[issue.range.lowerBound..<issue.range.upperBound], as: UTF8.self)
            == "<!-- gmsetzer-disable whitespace missing-rule -->")
        #expect(LintMessages.text(for: issue.message, languageTag: "de").contains("Unbekannter"))
        #expect(LintMessages.text(for: issue.message, languageTag: "fr") == issue.message.defaultText)
    }

    @Test func unknownAndUnclosedNativeCommandsAreReported() throws {
        let unknown = try directiveReport("<!-- gmsetzer-disabl -->\ntext \t\n")
        #expect(unknown.directiveIssues.map(\.code) == [.unknownCommand])
        #expect(unknown.findings.count == 1)
        let unclosed = try directiveReport("<!-- gmsetzer-disable\n")
        #expect(unclosed.directiveIssues.map(\.code) == [.invalidSyntax])
    }

    @Test func policyDisabledAndOffModeDoNotInterpretComments() throws {
        let source = "<!-- gmsetzer-typo -->\n<!-- gmsetzer-disable -->\ntext \t\n"
        let disabled = try directiveReport(source, policy: .disabled)
        #expect(disabled.findings.count == 1)
        #expect(disabled.directiveIssues.isEmpty)
        let off = try LintAnalyzer.analyze(MarkdownParser().parse(source), configuration: .off)
        #expect(off.findings.isEmpty && off.directiveIssues.isEmpty)
        let ordinary = try directiveReport("<!-- markdownlint-disable -->\ntext \t\n")
        #expect(ordinary.findings.count == 1 && ordinary.directiveIssues.isEmpty)
        let markdownlint = try directiveReport("<!-- markdownlint-disable -->\ntext \t\n", policy: .markdownlint)
        #expect(markdownlint.findings.isEmpty && markdownlint.directiveIssues.isEmpty)
    }

    @Test func markdownlintCommentsReportWhatTheyCannotApply() throws {
        let rules: [LintRuleID] = [.trailingSpaces, .unusedSuppression]
        let source = """
        <!-- markdownlint-configure-file { "MD009": false } -->
        <!-- markdownlint-frobnicate -->
        <!-- markdownlint-disable MD999 MD009 -->
        x\u{20}
        <!-- markdownlint-enable MD047 MD009 -->
        <!-- markdownlint-disable-next-line
        -->
        y\u{20}
        <!-- markdownlint-disable-line MD010 --> z
        <!-- gmsetzer-disable-next-line gmsetzer.lint.trailing-spaces -->
        w\u{20}

        """
        let report = try directiveReport(source, rules: rules, policy: .markdownlint)
        #expect(report.directiveIssues.map(\.code) == [.unsupportedConstruct, .unknownCommand, .unknownRule,
                                                       .unsupportedConstruct, .invalidSyntax])
        #expect(report.directiveIssues[3].message.defaultText.contains("gmsetzer.lint.final-newline"))
        // Line 8 stays reported; the disable-line suppresses nothing (MD010 is off).
        #expect(report.findings.filter { $0.rule == .trailingSpaces }.count == 1)
        #expect(report.findings.filter { $0.rule == .unusedSuppression }.count == 1)
        #expect(LintMessages.text(for: report.directiveIssues[1].message, languageTag: "de").contains("markdownlint-frobnicate"))
    }

    @Test func suppressedCandidatesDoNotConsumeTheFindingBudget() throws {
        var control = LintRunControl(); control.maximumFindings = 1
        let report = try directiveReport("<!-- gmsetzer-disable-next-line -->\none \t\ntwo \t\n", control: control)
        #expect(findingLines(report) == [3])
        #expect(report.completeness == .complete)
    }

    @Test func directiveLimitAndCancellationNeverUseAPartialSuppressionMap() throws {
        var control = LintRunControl(); control.maximumDirectives = 1
        let source = "<!-- gmsetzer-disable -->\n<!-- gmsetzer-enable -->\ntext \t\n"
        let limited = try directiveReport(source, control: control)
        #expect(limited.completeness == .directiveLimitReached)
        #expect(limited.findings.isEmpty)
        control.isCancelled = { true }
        #expect(try directiveReport(source, control: control).completeness == .cancelled)
    }

    @Test func unusedSuppressionsAreOptInAndDoNotCountTheirOwnFindings() throws {
        let source = "<!-- gmsetzer-disable headings -->\ntext \t\n<!-- gmsetzer-disable-next-line whitespace -->\nhidden \t\n"
        let report = try directiveReport(source, rules: [trailing, .unusedSuppression])
        #expect(report.findings.map(\.rule) == [.unusedSuppression, trailing])
        #expect(findingLines(report) == [1, 2])
        #expect(try directiveReport(source).findings.map(\.rule) == [trailing])
    }

    @Test func repeatedDisablesHaveDistinctNonUnionedScopes() throws {
        let report = try directiveReport("<!-- gmsetzer-disable whitespace -->\n<!-- gmsetzer-disable whitespace -->\nhidden \t\n<!-- gmsetzer-enable whitespace -->\nvisible \t\n", rules: [trailing, .unusedSuppression])
        #expect(report.findings.map(\.rule) == [.unusedSuppression, trailing])
        #expect(findingLines(report) == [1, 5])
    }

    @Test(arguments: ["finding-limit", "cancelled", "directive-limit"])
    func incompleteRunsDoNotClaimSuppressionsAreUnused(_ stop: String) throws {
        var control = LintRunControl()
        let expected: LintCompleteness
        switch stop {
        case "finding-limit": control.maximumFindings = 0; expected = .findingLimitReached
        case "cancelled": control.isCancelled = { true }; expected = .cancelled
        default: control.maximumDirectives = 0; expected = .directiveLimitReached
        }
        let report = try directiveReport("<!-- gmsetzer-disable headings -->\ntext \t\n", rules: [trailing, .unusedSuppression], control: control)
        #expect(report.completeness == expected)
        #expect(report.findings.isEmpty)
        #expect(report.skippedRules.map(\.rule) == [.unusedSuppression])
        #expect(report.skippedRules.first?.reason.rawValue == "incomplete-run")
        #expect(report.skippedRules.first?.detail == expected.rawValue)
    }

    @Test(arguments: [",", "whitespace,", ",whitespace", "whitespace, ,headings"])
    func malformedSelectorListsCannotTurnIntoDisableAll(_ selectors: String) throws {
        let report = try directiveReport("<!-- gmsetzer-disable \(selectors) -->\ntext \t\n")
        #expect(report.directiveIssues.map(\.code) == [.invalidSyntax])
        #expect(report.findings.count == 1)
    }

    @Test func overlappingLineAndRegionSuppressionsDoNotHideUnusedEntries() throws {
        let source = "<!-- gmsetzer-disable whitespace -->\n<!-- gmsetzer-disable-next-line whitespace -->\ntext \t\n"
        let report = try directiveReport(source, rules: [trailing, .unusedSuppression])
        #expect(report.findings.isEmpty)
    }

    @Test func rangeContainmentAndDocumentLocationsHaveExplicitScopes() throws {
        let source = "<!-- gmsetzer-disable fixture -->\nA\n<!-- gmsetzer-enable fixture -->\nB\n"
        let a = source.utf8.distance(from: source.utf8.startIndex, to: try #require(source.utf8.firstIndex(of: 65)))
        let report = try locatedReport(source, locations: [.document, .source(SourceRange(0, source.utf8.count)),
            .line(start: a), .source(SourceRange(a, a + 1))])
        #expect(report.findings.map(\.diagnostic.location) == [.document, .source(SourceRange(0, source.utf8.count))])
        let file = "text\n<!-- gmsetzer-disable-file fixture -->\n"
        #expect(try locatedReport(file, locations: [.document, .line(start: 0), .source(SourceRange(0, 4)),
            .source(SourceRange(file.utf8.count, file.utf8.count))]).findings.isEmpty)
    }

    @Test func zeroWidthAtTheNextLineBoundaryIsNotHiddenButEOFIsAddressable() throws {
        let source = "<!-- gmsetzer-disable-next-line fixture -->\nA\nB\n"
        let b = source.utf8.distance(from: source.utf8.startIndex, to: try #require(source.utf8.firstIndex(of: 66)))
        #expect(try locatedReport(source, locations: [.source(SourceRange(b, b))]).findings.count == 1)
        let eof = "<!-- gmsetzer-disable-next-line fixture -->\n"
        #expect(try locatedReport(eof, locations: [.line(start: eof.utf8.count)]).findings.isEmpty)
    }

    @Test func qualifiedForeignSelectorsNeedVerifiedMappingsAndBareNamesRemainAmbiguous() throws {
        let revision = String(repeating: "a", count: 40)
        let reference = LintForeignRuleReference(catalogue: "markdownlint", identifier: "MD999", revision: revision)
        for (selector, code) in [("markdownlint/MD999", LintDirectiveIssueCode.unvalidatedAlias), ("MD999", .ambiguousSelector)] {
            let source = "<!-- gmsetzer-disable-file \(selector) -->\nx\n"
            let report = try locatedReport(source, locations: [.document], references: [reference])
            #expect(report.findings.count == 1)
            #expect(report.directiveIssues.map(\.code) == [code])
        }
        let verified = LintForeignRuleReference(catalogue: "markdownlint", identifier: "MD999", revision: revision,
            equivalence: LintEquivalence(optionParity: .verified, findingParity: .verified, fixParity: .unverified))
        let source = "<!-- gmsetzer-disable-file markdownlint/MD999 -->\nx\n"
        let report = try locatedReport(source, locations: [.document], references: [verified])
        #expect(report.findings.isEmpty && report.directiveIssues.isEmpty)
    }

    @Test func everyDirectiveIssueHasValidatedEnglishAndGermanText() {
        for code in [LintDirectiveIssueCode.invalidSyntax, .unknownCommand, .unknownRule, .ambiguousSelector,
                     .unvalidatedAlias, .unsupportedConstruct] {
            let issue = LintDirectiveIssue(code, range: SourceRange(0, 0), subject: "ä{subject}")
            #expect(LintMessages.text(for: issue.message, languageTag: "en-GB") == issue.message.defaultText)
            #expect(LintMessages.text(for: issue.message, languageTag: "de-AT") != issue.message.defaultText)
            #expect(LintMessages.text(for: issue.message, languageTag: "de").contains("ä{subject}"))
            let template = LintMessages.directiveTemplatesByKey[issue.message.key]!
            #expect(LintMessageTemplate.placeholders(in: template.english) == ["subject"])
            #expect(LintMessageTemplate.placeholders(in: template.german) == ["subject"])
        }
    }

    @Test func suppressionsCannotConcealInvalidRuleCoordinates() throws {
        let source = "<!-- gmsetzer-disable-file fixture -->\nä\n"
        let middle = source.utf8.count - 2
        #expect(throws: DiagnosticError.invalidLocation) {
            try locatedReport(source, locations: [.line(start: middle)])
        }
    }
}
