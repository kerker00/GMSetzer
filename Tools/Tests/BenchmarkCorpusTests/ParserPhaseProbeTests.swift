#if GMSETZER_PARSER_PROBE
import GMSetzer
import BenchmarkCorpus
import Testing
import Foundation
import Synchronization
@testable import SetzerParser

struct ParserPhaseProbeTests {
    @Test func instrumentedParserMatchesAllDocumentFieldsAcrossGrammars() throws {
        let sources = ["", "plain text\n", "# H\n\n**bold** and [ref].\n\n[ref]: /a 'T'\n",
            "- a\n  - b\n\n> x\n> y\n\n```swift\nx\n```\n", "| a | b |\n| - | - |\n| ~~x~~ | www.example.com |\n",
            "A note[^n].\n\n[^n]: first\n\n    second\n", "---\ntitle: T\n---\n\n$x$\n\n$$\nx\n$$\n",
            "> [!NOTE]\n> text\n\n::: warning\nbody\n:::\n", "\u{feff}é e\u{301} 😀\r\n&amp; *x*  \r\nnext\r\n"]
        for parser in [MarkdownParser(), MarkdownParser(profile: .gfm, collectSyntaxDetails: true), try NativeLintWorkload.parser()] {
            for source in sources {
                let expected = ParserDocumentSnapshot(parser.parse(source)), actual = parser.probeParse(source)
                #expect(expected.firstDifference(from: .init(actual.document)) == nil)
                #expect(actual.phases["parse-total-inclusive"] != nil)
                #expect(actual.counts["nodes"] == actual.document.nodes.count)
            }
        }
    }
    @Test func oracleDistinguishesUTF8PayloadAndOptionalTokenTable() throws {
        func document(_ literal: String, tokens: [SyntaxToken]?) throws -> Document {
            let range = SourceRange(0, 3)
            return try Document(source: Array("abc".utf8), nodes: [
                Node(data: .document, range: range, firstChild: 1), Node(data: .paragraph, range: range, firstChild: 2),
                Node(data: .text(literal), range: range)], tokens: tokens)
        }
        let a = try ParserDocumentSnapshot(document("é", tokens: nil))
        let b = try ParserDocumentSnapshot(document("e\u{301}", tokens: nil))
        #expect(a.firstDifference(from: b) == "nodes[2].data.literal")
        #expect(try a.firstDifference(from: .init(document("é", tokens: []))) == "tokens.present")
    }
    @Test func allSpecificationInputsKeepTheirCompleteSnapshots() throws {
        struct Example: Decodable { let markdown: String }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for (name, profile) in [("commonmark-0.31.2.json", Profile.commonMark), ("gfm-0.29.json", Profile.gfm)] {
            let url = root.appendingPathComponent("Tests/SetzerSpecTests/Resources/" + name)
            let examples = try JSONDecoder().decode([Example].self, from: Data(contentsOf: url))
            let parser = MarkdownParser(profile: profile, collectSyntaxDetails: true)
            for example in examples {
                let a = ParserDocumentSnapshot(parser.parse(example.markdown))
                let b = ParserDocumentSnapshot(parser.probeParse(example.markdown).document)
                #expect(a.firstDifference(from: b) == nil)
            }
        }
    }
    @Test func callbackPreparationAndMatchOrderStaySerial() throws {
        let calls = Mutex<[String]>([])
        let extensionValue = MarkdownExtension("probe", nodeKinds: [], transforms: [BlockTransform("before") { document in
                calls.withLock { $0.append("before") }; return document
            }], inlineRules: [
            InlineRule("at", trigger: 64, prepare: { _ in
                calls.withLock { $0.append("prepare") }
                return { context in calls.withLock { $0.append("match:\(context.offset)") }; return nil }
            })], postInlineTransforms: [BlockTransform("after") { document in
                calls.withLock { $0.append("after") }; return document
            }])
        let parser = try MarkdownParser(profile: Profile(name: "probe", extensions: [.init("probe")]),
                                       extensions: [extensionValue], collectSyntaxDetails: true).validated()
        let source = "a @ b\n\nc @ d\n"
        let oracle = ParserDocumentSnapshot(parser.parse(source))
        let expected = calls.withLock { value in let copy = value; value = []; return copy }
        let actual = parser.probeParse(source)
        #expect(calls.withLock { $0 } == expected)
        #expect(oracle.firstDifference(from: .init(actual.document)) == nil)
    }

#if GMSETZER_SNAPSHOT_PROTOTYPE
    @Test func unchangedBundledTransformsPreserveSnapshotsAndChangedMathIsChecked() throws {
        let parser = try NativeLintWorkload.parser()
        let unchanged = parser.probeParse(NativeLintWorkload.document(minimumBytes: 1024))
        #expect(unchanged.counts["transform-unchanged"] == 4)
        #expect(unchanged.counts["transform-checked"] == 0)
        let changed = parser.probeParse("```math\nx + y\n```\n")
        #expect(changed.counts["transform-checked"] == 1)
        #expect(changed.counts["transform-unchanged"] == 3)
        #expect(changed.document.nodes.contains { $0.kind == NodeKind("math.block") })
        #expect(ParserDocumentSnapshot(parser.parse("```math\nx + y\n```\n")).firstDifference(from: .init(changed.document)) == nil)
    }
#endif

}
#endif
