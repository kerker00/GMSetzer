import GMSetzer
import Testing
@testable import SetzerAnalysis

struct ASCIISpacingTests {
    @Test func asciiGapsMatchTheUnicodePathIncludingMessagePriority() throws {
        let prefix = Array("é ".utf8)
        for body in ["left (  , right", "left , \t) right", "left \t; right", "left  ;  : right", "( left )"] {
            let source = "word " + body + " tail"
            let fast = try lintRecommended(source, rule: .characterSpacing)
            let reference = try lintRecommended("é " + source, rule: .characterSpacing)
            #expect(fast.completeness == .complete && reference.completeness == .complete)
            #expect(!fast.findings.isEmpty)
            #expect(fast.findings.count == reference.findings.count)
            for (a, b) in zip(fast.findings, reference.findings) {
                #expect(a.diagnostic.message == b.diagnostic.message)
                guard case .source(let ar) = a.diagnostic.location,
                      case .source(let br) = b.diagnostic.location else { Issue.record("source range missing"); continue }
                #expect(br.lowerBound == ar.lowerBound + prefix.count)
                #expect(br.upperBound == ar.upperBound + prefix.count)
                let af = try #require(a.fixes.first), bf = try #require(b.fixes.first)
                #expect(af.safety == bf.safety && af.consent == bf.consent)
                #expect(try bf.fix.applying(to: reference.source) == prefix + af.fix.applying(to: fast.source))
            }
        }
    }

    @Test func builtinConfusablesCannotMatchCanonicalASCII() {
        let ascii = String(decoding: (0..<128).map(UInt8.init), as: UTF8.self)
        for pattern in RecommendedRule.linkConfusableCharacters {
            #expect(!pattern.isEmpty && !ascii.contains(pattern), "\(pattern)")
        }
    }

    @Test func confusableOptimizationRetainsCustomCanonicalMatches() throws {
        let plain = try lintRecommended("[label](https://example.com/K)", rule: .linkConfusables)
        #expect(plain.findings.isEmpty)
        let nonASCII = try lintRecommended("[label](https://example.com/a%EF%BC%8Eb)", rule: .linkConfusables)
        #expect(nonASCII.findings.count == 1)
        // Kelvin sign is canonically equivalent to ASCII K; custom options
        // must keep this behavior even though the built-in set is ASCII-free.
        let options = LintObject([("characters", .array([.string("\u{212A}")]))])!
        let custom = try lintRecommended("[label](https://example.com/K)", rule: .linkConfusables, options: options)
        #expect(custom.findings.count == 1)
    }

    @Test func configuredWhitespaceRetainsScalarSubrunBehavior() throws {
        let options = LintObject([("no_space_before", .string(" ")), ("no_space_after", .string(""))])!
        let report = try lintRecommended("a   b", rule: .characterSpacing, options: options)
        #expect(report.findings.count == 1)
        #expect(report.findings.first?.diagnostic.location == .source(SourceRange(1, 2)))
        let fix = try #require(report.findings.first?.fixes.first)
        #expect(try fix.fix.applying(to: report.source) == Array("a  b".utf8))
    }
}
