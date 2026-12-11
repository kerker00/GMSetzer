import GMSetzer
@testable import SetzerAnalysis
import Testing

/// Fails the test whenever it runs; used to prove that nothing runs.
private struct ForbiddenRule: LintRule {
    let descriptor = LintRuleDescriptor(id: LintRuleID("gmsetzer.lint.forbidden")!,
        displayName: DiagnosticMessage("gmsetzer.lint.forbidden.name", defaultText: "forbidden"),
        explanation: DiagnosticMessage("gmsetzer.lint.forbidden.explanation", defaultText: "forbidden"),
        category: .structure)
    var messages: [LintMessageTemplate] { testMessages(for: descriptor) }
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        Issue.record("a rule ran although linting is off")
    }
}

/// Emits one finding at the first byte with a safe and a review-required fix.
private struct FixingRule: LintRule {
    let descriptor = LintRuleDescriptor(id: LintRuleID("gmsetzer.lint.fixing")!,
        displayName: DiagnosticMessage("gmsetzer.lint.fixing.name", defaultText: "fixing"),
        explanation: DiagnosticMessage("gmsetzer.lint.fixing.explanation", defaultText: "fixing"),
        category: .structure, fixes: .mixed)
    var messages: [LintMessageTemplate] {
        testMessages(for: descriptor) + ["finding", "safe", "review", "reason"].map {
            LintMessageTemplate("gmsetzer.lint.fixing." + $0, english: $0, german: $0)
        }
    }
    func check(_ walk: LintWalk, setting: LintEffectiveRule, into sink: inout LintSink) throws {
        func message(_ name: String) -> DiagnosticMessage { DiagnosticMessage("gmsetzer.lint.fixing." + name, defaultText: name) }
        let edit = SuggestedEdit(range: SourceRange(0, 1), expected: "#", replacement: "##")
        let safe = try SuggestedFix(message: message("safe"), edits: [edit])
        let review = try SuggestedFix(message: message("review"), edits: [edit])
        let diagnostic = try DocumentDiagnostic(provider: LintAnalyzer.provider, code: descriptor.id.rawValue,
            category: .style, severity: setting.severity, message: message("finding"),
            location: .source(SourceRange(0, 1)), fixes: [safe, review])
        try sink.emit(LintFinding(rule: descriptor.id, diagnostic: diagnostic, fixes: [
            LintFixDescriptor(fix: safe, safety: .safe),
            LintFixDescriptor(fix: review, safety: .reviewRequired, reason: message("reason"))]))
    }
}

private func id(_ name: String) -> LintRuleID { LintRuleID("gmsetzer.lint." + name)! }

private func read(_ text: String, origin: String = "host") -> LintConfigurationReadResult {
    LintConfigurationReader.read(LintConfigurationSource(origin: origin, bytes: Array(text.utf8)))
}

/// A layer without ranges, which writing does not keep.
private func withoutRanges(_ layer: LintConfigurationLayer) -> LintConfigurationLayer {
    func strip(_ list: [LintRuleAssignment]) -> [LintRuleAssignment] {
        list.map { LintRuleAssignment(selector: $0.selector, setting: $0.setting) }
    }
    var copy = layer
    copy.assignments = strip(layer.assignments)
    copy.pathOverrides = layer.pathOverrides.map { LintPathOverride(patterns: $0.patterns, assignments: strip($0.assignments)) }
    return copy
}

/// Effective rules without origins, which only explain.
private func behaviour(_ configuration: LintConfiguration, _ key: String?) -> [String] {
    configuration.effectiveRules(for: key.flatMap(LintDocumentKey.init(path:))).map {
        $0.id.rawValue + ":" + LintConfiguration.severityName($0.severity) + ":"
            + LintValue.object($0.options).canonicalJSON + ($0.whenExtensionsPresent ? ":if" : "")
    }
}

/// Every option descriptor of a rule, nested object fields included.
private func allOptions(_ options: [LintOptionDescriptor]) -> [LintOptionDescriptor] {
    options.flatMap { [$0] + allOptions($0.kind.fields ?? []) + allOptions($0.kind.element?.fields ?? []) }
}

