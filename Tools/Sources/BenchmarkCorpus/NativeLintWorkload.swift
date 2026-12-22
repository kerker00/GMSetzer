import GMSetzer

/// Explicit default-option native profile; one supplied document is not a
/// large-workspace workload, and absent generated regions declare no work.
public enum NativeLintWorkload {
    public static let name = "native-all-ascii-v1"
    public static let key = LintDocumentKey(path: "lint-qualification.md")!
    public static let title = "Lint Qualification"
    public static let timestamp = "2026-12-11T00:00:00Z"
    public static let destination = "https://example.com/manual"
    public static var ruleIDs: [LintRuleID] {
        LintRuleCatalog.builtIn.descriptors.filter { !$0.id.isLegacy }.map(\.id)
    }
    public static func configuration(rules: [LintRuleID]? = nil) -> LintConfigurationResult {
        LintConfigurationCompiler.compile([.init(origin: name, assignments: (rules ?? ruleIDs).map {
            .init(selector: $0.rawValue, setting: .init(enabled: true))
        })])
    }
    public static func parser(collectSyntaxDetails: Bool = true) throws -> MarkdownParser {
        let implementations = [FrontMatter.implementation, Footnotes.implementation,
                               Math.implementation, Alert.implementation, Callout.implementation]
        let profile = Profile(name: name, extensions: Profile.gfm.extensions
            + implementations.map { ExtensionConfiguration($0.identifier) })
        return try MarkdownParser(profile: profile, extensions: implementations,
                                  collectSyntaxDetails: collectSyntaxDetails).validated()
    }
    public static func context(for document: Document) -> LintContext {
        var context = LintContext()
        context.key = key
        context.dialect = .gfm
        context.extensions = Set(Profile.gfm.extensions.map(\.identifier)
            + [FrontMatter.implementation, Footnotes.implementation, Math.implementation,
               Alert.implementation, Callout.implementation].map(\.identifier))
        context.expectedTitle = title
        context.expectedTimestamp = timestamp
        context.tokenizer = LintTokenizer(name: "benchmark-utf8-div4-v1") { ($0.count + 3) / 4 }
        context.pasteFragment = SourceRange(0, document.source.count)
        context.schema = LintSchema.read(.object(LintObject([("type", .string("object"))])!)).schema!
        context.generatedRegions = []
        return context
    }
    public static func snapshot(_ document: Document) -> LintWorkspaceSnapshot {
        .init(documents: [.init(key: key, document: document, context: context(for: document))],
              linkReceipts: [.init(destination: destination, outcome: .reachable, statusCode: 200)],
              isComplete: true, navigation: [])
    }
    /// Retained historical footnote input; its bytes stay fixed as support improves.
    /// This small correctness control is not a scaled timing case.
    public static func footnoteControl() -> String {
        document(minimumBytes: 1024) + "\nA note[^note].\n\n[^note]: A short endnote.\n"
    }
    public static func document(minimumBytes: Int) -> String {
        precondition((0...5_000_000).contains(minimumBytes))
        var text = "---\ntitle: \"\(title)\"\nupdated: \"\(timestamp)\"\nid: native-profile\n---\n\n# \(title)\n\nAn inline math expression $x$.\n\n"
        let footer = ""
        text.reserveCapacity(minimumBytes + 1024)
        var size = text.utf8.count + footer.utf8.count
        var number = 1
        while size < minimumBytes {
            let block = """
            ## Record \(number)

            A field record contains *emphasis*, **strong prose**, and `inline code`.
            Read the [source manual](https://example.com/manual "Manual") for context.
            This sentence describes stable numbered data \(number).

            - first item
            - second item
              - nested item

            > A quoted observation
            > continues on another line.

            ```swift
            let record = \(number)
            print(record)
            ```

            | Field | Value |
            | ----- | ----: |
            | entry | \(number) |


            """
            text += block
            size += block.utf8.count
            number += 1
        }
        return text + footer
    }
}
