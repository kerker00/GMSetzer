import GMSetzer
import Testing
@testable import SetzerAnalysis

struct LintSkipMessageTests {
    private func configuration(_ ids: [LintRuleID]) throws -> LintConfiguration {
        let result = LintConfigurationCompiler.compile([.init(origin: "host", assignments:
            ids.map { .init(selector: $0.rawValue, setting: .init(enabled: true)) })])
        #expect(result.issues.isEmpty)
        return result.configuration
    }

    @Test func prerequisiteAndDeferredSkipsRetainDetailsAndGainMessages() throws {
        let document = MarkdownParser().parse("")
        let report = try LintAnalyzer.analyze(document,
            configuration: configuration([.fileExtension, .footnoteUndefined, .crossFileLinks, .unusedSuppression]))
        let expected: [LintSkipReason: String] = [
            .missingRequirement: "document-key", .missingExtension: "footnotes",
            .workspaceScope: "workspace", .incompleteRun: "incomplete-context",
        ]
        #expect(report.skippedRules.count == expected.count)
        for skip in report.skippedRules {
            #expect(skip.detail == expected[skip.reason])
            #expect(skip.message.defaultText == skip.detail)
            #expect(skip.message.key == "gmsetzer.lint.skip.reason." + skip.reason.rawValue)
            #expect(skip.message.arguments["detail"] == .string(skip.detail))
            #expect(LintMessages.text(for: skip.message, languageTag: "en") == skip.detail)
            #expect(LintMessages.text(for: skip.message, languageTag: "de") != skip.detail)
        }
        let unknown = try #require(LintRuleID("gmsetzer.lint.not-registered"))
        let unknownReport = try LintAnalyzer.analyze(document, configuration:
            .init(rules: [.init(id: unknown, severity: .warning)]))
        let skip = try #require(unknownReport.skippedRules.first)
        #expect(skip.reason == .unknownRule && skip.detail.isEmpty)
        #expect(skip.message.defaultText.isEmpty)
        #expect(skip.message.key == "gmsetzer.lint.skip.reason.unknown-rule")
        #expect(!LintMessages.text(for: skip.message, languageTag: "de").isEmpty)
    }

    @Test func everyBuiltInPrerequisiteSkipHasAKey() throws {
        let result = LintConfigurationCompiler.compile([.init(origin: "all", assignments:
            LintRuleCatalog.builtIn.descriptors.map { .init(selector: $0.id.rawValue, setting: .init(enabled: true)) })])
        #expect(result.issues.isEmpty)
        let report = try LintAnalyzer.analyze(MarkdownParser().parse(""), configuration: result.configuration)
        #expect(!report.skippedRules.isEmpty)
        for skip in report.skippedRules {
            #expect(!skip.message.key.isEmpty)
            #expect(skip.message.defaultText == skip.detail)
            #expect(LintMessages.text(for: skip.message, languageTag: "de-AT") != skip.detail)
        }
    }