struct LintSettingsTests {
    @Test func theGlobalOffSwitchDoesNoRuleWork() throws {
        let catalog = try LintRuleCatalog(rules: [ForbiddenRule()])
        let document = MarkdownParser().parse("# A\n<!-- gmsetzer-lint-disable -->\n")
        let report = try LintAnalyzer.analyze(document, configuration: .off, catalog: catalog)
        #expect(report.findings.isEmpty && report.skippedRules.isEmpty && report.directiveIssues.isEmpty)
        #expect(report.completeness == .complete)
        // Compiled settings that select nothing are equally off.
        let none = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", preset: LintPreset.none)], catalog: catalog)
        #expect(none.configuration.identity == LintConfiguration.off.identity)
        _ = try LintAnalyzer.analyze(document, configuration: none.configuration, catalog: catalog)
    }

    @Test func theFixOfferFiltersProposalsButKeepsFindings() throws {
        let catalog = try LintRuleCatalog(rules: [FixingRule()])
        let document = MarkdownParser().parse("# A\n")
        var identities = Set<String>()
        for (offer, expected) in [(LintFixOffer.all, 2), (.safe, 1), (.none, 0)] {
            let result = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", assignments: [
                LintRuleAssignment(selector: "gmsetzer.lint.fixing", setting: LintRuleSetting(enabled: true))], fixes: offer)],
                catalog: catalog)
            #expect(result.issues.isEmpty && result.configuration.fixes == offer)
            identities.insert(result.configuration.identity)
            let report = try LintAnalyzer.analyze(document, configuration: result.configuration, catalog: catalog)
            let finding = try #require(report.findings.first)
            #expect(report.findings.count == 1)
            #expect(finding.fixes.count == expected && finding.diagnostic.fixes == finding.fixes.map(\.fix))
            #expect(finding.fixes.allSatisfy { offer != .safe || $0.safety == .safe })
            #expect(report.diagnosticReport.findings.first?.fixes.count == expected)
        }
        #expect(identities.count == 3)
        // The nearest layer that sets an offer wins; files carry it as `fixes`.
        let layers = [LintConfigurationLayer(origin: "a", fixes: LintFixOffer.none), LintConfigurationLayer(origin: "b"),
                      try #require(read(#"{"fixes": "safe"}"#).layer)]
        #expect(LintConfigurationCompiler.compile(layers).configuration.fixes == .safe)
        #expect(LintConfigurationCompiler.compile(Array(layers.prefix(2))).configuration.fixes == LintFixOffer.none)
        let invalid = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "a", fixes: LintFixOffer(rawValue: "some"))])
        #expect(invalid.issues.map(\.code) == [.invalidValue] && invalid.configuration.fixes == .all)
        #expect(read(#"{"fixes": 1}"#).issues.map(\.code) == [.invalidValue])
    }

    @Test func everyBuiltInOptionHasAPublicShapeDefaultAndExplanation() throws {
        let controls: Set<LintOptionControl> = [.boolean, .integer, .number, .choice, .string, .stringList,
                                               .regularExpression, .list, .object, .oneOf]
        var count = 0
        for descriptor in LintRuleCatalog.builtIn.descriptors {
            for option in allOptions(descriptor.options) {
                count += 1
                let kind = option.kind, name = "\(descriptor.id.rawValue).\(option.name)"
                #expect(controls.contains(kind.control), "\(name)")
                #expect(kind.accepts(option.defaultValue), "\(name) default")
                #expect((kind.integerRange != nil) == (kind.control == .integer), "\(name)")
                #expect((kind.numberRange != nil) == (kind.control == .number), "\(name)")
                #expect((kind.choices != nil) == (kind.control == .choice), "\(name)")
                #expect((kind.element != nil) == (kind.control == .list), "\(name)")
                #expect((kind.fields != nil) == (kind.control == .object), "\(name)")
                #expect((kind.alternatives != nil) == (kind.control == .oneOf), "\(name)")
                if let choices = kind.choices { #expect(choices.allSatisfy { kind.accepts(.string($0)) }, "\(name)") }
                if let range = kind.integerRange {
                    #expect(kind.accepts(.integer(range.lowerBound)) && kind.accepts(.integer(range.upperBound)))
                    if range.upperBound < Int.max { #expect(!kind.accepts(.integer(range.upperBound + 1)), "\(name)") }
                }
                for language in ["en", "de"] {
                    let text = LintMessages.text(for: option.explanation, languageTag: language)
                    #expect(!text.isEmpty && text != option.explanation.key, "\(name) \(language)")
                }
                #expect(LintMessages.text(for: option.explanation, languageTag: "en") == option.explanation.defaultText)
            }
        }
        #expect(count > 20)
        // The shape accessors describe every kind, including nested ones.
        let nested = LintOptionKind.list(of: .object([LintOptionDescriptor(name: "level", kind: .integer(in: 1...6),
            defaultValue: .integer(1), explanation: DiagnosticMessage("x", defaultText: "x"))]))
        #expect(nested.control == .list && nested.element?.control == .object)
        #expect(nested.element?.fields?.first?.kind.integerRange == 1...6)
        #expect(LintOptionKind.number(in: 0...1).numberRange == 0...1 && LintOptionKind.choice(["a"]).choices == ["a"])
        #expect(nested.accepts(.array([.object(LintObject([("level", .integer(2))])!)])))
        #expect(!nested.accepts(.array([.object(LintObject([("level", .integer(7))])!)])))
    }

    @Test func writingAndReadingAHostLayerRoundTrips() throws {
        let options = try #require(LintObject([("maximum", .integer(3)), ("ratio", .number(0.25)),
            ("names", .array([.string("Ä \"quoted\"\n\t\u{1}"), .string("")])), ("flag", .boolean(false)),
            ("nested", .object(LintObject([("x", .null), ("y", .array([]))])!)), ("empty", .object(.empty))]))
        let layer = LintConfigurationLayer(origin: "host", preset: .recommended, assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.heading-increment", setting: LintRuleSetting(enabled: true)),
            LintRuleAssignment(selector: "whitespace", setting: LintRuleSetting(enabled: false)),
            LintRuleAssignment(selector: "markdownlint/MD010", setting: LintRuleSetting(enabled: true, severity: .error)),
            LintRuleAssignment(selector: "gmsetzer.lint.empty-link", setting: LintRuleSetting(enabled: false, severity: .information)),
            LintRuleAssignment(selector: "gmsetzer.lint.trailing-spaces", setting: LintRuleSetting(severity: .warning)),
            LintRuleAssignment(selector: "unknown-selector", setting: LintRuleSetting(options: options)),
            LintRuleAssignment(selector: "gmsetzer.lint.final-newline", setting: LintRuleSetting()),
        ], pathOverrides: [
            LintPathOverride(patterns: ["docs/**", "*.md"], assignments: [
                LintRuleAssignment(selector: "headings", setting: LintRuleSetting(enabled: true, options: options))]),
            LintPathOverride(patterns: ["empty/*"], assignments: []),
        ], directives: .disabled, fixes: .safe)
        let written = LintConfigurationWriter.write(layer, extends: ["../base.json", "team.json"])
        #expect(written.issues.isEmpty)
        let bytes = try #require(written.bytes)
        let back = read(String(decoding: bytes, as: UTF8.self))
        #expect(back.issues.isEmpty)
        #expect(back.extends == ["../base.json", "team.json"])
        #expect(try withoutRanges(#require(back.layer)) == layer)
        // Deterministic, and stable when written again.
        #expect(LintConfigurationWriter.write(layer, extends: ["../base.json", "team.json"]).bytes == bytes)
        #expect(LintConfigurationWriter.write(try #require(back.layer), extends: back.extends).bytes == bytes)
        // Compiling the read file behaves like the layer itself.
        let readBack = LintConfigurationCompiler.compile([try #require(back.layer)]).configuration
        let original = LintConfigurationCompiler.compile([layer]).configuration
        #expect(readBack.identity == original.identity)
        for key in [nil, "docs/a.md", "a.md"] { #expect(behaviour(readBack, key) == behaviour(original, key)) }

        let small = LintConfigurationLayer(origin: "host", preset: LintPreset.none, assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.hard-tabs", setting: LintRuleSetting(enabled: true, severity: .error,
                options: LintObject([("code_blocks", .boolean(false))])!))])
        #expect(String(decoding: try #require(LintConfigurationWriter.write(small).bytes), as: UTF8.self) == """
            {
              "preset": "none",
              "rules": {
                "gmsetzer.lint.hard-tabs": {
                  "enabled": true,
                  "severity": "error",
                  "options": {
                    "code_blocks": false
                  }
                }
              }
            }

            """)
        #expect(LintConfigurationWriter.write(LintConfigurationLayer(origin: "host")).bytes == Array("{}\n".utf8))
        let one = read(String(decoding: try #require(LintConfigurationWriter.write(small, extends: ["a"]).bytes), as: UTF8.self))
        #expect(one.extends == ["a"])
    }

    @Test func layersThatCannotBeWrittenFaithfullyReportIssues() {
        func codes(_ layer: LintConfigurationLayer, extends: [String] = []) -> [LintConfigurationIssueCode] {
            let result = LintConfigurationWriter.write(layer, extends: extends)
            #expect(result.bytes == nil)
            return result.issues.map(\.code)
        }
        #expect(codes(LintConfigurationLayer(origin: "h", profile: .markdownlint)) == [.unsupportedConstruct])
        let twice = LintRuleAssignment(selector: "whitespace", setting: LintRuleSetting(enabled: true))
        let duplicate = LintConfigurationWriter.write(LintConfigurationLayer(origin: "h", assignments: [twice, twice]))
        #expect(duplicate.bytes == nil && duplicate.issues.map(\.code) == [.duplicateKey])
        #expect(duplicate.issues.first?.selector == "whitespace")
        #expect(codes(LintConfigurationLayer(origin: "h", pathOverrides: [
            LintPathOverride(patterns: ["a"], assignments: [twice, twice])])) == [.duplicateKey])
        #expect(codes(LintConfigurationLayer(origin: "h", pathOverrides: [LintPathOverride(patterns: [], assignments: [])]))
            == [.invalidValue])
        #expect(codes(LintConfigurationLayer(origin: "h", assignments: [LintRuleAssignment(selector: "a",
            setting: LintRuleSetting(options: LintObject([("x", .array([.number(.infinity)]))])!))])) == [.invalidValue])
        #expect(codes(LintConfigurationLayer(origin: "h"), extends: [""]) == [.invalidValue])
    }

    @Test func resetsAreExactForEveryRuleGroupAndKey() throws {
        let catalog = LintRuleCatalog.builtIn
        let below = [
            LintConfigurationLayer(origin: "project", preset: .consistent, assignments: [
                LintRuleAssignment(selector: "whitespace", setting: LintRuleSetting(severity: .error)),
                LintRuleAssignment(selector: "gmsetzer.lint.heading-increment",
                                   setting: LintRuleSetting(enabled: true, severity: .information)),
            ], pathOverrides: [LintPathOverride(patterns: ["drafts/**"], assignments: [
                LintRuleAssignment(selector: "links", setting: LintRuleSetting(enabled: false)),
                LintRuleAssignment(selector: "gmsetzer.lint.hard-tabs",
                                   setting: LintRuleSetting(options: LintObject([("code_blocks", .boolean(false))])!))])]),
        ]
        let host = LintConfigurationLayer(origin: "host", assignments: [
            LintRuleAssignment(selector: "whitespace", setting: LintRuleSetting(enabled: true, severity: .warning)),
            LintRuleAssignment(selector: "gmsetzer.lint.hard-tabs",
                               setting: LintRuleSetting(enabled: false, options: LintObject([("spaces_per_tab", .integer(2))])!)),
            LintRuleAssignment(selector: "headings", setting: LintRuleSetting(severity: .error)),
            LintRuleAssignment(selector: "markdownlint/MD047", setting: LintRuleSetting(enabled: true)),
            LintRuleAssignment(selector: "typography", setting: LintRuleSetting(enabled: true)),
            LintRuleAssignment(selector: "unknown-selector", setting: LintRuleSetting(enabled: true)),
        ], pathOverrides: [LintPathOverride(patterns: ["docs/**", "drafts/**"], assignments: [
            LintRuleAssignment(selector: "links", setting: LintRuleSetting(enabled: true, severity: .error)),
            LintRuleAssignment(selector: "whitespace", setting: LintRuleSetting(enabled: false)),
            LintRuleAssignment(selector: "gmsetzer.lint.hard-tabs", setting: LintRuleSetting(enabled: true)),
        ])])
        let keys: [String?] = [nil, "readme.md", "docs/a.md", "drafts/b.md"]
        let all = Set(catalog.descriptors.map(\.id))
        let tags = Set(catalog.descriptors.flatMap(\.tags)).sorted()
        var groups: [Set<LintRuleID>] = catalog.descriptors.map { [$0.id] } + tags.map { Set(catalog.resolve($0).rules) }
        groups.append(all)
        // markdownlint's profile folds an enabling value as a full replacement.
        let variants = [host, LintConfigurationLayer(origin: "host", preset: .recommended, assignments: host.assignments,
                                                     pathOverrides: host.pathOverrides),
                        LintConfigurationLayer(origin: "host", profile: .markdownlint, assignments: host.assignments + [
                            LintRuleAssignment(selector: "md010", setting: LintRuleSetting(enabled: true,
                                options: LintObject([("spaces_per_tab", .integer(4))])!))],
                                               pathOverrides: host.pathOverrides)]
        for host in variants {
            let before = LintConfigurationCompiler.compile(below + [host]).configuration
            var presetOnly = host
            presetOnly.assignments = []
            presetOnly.pathOverrides = []
            let inherited = LintConfigurationCompiler.compile(below + [presetOnly]).configuration
            for group in groups {
                for target in [LintResetTarget.inherited, .ruleDefaults] {
                    let reset = host.resetting(group, to: target, catalog: catalog)
                    let result = LintConfigurationCompiler.compile(below + [reset])
                    #expect(result.issues.filter { $0.code != .unknownRule }.isEmpty)
                    if host.profile == .native {
                        #expect(LintConfigurationWriter.write(reset).bytes != nil, "\(group) \(target.rawValue)")
                    } else {
                        var seen = Set<String>()
                        #expect(reset.assignments.allSatisfy { seen.insert($0.selector).inserted })
                    }
                    #expect(reset.assignments.contains { $0.selector == "unknown-selector" })
                    for key in keys {
                        let documentKey = key.flatMap(LintDocumentKey.init(path:))
                        let after = Dictionary(uniqueKeysWithValues: result.configuration.effectiveRules(for: documentKey).map { ($0.id, $0) })
                        let old = Dictionary(uniqueKeysWithValues: before.effectiveRules(for: documentKey).map { ($0.id, $0) })
                        let base = Dictionary(uniqueKeysWithValues: inherited.effectiveRules(for: documentKey).map { ($0.id, $0) })
                        for id in all {
                            let label = "\(id.rawValue) in \(group.count) rules, \(target.rawValue), key \(key ?? "nil")"
                            let actual = after[id].map { [LintConfiguration.severityName($0.severity), LintValue.object($0.options).canonicalJSON] }
                            if !group.contains(id) {
                                #expect(actual == old[id].map { [LintConfiguration.severityName($0.severity), LintValue.object($0.options).canonicalJSON] }, "\(label)")
                            } else if target == .inherited {
                                #expect(actual == base[id].map { [LintConfiguration.severityName($0.severity), LintValue.object($0.options).canonicalJSON] }, "\(label)")
                            } else {
                                let descriptor = try #require(catalog.descriptor(for: id, profile: after[id]?.profile ?? .native))
                                let defaults = LintValue.object(LintObject(descriptor.options.map { (key: $0.name, value: $0.defaultValue) })!).canonicalJSON
                                #expect(actual == old[id].map { _ in [LintConfiguration.severityName(descriptor.defaultSeverity), defaults] }, "\(label)")
                            }
                        }
                    }
                }
            }
        }
        // Resetting every rule removes every assignment that selects a rule.
        let cleared = host.resetting(all)
        #expect(cleared.assignments.map(\.selector) == ["unknown-selector"])
        #expect(cleared.pathOverrides.map(\.assignments.isEmpty) == [true])
        // A rule the layer does not touch leaves it unchanged.
        #expect(host.resetting([id("table-column-count")]) == host)
    }

    @Test func differencesListExactlyTheChangedSettings() throws {
        let preset = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "preset", preset: .recommended)]).configuration
        let host = LintConfigurationLayer(origin: "host", preset: .recommended, assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.heading-increment", setting: LintRuleSetting(enabled: false)),
            LintRuleAssignment(selector: "gmsetzer.lint.hard-tabs", setting: LintRuleSetting(enabled: true)),
            LintRuleAssignment(selector: "gmsetzer.lint.trailing-spaces", setting: LintRuleSetting(severity: .error,
                options: LintObject([("br_spaces", .integer(3))])!)),
            LintRuleAssignment(selector: "gmsetzer.lint.empty-link", setting: LintRuleSetting(severity: .warning)),
        ], pathOverrides: [LintPathOverride(patterns: ["docs/**"], assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.empty-link", setting: LintRuleSetting(severity: .error))])])
        let configuration = LintConfigurationCompiler.compile([host]).configuration
        let differences = configuration.differences(from: preset, for: nil)
        #expect(differences.map(\.id) == [id("hard-tabs"), id("heading-increment"), id("trailing-spaces")])
        #expect(differences.map(\.enabledChanged) == [true, true, false])
        #expect(differences[0].baseline == nil && differences[0].current?.id == id("hard-tabs"))
        #expect(differences[1].current == nil && differences[1].changedOptions.isEmpty)
        #expect(differences[2].severityChanged && differences[2].changedOptions == ["br_spaces"])
        let docs = configuration.differences(from: preset, for: LintDocumentKey(path: "docs/a.md"))
        #expect(docs.map(\.id).contains(id("empty-link")))
        #expect(preset.differences(from: preset, for: nil).isEmpty)
        // After a reset nothing differs.
        let reset = host.resetting(Set(LintRuleCatalog.builtIn.descriptors.map(\.id)))
        #expect(LintConfigurationCompiler.compile([reset]).configuration.differences(from: preset, for: nil).isEmpty)
    }

    @Test func availabilityMatchesWhatTheAnalyzerSkips() throws {
        let catalog = LintRuleCatalog.builtIn
        var context = LintContext()
        let footnotes = id("footnote-undefined")
        let missing = catalog.availability(of: footnotes, in: context)
        #expect(!missing.isAvailable && missing.reason == .missingExtension && missing.detail == "footnotes")
        context.extensions = ["footnotes"]
        #expect(catalog.availability(of: footnotes, in: context).isAvailable)
        #expect(catalog.availability(of: id("not-a-rule"), in: context).reason == .unknownRule)
        // Prerequisite availability agrees with skips; suppression auditing
        // additionally depends on ordinary analysis completing at runtime.
        let configuration = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host",
            assignments: catalog.descriptors.map { LintRuleAssignment(selector: $0.id.rawValue, setting: LintRuleSetting(enabled: true)) })]).configuration
        let report = try LintAnalyzer.analyze(MarkdownParser().parse(""), configuration: configuration)
        let skipped = Dictionary(uniqueKeysWithValues: report.skippedRules.map { ($0.rule, $0) })
        for descriptor in catalog.descriptors {
            let availability = catalog.availability(of: descriptor.id, in: LintContext())
            if descriptor.id == .unusedSuppression {
                #expect(availability.isAvailable)
                #expect(report.completeness == .incompleteContext)
                #expect(skipped[descriptor.id]?.reason == .incompleteRun)
                #expect(skipped[descriptor.id]?.detail == report.completeness.rawValue)
                continue
            }
            #expect(availability.reason == skipped[descriptor.id]?.reason, "\(descriptor.id.rawValue)")
            #expect(availability.detail == (skipped[descriptor.id]?.detail ?? ""), "\(descriptor.id.rawValue)")
        }
    }

    @Test func invalidOptionInputNamesTheRuleAndOption() throws {
        let compiled = LintConfigurationCompiler.compile([LintConfigurationLayer(origin: "host", assignments: [
            LintRuleAssignment(selector: "gmsetzer.lint.hard-tabs", setting: LintRuleSetting(enabled: true,
                options: LintObject([("spaces_per_tab", .string("two")), ("colour", .boolean(true))])!)),
            LintRuleAssignment(selector: "nothing", setting: LintRuleSetting(enabled: true)),
        ])])
        let issues = compiled.issues
        #expect(issues.map(\.code) == [.invalidValue, .unknownOption, .unknownRule])
        #expect(issues.map(\.rule) == [id("hard-tabs"), id("hard-tabs"), nil])
        #expect(issues.map(\.option) == ["spaces_per_tab", "colour", nil])
        #expect(issues.map(\.selector) == ["gmsetzer.lint.hard-tabs", "gmsetzer.lint.hard-tabs", "nothing"])
        // A tag names each member rule; a file keeps the assignment's range.
        let text = #"{"rules": {"whitespace": {"options": {"spaces_per_tab": -1}}}}"#
        let layer = try #require(read(text).layer)
        let tagged = LintConfigurationCompiler.compile([layer]).issues
        #expect(tagged.contains { $0.code == .invalidValue && $0.rule == id("hard-tabs") && $0.option == "spaces_per_tab"
            && $0.selector == "whitespace" && $0.range != nil })
        #expect(tagged.filter { $0.code == .invalidValue }.count == 1)
        #expect(tagged.allSatisfy { $0.option == "spaces_per_tab" })
        #expect(LintMessages.text(for: issues[0].message, languageTag: "de").contains("spaces_per_tab"))
    }
}
