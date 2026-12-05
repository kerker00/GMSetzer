import Testing
@testable import SetzerToolsCore

struct SHA256Tests {
    @Test func publishedVectorsMatch() {
        #expect(SHA256.hex([UInt8]()) == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        #expect(SHA256.hex(Array("abc".utf8)) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(SHA256.hex(Array("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq".utf8))
                == "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1")
        #expect(SHA256.hex([UInt8](repeating: UInt8(ascii: "a"), count: 1_000_000))
                == "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0")
    }

    @Test func blockBoundariesAndIncrementalUpdatesAgree() {
        for length in [55, 56, 63, 64, 65, 119, 120, 128] {
            let bytes = (0..<length).map { UInt8(truncatingIfNeeded: $0 &* 31) }
            var split = SHA256()
            split.update(bytes.prefix(length / 3))
            split.update(bytes.dropFirst(length / 3))
            #expect(split.hexDigest() == SHA256.hex(bytes), "\(length)")
        }
    }

    @Test func retainedEvidenceDigestsVerify() throws {
        // Directory manifests under Docs/BenchmarkData were written by other tools.
        let directory = Paths.join(repositoryRoot, "Docs/BenchmarkData/m7-utf8-2026-11-22")
        let manifest = try Files.json(Paths.join(directory, "sha256.json"))
        let members = try #require(manifest.object?.members)
        #expect(!members.isEmpty)
        for (name, digest) in members {
            #expect(SHA256.hex(try Files.bytes(Paths.join(directory, name))) == digest.string, "\(name)")
        }
    }
}

struct JSONTests {
    @Test func keyOrderNumbersAndEscapesSurviveARoundTrip() throws {
        let text = #"{"b": 1.50, "a": [true, null, -0, 2e+3], "s": "caf\u00e9 \ud83d\ude00 \"q\" \/ \t"}"#
        let value = try JSON.parse(text)
        #expect(value.object?.keys == ["b", "a", "s"])
        #expect(value["s"]?.string == "café 😀 \"q\" / \t")
        #expect(value.compact() == #"{"b": 1.50, "a": [true, null, -0, 2e+3], "s": "caf\u00e9 \ud83d\ude00 \"q\" / \t"}"#)
        #expect(value.compact(sortedKeys: true).hasPrefix(#"{"a": "#))
        #expect(JSON.array([]).formatted() == "[]\n" && JSON.object(JSONObject()).formatted() == "{}\n")
    }

    @Test func repeatedKeysKeepFirstPositionAndLastValue() throws {
        let value = try JSON.parse(#"{"a": 1, "b": 2, "a": 3}"#)
        #expect(value.object?.keys == ["a", "b"] && value["a"]?.int == 3)
    }

    @Test func invalidDocumentsAreRejected() {
        for text in ["", "{", "[1,]", "{\"a\" 1}", "01", "1.", "\"\u{1}\"", "nul", "[1] 2", "\"\\x\""] {
            #expect(throws: JSONSyntaxError.self, "\(text)") { try JSON.parse(text) }
        }
    }

    @Test func repositoryEvidenceIsReproducedByteForByte() throws {
        // The API baseline is written with sorted keys; receipts keep their order.
        for (path, sorted) in [("Docs/API/1.0.0.json", true), ("Docs/Validation/L11/reference-catalogues.json", false),
                               ("Docs/Validation/L11/reference-ledger.json", false)] {
            let text = try Files.text(Paths.join(repositoryRoot, path))
            #expect(try JSON.parse(text).formatted(sortedKeys: sorted) == text, "\(path)")
        }
    }
}

struct TextTests {
    @Test func linesSplitAtEveryUnicodeBoundary() {
        #expect(Text.lines("a\r\nb\rc\n\nd\u{2028}e\u{0C}") == ["a", "b", "c", "", "d", "e"])
        #expect(Text.lines("") == [] && Text.lines("x") == ["x"])
    }

    @Test func messagesQuoteLikeTheEarlierTools() {
        #expect(Text.quoted("MD001") == "'MD001'" && Text.quoted("it's") == "\"it's\"" && Text.quoted(nil as String?) == "None")
        #expect(Text.list(["a", "b"]) == "['a', 'b']" && Text.list([]) == "[]")
    }

    @Test func pathsCompareByComponents() {
        #expect(Paths.isWithin("/r/Sources/GMSetzer/A.swift", "/r/Sources/GMSetzer"))
        #expect(!Paths.isWithin("/r/Sources/GMSetzerX/A.swift", "/r/Sources/GMSetzer"))
        #expect(Paths.fromFileURI("file:///r/My%20Dir/A.swift") == "/r/My Dir/A.swift" && Paths.fromFileURI("") == "")
    }
}
