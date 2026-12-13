import GMSetzer
import Synchronization
import Testing
@testable import SetzerAnalysis

struct BoundedHeadingTextTests {
    private func project(_ document: Document, at root: Int, remainingBytes: inout Int,
                         isCancelled: @Sendable () -> Bool) throws -> String {
        try BoundedHeadingText.project(document, at: root, remainingBytes: &remainingBytes,
            isCancelled: isCancelled, limitExceeded: .init(.schemaValidationStopped,
                arguments: ["status": .string(LintDataIssueCode.limitExceeded.rawValue)]))
    }

    @Test(arguments: ["\n", "\r\n", "\r"])
    func parsedTitlesRetainTheirDecodedText(eol: String) throws {
        let inputs = [
            "# *one* **two** [link](url) ![alt](img) `a  b` &amp; \\* <b>raw</b> $x$\n\n# sibling\n",
            "first  \nsecond\nthird\n===\n\n# other\n",
            "# 👩🏽‍💻 e\u{301} &NotEqualTilde; [ref][id] [^n]\n\n[id]: /target\n\n[^n]: note\n",
        ]
        for input in inputs {
            let document = lintParser(["math", "footnotes"]).parse("\u{FEFF}" + input.split(separator: "\n", omittingEmptySubsequences: false).joined(separator: eol))
            for index in document.nodes.indices where document.nodes[index].kind == .heading {
                let expected = document.plainText(of: index)
                var bytes = expected.utf8.count
                let actual = try project(document, at: index, remainingBytes: &bytes, isCancelled: { false })
                #expect(actual.utf8.elementsEqual(expected.utf8))
                #expect(bytes == 0)
                if !expected.isEmpty {
                    var short = expected.utf8.count - 1
                    #expect(throws: LintUnsupportedSyntax.self) {
                        try project(document, at: index, remainingBytes: &short, isCancelled: { false })
                    }
                }
            }
        }
    }

    @Test func nestedSiblingTraversalStaysWithinItsHeadingAndSkipsOpaqueChildren() throws {
        let range = SourceRange(0, 0)
        var builder = DocumentBuilder(source: [])
        let heading = try builder.append(.heading(level: 1), range: range)
        try builder.append(.text("A"), range: range, to: heading)
        let emphasis = try builder.append(.emphasis, range: range, to: heading)
        try builder.append(.text("B"), range: range, to: emphasis)
        let strong = try builder.append(.strong, range: range, to: emphasis)
        try builder.append(.text("C"), range: range, to: strong)
        try builder.append(.text("D"), range: range, to: heading)
        let custom = try builder.append(.custom(kind: NodeKind("host.inline"), role: .inline, attributes: [:]), range: range, to: heading)
        try builder.append(.text(String(repeating: "hidden", count: 20_000)), range: range, to: custom)
        try builder.append(.softBreak, range: range, to: heading)
        try builder.append(.hardBreak, range: range, to: heading)
        try builder.append(.htmlInline("<ignored>"), range: range, to: heading)
        try builder.append(.code("e"), range: range, to: heading)
        let next = try builder.append(.heading(level: 1), range: range)
        try builder.append(.text("outside"), range: range, to: next)
        let document = try builder.build()
        var bytes = 7
        #expect(try project(document, at: heading, remainingBytes: &bytes, isCancelled: { false }) == "ABCD  e")
        #expect(bytes == 0)
    }

    @Test func oversizedFragmentStopsBeforeTheRemainingWideSubtree() throws {
        let range = SourceRange(0, 0)
        var builder = DocumentBuilder(source: [])
        let heading = try builder.append(.heading(level: 1), range: range)
        try builder.append(.text(String(repeating: "é", count: 100_000)), range: range, to: heading)
        for _ in 0..<10_000 { try builder.append(.text("tail"), range: range, to: heading) }
        let document = try builder.build(), visits = Mutex(0)
        var bytes = 65_519
        #expect(throws: LintUnsupportedSyntax.self) {
            try project(document, at: heading, remainingBytes: &bytes, isCancelled: {
                visits.withLock { $0 += 1 }; return false
            })
        }
        #expect(bytes == 65_519)
        #expect(visits.withLock { $0 } < 10)
    }

    @Test func cancellationInterruptsProjectionWithinAHeading() throws {
        let document = lintParser().parse("# a *b* c **d** e\n")
        let heading = try #require(document.nodes.firstIndex { $0.kind == .heading })
        var bytes = 100
        let visits = Mutex(0)
        #expect(throws: LintStop.self) {
            try project(document, at: heading, remainingBytes: &bytes, isCancelled: {
                visits.withLock { $0 += 1; return $0 > 3 }
            })
        }
    }
}
