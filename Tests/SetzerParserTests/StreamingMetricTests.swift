import GMSetzer
import Testing
@testable import SetzerAnalysis

struct StreamingMetricTests {
    private func text(_ source: String) -> MetricText {
        var offset = 0
        return MetricText(source.unicodeScalars.map { scalar in
            let start = offset
            offset += scalar.utf8.count
            return .init(scalar: scalar, range: SourceRange(start, offset), exact: true)
        })
    }

    @Test func directStringStoragePreservesUTF8AndWordSpellings() {
        let boundaries: [UInt32] = [0, 9, 10, 13, 127, 128, 255, 0x7FF, 0x800, 0xD7FF, 0xE000, 0xFFFF, 0x10000, 0x10FFFF]
        let unicode = String(String.UnicodeScalarView(boundaries.compactMap(Unicode.Scalar.init)))
        for source in ["", unicode, "Cafe\u{301} K İ a’b 👨‍👩‍👧‍👦"]
            + [1, 14, 15, 16, 2048].map({ String(repeating: "x", count: $0) + " café😀\0\r\n" }) {
            let value = text(source)
            #expect(value.text.utf8.elementsEqual(source.utf8))
            #expect(value.characters == source.count)
        }
        #expect(text("Cafe\u{301} K İ a’b 👨‍👩‍👧‍👦").words.map { Array($0.text.utf8) }
            == ["Cafe\u{301}", "K", "İ", "a’b"].map { Array($0.utf8) })
    }

    @Test func syllableHeuristicKeepsLowercasingAndSilentERules() {
        for (source, expected) in [("", 0), ("hello", 2), ("cake", 1), ("apple", 2), ("MAKE", 1),
                                   ("rhythm", 1), ("a2e", 1), ("a_e", 1), ("a'e", 1), ("a’e", 1),
                                   ("123", 1), ("_", 1), ("K", 1), ("hello cake apple", 5)] {
            #expect(text(source).englishSyllables == expected, "\(source)")
        }
        for source in ["café", "Cafe\u{301}", "İ", "ΟΣ"] {
            #expect(text(source).englishSyllables == nil, "\(source)")
        }
    }

    @Test func emphasisCountsScalarsWithASCIIAndUnicodeWhitespace() throws {
        let options = LintObject([("minimum_characters", .integer(1)), ("maximum_percentage", .integer(50))])!
        let report = try lintRecommended("**a\t\u{B}\u{C}\u{7F}\u{85}\u{A0}\u{2003}\u{202F}\u{301}b**\n",
                                         rule: .excessiveEmphasis, options: options)
        let finding = try #require(report.findings.first)
        #expect(report.completeness == .complete && report.findings.count == 1)
        #expect(finding.diagnostic.message.arguments["total"] == .integer(4))
        #expect(finding.diagnostic.message.arguments["emphasized"] == .integer(4))
    }
}
