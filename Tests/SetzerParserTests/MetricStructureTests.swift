import GMSetzer
import Testing
@testable import SetzerAnalysis

struct MetricStructureTests {
    private func options(_ pairs: [(String, LintValue)]) -> LintObject { LintObject(pairs)! }
    private func prose(_ source: String) throws -> MetricText {
        let document = lintParser().parse(source), facts = RecommendedFacts(document: document, context: .init())
        return try MetricText.build(facts, node: #require(facts.nodes(.paragraph).first), isCancelled: { false })
    }
    private func run(_ source: String, _ rule: LintRuleID, _ pairs: [(String, LintValue)] = []) throws -> LintReport {
        try lintRecommended(source, rule: rule, options: options(pairs))
    }

    @Test func segmentationIsExplicitAboutUnicodeApostrophesAndPunctuation() throws {
        let text = try prose("Don't stop. Value 3.14? 中文。é 😀!\n")
        #expect(text.words.map(\.text) == ["Don't", "stop", "Value", "3", "14", "中文", "é"])
        #expect(text.sentences == 4)
        let omitted = try prose("one `hidden words` ![alt words](/img) [label](/destination) https://example.invalid\n")
        #expect(omitted.words.map(\.text) == ["one", "label"])
    }

    @Test func provenanceKeepsDecodedEntitiesAndFormattingOutOfProposals() throws {
        for source in ["git&#104;ub\n", "git**hub**\n", "[github](/map)\n", "git\nhub\n"] {
            let report = try run(source, .properNames, [("names", .array([.string(source.contains("\nhub") ? "Git Hub" : "GitHub")]))])
            #expect(report.findings.count == 1, "\(source)")
            #expect(report.findings[0].fixes.isEmpty, "\(source)")
            try report.findings[0].diagnostic.validate(in: report.source)
        }
        let literal = try run("github\n", .properNames, [("names", .array([.string("GitHub")]))])
        let fix = try #require(literal.findings.first?.fixes.first)
        #expect(fix.safety == .reviewRequired && fix.consent == [.caseChange])
        #expect(try fix.fix.applying(to: literal.source) == Array("GitHub\n".utf8))
        for source in ["<img src=\"/github.png\">\n", "<a href=\"/github\">link</a>\n", "a <span title=\"github\">b</span>\n"] {
            let html = try run(source, .properNames, [("names", .array([.string("GitHub")])), ("html_elements", .boolean(true))])
            #expect(html.findings.count == 1 && html.findings[0].fixes.isEmpty, "\(source)")
        }
        var stale = literal.source; stale[0] = 88
        #expect(throws: (any Error).self) { try fix.fix.applying(to: stale) }
    }

    @Test func scalarCaseExpansionAndCanonicalSpellingStayDistinct() throws {
        let expanded = try run("İ\n", .properNames, [("names", .array([.string("i\u{307}")]))])
        #expect(expanded.findings.count == 1)
        let fix = try #require(expanded.findings.first?.fixes.first)
        #expect(try fix.fix.applying(to: expanded.source) == Array("i\u{307}\n".utf8))
        let canonical = try run("é\n", .forbiddenTerms, [("terms", .array([.string("é")]))])
        #expect(canonical.findings.isEmpty)
        let partial = try run("İ\n", .forbiddenTerms, [("terms", .array([.string("i")])), ("whole_words", .boolean(false))])
        #expect(partial.findings.isEmpty)
    }

    @Test func automatonFindsOverlapsAndRespectsApostropheWordBoundaries() throws {
        let text = try prose("aaa can't can cant\n")
        var budget = MetricBudget(isCancelled: { false })
        let substrings = try MetricMatcher(["aa", "aaa"], sensitive: true).matches(text, wholeWords: false, budget: &budget)
        #expect(substrings.filter { $0.pattern == 0 }.count == 2)
        #expect(substrings.filter { $0.pattern == 1 }.count == 1)
        let words = try MetricMatcher(["can"], sensitive: true).matches(text, wholeWords: true, budget: &budget)
        #expect(words.count == 1 && text.range(words[0].start, words[0].end) == SourceRange(10, 13))
    }

    @Test func explicitReplacementPairsAreTheOnlySpellingDictionary() throws {
        let replacement = LintValue.object(options([("term", .string("teh")), ("replacement", .string("the"))]))
        let report = try run("teh harbor\n", .forbiddenTerms, [("replacements", .array([replacement]))])
        let fix = try #require(report.findings.first?.fixes.first)
        #expect(fix.safety == .reviewRequired)
        #expect(try fix.fix.applying(to: report.source) == Array("the harbor\n".utf8))
        #expect(try run("teh harbor\n", .forbiddenTerms).findings.isEmpty)
        let bad = try run("teh\n", .forbiddenTerms, [("replacements", .array([replacement, replacement]))])
        #expect(bad.completeness == .incompleteContext && bad.findings.isEmpty)
        let multiline = LintValue.object(options([("term", .string("teh")), ("replacement", .string("the\nnext"))]))
        let reflow = try run("teh\n", .forbiddenTerms, [("replacements", .array([multiline]))])
        #expect(reflow.findings.first?.fixes.first?.consent == [.reflow])
    }

    @Test func headingGlobsBacktrackAndKeepLevelsAndLiteralTitles() throws {
        let source = "# A\n\n## Map\n\n### X\n\n## Map\n\n### End\n"
        let options: [(String, LintValue)] = [("headings", .array([.string("# A"), .string("*"), .string("## Map"), .string("### End")]))]
        #expect(try run(source, .requiredHeadings, options).findings.isEmpty)
        let wrong = try run(source, .requiredHeadings, [("headings", .array([.string("# A"), .string("+"), .string("## Map"), .string("### End")]))])
        #expect(wrong.findings.count == 1)
        #expect(try run("# é\n", .requiredHeadings, [("headings", .array([.string("# é")]))]).findings.count == 1)
    }

    @Test func sectionQueriesIncludeBodiesWithoutRescanningNestedText() throws {
        let source = "# A\n\n## B\n\nBoat boat.\n\n# C\n\nOther.\n"
        let document = lintParser().parse(source), facts = RecommendedFacts(document: document, context: .init())
        let metrics = try facts.metrics(isCancelled: { false })
        #expect(metrics.sections.map(\.title) == ["A", "B", "C"])
        #expect(metrics.wordCount(metrics.blockRange(metrics.sections[0])) == 2)
        #expect(metrics.wordCount(metrics.blockRange(metrics.sections[0], subsections: false)) == 0)
        let report = try run(source, .termOccurrence, [("terms", .array([.string("boat")])), ("scope", .string("section")), ("maximum", .integer(1))])
        #expect(report.findings.count == 2)
        #expect(report.findings.allSatisfy { $0.diagnostic.message.arguments["actual"] == .integer(2) })
    }

    @Test func bodyRequirementsUseLiteralAndBoundedWholeBlockGlobProfiles() throws {
        let source = "# H\n\nblue **boat**\n\nmap\n"
        #expect(try run(source, .sectionRequiredContent, [("patterns", .array([.string("*boat")]))]).findings.isEmpty)
        #expect(try run(source, .sectionRequiredContent, [("required", .array([.string("boat map")]))]).findings.count == 1)
        let invalid = try run("", .sectionRequiredContent, [("patterns", .array([.string("[a-z]")]))])
        #expect(invalid.completeness == .incompleteContext)
        #expect(try run("# H\n\n`hidden`\n", .sectionRequiredContent, [("patterns", .array([.string("*\0*")]))]).completeness == .incompleteContext)
    }

    @Test func emptySectionsRecognizeNonProseBodiesAndIgnoreComments() throws {
        for body in ["```\nx\n```\n", "![ ](/img)\n", "---\n", "| a |\n|---|\n", "<div>content</div>\n"] {
            #expect(try run("# H\n\n" + body, .emptySection).findings.isEmpty)
        }
        #expect(try run("# H\n\n<!-- note -->\n\n[x]: /path\n", .emptySection).findings.count == 1)
    }

    @Test func paragraphBoundaryProposalsPreserveBOMQuotesAndLineEndings() throws {
        for eol in ["\n", "\r\n", "\r"] {
            for (input, expected) in [("\u{FEFF}# H\ntext\n", "\u{FEFF}# H\n\ntext\n"),
                                      ("> # H\n> text\n", "> # H\n>\n> text\n"),
                                      ("# H\n\n\ntext\n", "# H\n\ntext\n")] {
                func replacingEOL(_ value: String) -> String { value.split(separator: "\n", omittingEmptySubsequences: false).joined(separator: eol) }
                let source = replacingEOL(input), report = try run(source, .blankLinesAroundParagraphs)
                let fix = try #require(report.findings.first?.fixes.first)
                #expect(fix.safety == .reviewRequired && fix.consent == [.reflow])
                let changed = try fix.fix.applying(to: report.source)
                #expect(changed == Array(replacingEOL(expected).utf8))
                #expect(try run(String(decoding: changed, as: UTF8.self), .blankLinesAroundParagraphs).findings.isEmpty)
            }
        }
    }

    @Test func indentationCorrectionsRetainListAndQuotePrefixes() throws {
        for (source, expected) in [("one\n  two\n", "one\ntwo\n"), ("> one\n>   two\n", "> one\n> two\n"),
                                   ("- one\n    two\n", "- one\n  two\n"), ("- [ ] one\n    two\n", "- [ ] one\n  two\n"),
                                   ("> - one\n>     two\n", "> - one\n>   two\n")] {
            let report = try run(source, .paragraphIndentation)
            let fix = try #require(report.findings.first?.fixes.first)
            let changed = try fix.fix.applying(to: report.source)
            #expect(changed == Array(expected.utf8), "\(source)")
            #expect(HTMLRenderer().render(lintParser().parse(bytes: changed)) == HTMLRenderer().render(lintParser().parse(source)))
            #expect(try run(expected, .paragraphIndentation).findings.isEmpty)
        }
        let partial = try run("> one\n>\ttwo\n", .paragraphIndentation)
        #expect(partial.findings.count == 1 && partial.findings[0].fixes.isEmpty)
        for source in ["-\n  one\n  two\n", "1.\n   one\n   two\n", "> -\n>   one\n>   two\n"] {
            #expect(try run(source, .paragraphIndentation).findings.isEmpty, "\(source)")
        }
        for source in ["-     \n  one\n   two\n", "1.     \n   one\n    two\n", "> -     \n>   one\n>    two\n"] {
            let report = try run(source, .paragraphIndentation)
            #expect(report.findings.count == 1, "\(source)")
            let changed = try #require(report.findings.first?.fixes.first).fix.applying(to: report.source)
            #expect(try run(String(decoding: changed, as: UTF8.self), .paragraphIndentation).findings.isEmpty)
            #expect(HTMLRenderer().render(lintParser().parse(bytes: changed)) == HTMLRenderer().render(lintParser().parse(source)))
        }
    }

    @Test func tokenizerCountsTheOriginalSnapshotAndReportsItsIdentity() throws {
        let source = "\u{FEFF}日\r\n", bytes = Array(source.utf8)
        let tokenizer = LintTokenizer(name: "declared-counter") { input in #expect(input.elementsEqual(bytes)); return 9 }
        let report = try lintRecommended(source, rule: .tokenBudget, options: options([("maximum", .integer(8))]), tokenizer: tokenizer)
        #expect(report.findings.first?.diagnostic.message.arguments["actual"] == .integer(9))
        #expect(report.findings.first?.diagnostic.message.arguments["counter"] == .string("declared-counter"))
        let negative = try lintRecommended(source, rule: .tokenBudget, tokenizer: .init(name: "bad", count: { _ in -1 }))
        #expect(negative.completeness == .incompleteContext && negative.findings.isEmpty)
        let estimate = try run(source, .tokenBudget, [("mode", .string("estimate")), ("maximum", .integer(0))])
        #expect(estimate.findings.first?.diagnostic.message.arguments["actual"] == .integer(2))
        #expect(estimate.findings.first?.diagnostic.message.arguments["counter"] == .string("estimate:utf8-bytes/4"))
    }

    @Test func settingsAvailabilityUnderstandsTheExplicitEstimateOption() throws {
        let catalog = LintRuleCatalog.builtIn
        #expect(catalog.availability(of: .tokenBudget, in: .init()).reason == .missingRequirement)
        #expect(catalog.availability(of: .tokenBudget, in: .init(), options: options([("mode", .string("estimate"))])).isAvailable)
        let missing = try run("text", .tokenBudget)
        #expect(missing.skippedRules.first?.reason == .missingRequirement)
        #expect(missing.skippedRules.first?.detail == LintContextRequirement.tokenizer.rawValue)
    }

    @Test func EnglishReadabilityAndLexicalDensityExposeTheirInputs() throws {
        let text = try prose("The cat sat.")
        #expect(text.words.count == 3 && text.sentences == 1 && text.englishSyllables == 3)
        let report = try run("The cat sat.", .paragraphReadability, [("minimum_words", .integer(1)), ("minimum", .integer(121))])
        #expect(report.findings.first?.diagnostic.message.arguments["score"] == .string("119.2"))
        #expect(report.findings.first?.diagnostic.message.arguments["syllables"] == .integer(3))
        let unsupported = try run("Café", .paragraphReadability, [("minimum_words", .integer(1))])
        #expect(unsupported.completeness == .incompleteContext)
        #expect(try run("é", .paragraphReadability, [("minimum_words", .integer(1))]).completeness == .incompleteContext)
        let density = try run("the boat", .paragraphConciseness, [("minimum_words", .integer(1)), ("minimum", .integer(51))])
        #expect(density.findings.first?.diagnostic.message.arguments["score"] == .string("50.0"))
    }

    @Test func limitsAndCancellationNeverBecomeCleanSuccess() throws {
        let oversized = try run(String(repeating: "a", count: 1_000_001), .wordRepetition)
        #expect(oversized.completeness == .incompleteContext && oversized.findings.isEmpty)
        #expect(try run(String(repeating: "a", count: 1_000_001), .requiredHeadings).completeness == .complete)
        let tooMany = try run("text", .forbiddenTerms, [("terms", .array((0..<257).map { .string("word" + String($0)) }))])
        #expect(tooMany.completeness == .incompleteContext)
        var budget = MetricBudget(isCancelled: { false }); budget.remaining = 1
        let matcher = try MetricMatcher(["a"], sensitive: false)
        #expect(throws: (any Error).self) { try matcher.matches(try prose("aaa"), wholeWords: false, budget: &budget) }
        var cancelled = MetricBudget(isCancelled: { true })
        #expect(throws: LintStop.cancelled) { try matcher.matches(try prose("aaa"), wholeWords: false, budget: &cancelled) }
        let configuration = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [.init(selector: LintRuleID.forbiddenTerms.rawValue,
            setting: .init(enabled: true, options: options([("terms", .array([.string("bad")]))])))])]).configuration
        var control = LintRunControl(); control.maximumFindings = 0
        let limited = try LintAnalyzer.analyze(lintParser().parse("bad"), configuration: configuration, control: control)
        #expect(limited.completeness == .findingLimitReached && limited.findings.isEmpty)
        control.isCancelled = { true }
        #expect(try LintAnalyzer.analyze(lintParser().parse("bad"), configuration: configuration, control: control).completeness == .cancelled)
    }

    @Test func malformedBytesRetainDiagnosticRangesAndNeverGainReplacements() throws {
        let bytes = [UInt8(0xFF)] + Array(" bad\r\n".utf8)
        let configuration = LintConfigurationCompiler.compile([.init(origin: "host", assignments: [.init(selector: LintRuleID.forbiddenTerms.rawValue,
            setting: .init(enabled: true, options: options([("terms", .array([.string("bad")]))])))])]).configuration
        let report = try LintAnalyzer.analyze(lintParser().parse(bytes: bytes), configuration: configuration)
        #expect(report.findings.count == 1)
        #expect(report.findings.first?.diagnostic.location == .source(SourceRange(2, 5)))
        try report.findings[0].diagnostic.validate(in: bytes)
        #expect(report.findings[0].fixes.isEmpty)
    }

    @Test func presetsAndUnverifiedForeignMappingsRemainExplicit() throws {
        #expect(LintConfigurationCompiler.compile([.init(origin: "host", preset: .recommended)]).configuration.effectiveRules(for: nil).count == 12)
        #expect(LintConfigurationCompiler.compile([.init(origin: "host", preset: .markdownlint)]).configuration.effectiveRules(for: nil).count == 37)
        for selector in ["markdownlint/MD043", "markdownlint/MD044"] {
            #expect(LintRuleCatalog.builtIn.resolve(selector).status == .unvalidatedAlias)
            #expect(LintConfigurationCompiler.compile([.init(origin: "host", assignments: [.init(selector: selector, setting: .init(enabled: true))])]).issues.first?.code == .unvalidatedAlias)
        }
        for rule in RecommendedRule.metricRules.map({ $0.descriptor.id }) {
            let report = try lintRecommended("Text", rule: rule, extensions: ["mdx"], tokenizer: .init(name: "counter", count: { _ in 0 }))
            #expect(report.completeness == .incompleteContext && report.skippedRules.first?.reason == .unsupportedSyntax)
        }
    }

    @Test func allConfiguredSelectionsAndGlobalMatchWorkAreBounded() throws {
        let many = LintValue.array((0..<257).map { .string("name" + String($0)) })
        for (rule, pairs) in [(LintRuleID.wordRepetition, [("ignore", many)]),
                              (.paragraphConciseness, [("stop_words", many)]),
                              (.sectionRequiredContent, [("headings", many)]),
                              (.sectionRequiredContent, [("headings", many), ("required", .array([.string("word")]))])] {
            #expect(try run("# H\n\nword\n", rule, pairs).completeness == .incompleteContext)
        }
        var budget = MetricBudget(isCancelled: { false }); budget.matchesRemaining = 1
        let matcher = try MetricMatcher(["aa"], sensitive: true), text = try prose("aaa")
        #expect(throws: (any Error).self) { try matcher.matches(text, wholeWords: false, budget: &budget) }
        let globs = LintValue.array(Array(repeating: .string(String(repeating: "a", count: 255)), count: 65))
        #expect(try run("", .sectionRequiredContent, [("patterns", globs)]).completeness == .incompleteContext)
        #expect(try run("", .termOccurrence, [("minimum", .integer(2)), ("maximum", .integer(1))]).completeness == .incompleteContext)
    }

    @Test func arbitraryByteProjectionsAndEditsRetainTheirSnapshotRanges() throws {
        let pair = LintValue.object(options([("term", .string("bad")), ("replacement", .string("good"))]))
        let config = LintConfigurationCompiler.compile([.init(origin: "bytes", assignments: [.init(selector: LintRuleID.forbiddenTerms.rawValue,
            setting: .init(enabled: true, options: options([("replacements", .array([pair]))])))])]).configuration
        var seed: UInt64 = 0xC0FFEE
        for _ in 0..<120 {
            seed = seed &* 6364136223846793005 &+ 1
            let prefix = (0..<Int(seed % 64)).map { _ -> UInt8 in seed = seed &* 6364136223846793005 &+ 1; return UInt8(truncatingIfNeeded: seed >> 32) }
            let bytes = prefix + Array(" bad\r\n".utf8), document = lintParser().parse(bytes: bytes)
            let first = try LintAnalyzer.analyze(document, configuration: config), second = try LintAnalyzer.analyze(document, configuration: config)
            #expect(first.findings == second.findings && first.completeness == second.completeness)
            for finding in first.findings {
                try finding.diagnostic.validate(in: bytes)
                for fix in finding.fixes { _ = try fix.fix.applying(to: bytes) }
            }
        }
    }
}
