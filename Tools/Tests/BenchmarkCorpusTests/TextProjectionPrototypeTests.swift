#if GMSETZER_TEXT_PROJECTION_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import BenchmarkCorpus
import Foundation
import GMSetzer
import Synchronization
import Testing
@testable import SetzerAnalysis

struct TextProjectionPrototypeTests {
    private enum Outcome: Equatable {
        case bytes([UInt8])
        case cancelled
        case unsupported(String)
        case unexpected(String)
    }
    private func outcome(_ operation: () throws -> String) -> Outcome {
        do { return .bytes(Array(try operation().utf8)) }
        catch LintStop.cancelled { return .cancelled }
        catch let problem as LintUnsupportedSyntax { return .unsupported(problem.message.key) }
        catch { return .unexpected(String(describing: error)) }
    }
    private func compare(_ document: Document, node: Int = 0, raw: Bool = false, stop: Int? = nil) {
        let facts = RecommendedFacts(document: document, context: .init())
        let oldPolls = Mutex(0), newPolls = Mutex(0)
        let a = outcome { try MetricText.project(facts, node: node, raw: raw,
            isCancelled: { oldPolls.withLock { count in count += 1; return stop.map { count >= $0 } ?? false } }).text }
        let b = outcome { try MetricText.projectDuplicateText(facts, node: node, raw: raw,
            isCancelled: { newPolls.withLock { count in count += 1; return stop.map { count >= $0 } ?? false } }) }
        #expect(a == b)
        #expect(oldPolls.withLock { $0 } == newPolls.withLock { $0 })
    }
    @Test func specificationRootsAndParagraphsMatchTheFullUnitOracle() throws {
        struct Example: Decodable { let markdown: String }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for (name, profile) in [("commonmark-0.31.2.json", Profile.commonMark), ("gfm-0.29.json", Profile.gfm)] {
            let examples = try JSONDecoder().decode([Example].self, from: Data(contentsOf: root.appendingPathComponent("Tests/SetzerSpecTests/Resources/" + name)))
            let parser = MarkdownParser(profile: profile, collectSyntaxDetails: true)
            for example in examples {
                let doc = parser.parse(example.markdown)
                compare(doc)
                let facts = RecommendedFacts(document: doc, context: .init())
                for node in facts.nodes(.paragraph) { compare(doc, node: node) }
            }
        }
    }
    @Test func spellingBarriersDiscontiguousSegmentsAndCancellationStayExact() throws {
        let sources = ["", "é e\u{301} 🙂\r\n&amp; &#x1F642; \\*x\\*  \r\nnext\n",
            "[x](https://example.com) <https://example.com> ![alt](x) `code` <b>HTML</b>\n",
            "> line\r\n> next\n\n- first\n  continued\n", "A note[^n].\n\n[^n]: footnote\n", "$x$ and\n\n$$\nx\n$$\n"]
        for parser in [MarkdownParser(), MarkdownParser(profile: .gfm), try NativeLintWorkload.parser()] {
            for source in sources {
                let doc = parser.parse(source)
                compare(doc); compare(doc, raw: true)
                for stop in 1...8 { compare(doc, stop: stop) }
            }
            compare(parser.parse(bytes: [0xff, 97, 0xc3, 0x28, 13, 10, 98]))
        }
        let doc = try Document(source: Array("ab_éz".utf8), nodes: [
            Node(data: .document, range: SourceRange(0,6), firstChild: 1),
            Node(data: .paragraph, range: SourceRange(0,6), firstChild: 2),
            Node(data: .text("abéz"), range: SourceRange(0,6), sourceSegments: [SourceRange(0,2),SourceRange(3,6)])])
        compare(doc); compare(doc, node: 2, raw: true)
    }
    @Test func provenanceRejectionIsDeferredBehindCancellationAndAppendLimits() throws {
        func malformed(_ tail: String) throws -> Document {
            try Document(source: Array("abéz!".utf8), nodes: [
                Node(data: .document, range: SourceRange(0,6), firstChild: 1),
                Node(data: .paragraph, range: SourceRange(0,6), firstChild: 2),
                Node(data: .text("abéz"), range: SourceRange(0,5), sourceSegments: [SourceRange(0,3),SourceRange(3,5)], nextSibling: 3),
                Node(data: .text(tail), range: SourceRange(5,6))])
        }
        let doc = try malformed("!")
        let facts = RecommendedFacts(document: doc, context: .init())
        #expect(outcome { try MetricText.project(facts, node: 0, isCancelled: { false }).text }
            == .unsupported(LintUnsupportedSyntax(.missingMetricProvenance).message.key))
        for stop in 1...6 { compare(doc, stop: stop) }
        compare(doc)
        let huge = String(repeating: "x", count: 1_000_001)
        compare(try malformed(huge))
        let range = SourceRange(0, huge.utf8.count)
        let rawDoc = try Document(source: Array(huge.utf8), nodes: [Node(data: .document, range: range)])
        compare(rawDoc, raw: true)
    }
    @Test func cacheWarmingAndClosedCacheMissesKeepTheirOriginalPolls() throws {
        let doc = MarkdownParser().parse(String(repeating: "plain\n\n", count: 4100) + "é &amp; *last*\n")
        let a = RecommendedFacts(document: doc, context: .init()), b = RecommendedFacts(document: doc, context: .init())
        for node in a.nodes(.paragraph) {
            let x = Mutex(0), y = Mutex(0)
            let old = try a.metricProjection(node, isCancelled: { x.withLock { $0 += 1 }; return false }).text
            let new = try b.metricDuplicateText(node, isCancelled: { y.withLock { $0 += 1 }; return false })
            #expect(old.utf8.elementsEqual(new.utf8))
            #expect(x.withLock { $0 } == y.withLock { $0 })
        }
        for node in [a.nodes(.paragraph).first!, a.nodes(.paragraph).last!] {
            let x = Mutex(0), y = Mutex(0)
            let old = try a.metricProjection(node, isCancelled: { x.withLock { $0 += 1 }; return false }).text
            let new = try b.metricDuplicateText(node, isCancelled: { y.withLock { $0 += 1 }; return false })
            #expect(old.utf8.elementsEqual(new.utf8))
            #expect(x.withLock { $0 } == y.withLock { $0 })
        }
    }
    @Test func completeNativeReportsAcrossTheCacheBoundaryStayIdentical() async throws {
        let doc = try NativeLintWorkload.parser().parse(NativeLintWorkload.document(minimumBytes: 1_000_000))
        let input = NativeLintWorkload.snapshot(doc), config = NativeLintWorkload.configuration().configuration
        let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(input, configuration: config))
        for workers in [1,4] {
            for enabled in [false,true] {
                let actual = try await LintWorkspaceAnalyzer.prototype(input, configuration: config,
                    options: .init(workers: workers, textProjection: enabled))
                #expect(expected.firstDifference(from: .init(actual)) == nil)
            }
        }
    }

    @Test func duplicatePeersAndFindingLimitsStayExactAfterCacheClosure() async throws {
        let paragraph = String(repeating: "stable words ", count: 12) + "."
        let parser = MarkdownParser()
        let input = LintWorkspaceSnapshot(documents: [
            .init(key: LintDocumentKey(path: "a.md")!, document: parser.parse(String(repeating: paragraph + "\n\n", count: 4100))),
            .init(key: LintDocumentKey(path: "b.md")!, document: parser.parse(paragraph))], isComplete: true)
        let config = NativeLintWorkload.configuration(rules: [.crossFileDuplicateContent]).configuration
        for limit in [7,10_000] {
            var control = LintRunControl(); control.maximumFindings = limit
            let oracle = try LintWorkspaceAnalyzer.analyze(input, configuration: config, control: control)
            #expect(!oracle.crossDocumentFindings.isEmpty)
            let actual = try await LintWorkspaceAnalyzer.prototype(input, configuration: config,
                options: .init(workers: 4, maximumFindings: limit, textProjection: true))
            #expect(LintReportSnapshot(oracle).firstDifference(from: .init(actual)) == nil)
        }
    }
}
#endif
