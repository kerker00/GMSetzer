import GMSetzer
import Testing
@testable import SetzerAnalysis

struct LintPerformanceSemanticsTests {
    @Test func reusedWordFoldsPreserveScalarPolicyAndCapacityFallback() {
        var cache = MetricWordFoldCache()
        let cases = [("é", "é"), ("e\u{301}", "e\u{301}"), ("İ", "i\u{307}"),
                     ("Σ", "σ"), ("ς", "ς"), ("SS", "ss"), ("ß", "ß"), ("K", "k"), ("K", "k")]
        for _ in 0..<2 {
            for (input, expected) in cases {
                #expect(cache.folded(input) == expected.unicodeScalars.map(\.value))
            }
        }
        for index in 0..<300 {
            #expect(cache.folded("ENTRY\(index)") == "entry\(index)".unicodeScalars.map(\.value))
        }
        let large = String(repeating: "A", count: 16_385)
        #expect(cache.folded(large) == Array(repeating: UInt32(97), count: 16_385))
        for (input, expected) in cases {
            #expect(cache.folded(input) == expected.unicodeScalars.map(\.value))
        }
    }

    @Test func foldingRetainsASCIIAndUnicodeExpansion() {
        let text = "ABC xyz 019 _ İßΣé"
        #expect(MetricMatcher.scalars(text, sensitive: false) == Array("abc xyz 019 _ i\u{307}ßσé".unicodeScalars.map(\.value)))
        #expect(MetricMatcher.scalars(text, sensitive: true) == Array(text.unicodeScalars.map(\.value)))
        for value in UInt32(0)..<128 {
            let scalar = Unicode.Scalar(value)!
            let expected = scalar.properties.isAlphabetic || scalar.properties.generalCategory == .decimalNumber || value == 95
            #expect(MetricText.word(scalar) == expected)
        }
        #expect(MetricText.word("漢".unicodeScalars.first!))
        #expect(MetricText.word("\u{301}".unicodeScalars.first!))
        #expect(!MetricText.word("😀".unicodeScalars.first!))
    }

    @Test func literalLinkPrefiltersRetainCandidatesAndProtection() throws {
        for source in ["prefix WWW.example.com suffix", "mail user@example.com suffix", "HTTP://example.com suffix"] {
            let report = try lintRecommended(source, rule: .bareURL)
            #expect(report.completeness == .complete)
            #expect(report.findings.count == 1, "\(source)")
            for finding in report.findings { try finding.diagnostic.validate(in: report.source) }
        }
        let plain = try lintRecommended("Ordinary words without URL markers.", rule: .bareURL)
        #expect(plain.findings.isEmpty)
        let reversed = try lintRecommended("text (label)[/target] suffix", rule: .reversedLink)
        #expect(reversed.findings.count == 1)
        let protected = try lintRecommended("`user@example.com` [label](https://example.com)", rule: .bareURL)
        #expect(protected.findings.isEmpty)
    }
}