    @Test func unsupportedTemplatesHaveUniqueKeysAndCompleteTranslations() throws {
        #expect(LintUnsupportedCode.allCases.count == 126)
        #expect(Set(LintMessages.unsupportedTemplates.map(\.key)).count == 126)
        for code in LintUnsupportedCode.allCases {
            let template = code.template
            let names = try #require(LintMessageTemplate.placeholders(in: template.english))
            #expect(names == LintMessageTemplate.placeholders(in: template.german))
            let arguments = Dictionary(uniqueKeysWithValues: names.map { ($0, SyntaxValue.string("U\u{308}ber {raw} %2F")) })
            let problem = LintUnsupportedSyntax(code, arguments: arguments)
            #expect(problem.message.key == "gmsetzer.lint.skip.unsupported." + code.rawValue)
            #expect(problem.detail == LintMessageTemplate.render(template.english, arguments: arguments))
            #expect(LintMessages.text(for: problem.message, languageTag: "en-GB") == problem.detail)
            #expect(LintMessages.text(for: problem.message, languageTag: "de")
                == LintMessageTemplate.render(template.german, arguments: arguments))
            #expect(LintMessages.text(for: problem.message, languageTag: "de") != problem.detail)
            #expect(LintMessages.text(for: problem.message, languageTag: "fr") == problem.detail)
        }
        for template in LintMessages.skipReasonTemplates {
            #expect(LintMessageTemplate.placeholders(in: template.english)
                == LintMessageTemplate.placeholders(in: template.german))
        }
        let missing = DiagnosticMessage("gmsetzer.lint.skip.unsupported.missing-include-parse", defaultText: "Fallback")
        #expect(LintMessages.text(for: missing, languageTag: "de") == "Fallback")
    }

    @Test func workspacePathSkipsAreTranslatedAtTheirOrigin() throws {
        let key = try #require(LintDocumentKey(path: "index.md"))
        let cases = [
            ("../outside.md", "link-escapes-root", "Relative link escapes the workspace root.", "Der relative Link verlässt die Workspace-Wurzel."),
            ("bad%ZZ.md", "malformed-local-percent-encoding", "Malformed percent encoding in a local destination.", "Fehlerhafte Prozentcodierung in einem lokalen Linkziel."),
            ("dir%2Fmap.md", "encoded-path-separator", "Encoded path separators are unsupported.", "Codierte Pfadtrenner werden nicht unterstützt."),
        ]
        for (destination, code, english, german) in cases {
            let snapshot = LintWorkspaceSnapshot(documents: [.init(key: key,
                document: MarkdownParser().parse("[guide](\(destination))\n"))], isComplete: true)
            let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration([.crossFileLinks]))
            let skip = try #require(report.documents.first?.report.skippedRules.first)
            #expect(skip.reason == .unsupportedSyntax)
            #expect(skip.detail == english && skip.message.defaultText == english)
            #expect(skip.message.key == "gmsetzer.lint.skip.unsupported." + code)
            #expect(LintMessages.text(for: skip.message, languageTag: "de") == german)
        }
    }

    @Test func generatedSkipsRetainExactDynamicPathArguments() throws {
        let key = try #require(LintDocumentKey(path: "index.md"))
        let missing = try #require(LintDocumentKey(path: "U\u{308}ber.md"))
        var context = LintContext()
        context.generatedRegions = [.init(kind: .include, range: SourceRange(0, 0), inputs: [missing])]
        let snapshot = LintWorkspaceSnapshot(documents: [.init(key: key, document: MarkdownParser().parse(""), context: context)], isComplete: true)
        let report = try LintWorkspaceAnalyzer.analyze(snapshot, configuration: configuration([.includeSync]))
        let skip = try #require(report.documents.first?.report.skippedRules.first)
        #expect(skip.message.key == "gmsetzer.lint.skip.unsupported.missing-include-parse")
        #expect(skip.detail == "Include input parse was not supplied: " + missing.rawValue)
        guard case .string(let value) = skip.message.arguments["document"] else {
            Issue.record("Missing document argument"); return
        }
        #expect(value.utf8.elementsEqual(missing.rawValue.utf8))
        #expect(LintMessages.text(for: skip.message, languageTag: "de") == "Der Parse der Include-Eingabe wurde nicht übergeben: " + missing.rawValue)
    }

    @Test func cachedWorkspaceFailuresPreserveTheirMessageAndArguments() throws {
        let key = try #require(LintDocumentKey(path: "U\u{308}ber.md"))
        let snapshot = LintWorkspaceSnapshot(documents: [.init(key: key, document: MarkdownParser().parse(""))], isComplete: true)
        let facts = try WorkspaceFacts(snapshot, control: .init())
        var messages: [DiagnosticMessage] = []
        for _ in 0..<2 {
            do { _ = try facts.metadata(key); Issue.record("Expected missing frontmatter context") }
            catch let problem as LintUnsupportedSyntax { messages.append(problem.message) }
        }
        #expect(messages.count == 2 && messages[0] == messages[1])
        let message = try #require(messages.first)
        #expect(message.key == "gmsetzer.lint.skip.unsupported.missing-workspace-frontmatter")
        #expect(message.defaultText == "A workspace metadata target lacks frontmatter context: " + key.rawValue)
        #expect(LintMessages.text(for: message, languageTag: "de") == "Einem Workspace-Metadatenziel fehlt der Frontmatter-Kontext: " + key.rawValue)
    }

    @Test func typedMetadataSkipsReuseTheOriginalMessage() throws {
        let document = lintParser(["frontmatter"]).parse("---\na: [\n---\n")
        let issue = try #require(LintMetadataReader.read(document).issues.first)
        var context = LintContext(); context.extensions = ["frontmatter"]
        let report = try LintAnalyzer.analyze(document, context: context,
            configuration: configuration([.frontmatterKeyOrder]))
        let skip = try #require(report.skippedRules.first)
        #expect(skip.message == issue.message)
        #expect(skip.detail == issue.message.defaultText)
        #expect(LintMessages.text(for: skip.message, languageTag: "de") != skip.detail)
    }
}
