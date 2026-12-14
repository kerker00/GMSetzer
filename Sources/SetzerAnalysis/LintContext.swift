public import SetzerSyntax

/// Host-supplied logical document key: a normalised relative path using `/`.
///
/// It identifies a document inside one analysis or workspace snapshot. It is
/// not a persistent file identity; the library never opens the path.
/// Equality, hashing and ordering use exact UTF-8 bytes, including case and
/// Unicode spelling; path-override literals use the same identity. Hosts must
/// align keys, resource facts and decoded link paths. Normalising keys alone
/// does not normalise destinations in source. If a volume accepts another
/// spelling that the host cannot align, supply an unknown resource fact for
/// that exact target or a partial workspace inventory instead of treating its
/// absence as proof that the file is missing.
public struct LintDocumentKey: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let rawValue: String

    /// Normalises `.` and empty segments away. Returns `nil` for empty or
    /// absolute paths, `..` segments, backslashes and NUL bytes.
    public init?(path: String) {
        let bytes = Array(path.utf8)
        guard bytes.first != 47, !bytes.contains(0), !bytes.contains(92) else { return nil }
        var segments: [[UInt8]] = []
        for part in bytes.split(separator: 47) where !part.elementsEqual([46]) {
            guard !part.elementsEqual([46, 46]) else { return nil }
            segments.append(Array(part))
        }
        guard !segments.isEmpty else { return nil }
        rawValue = String(decoding: Array(segments.joined(separator: [47])), as: UTF8.self)
    }

    /// The last path segment, delimited by the ASCII slash byte.
    public var fileName: String {
        String(decoding: rawValue.utf8.split(separator: 47).last!, as: UTF8.self)
    }

    /// Paths compare exact UTF-8 bytes, including case and Unicode spelling.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue.utf8.elementsEqual(rhs.rawValue.utf8)
    }
    public func hash(into hasher: inout Hasher) { hasher.combine(Array(rawValue.utf8)) }

    public var description: String { rawValue }

    public static func < (lhs: LintDocumentKey, rhs: LintDocumentKey) -> Bool {
        lhs.rawValue.utf8.lexicographicallyPrecedes(rhs.rawValue.utf8)
    }
}

/// A named, caller-supplied token counter. Its name is reported with every
/// token count; the closure is trusted compiled code.
public struct LintTokenizer: Sendable {
    public let name: String
    let count: @Sendable (ArraySlice<UInt8>) -> Int

    public init(name: String, count: @escaping @Sendable (ArraySlice<UInt8>) -> Int) {
        self.name = name
        self.count = count
    }
}

/// Facts about one document that only the host can supply.
///
/// The library consults no locale, clock, filesystem or network. A rule that
/// needs a missing fact is skipped and reported, never guessed.
public struct LintContext: Sendable {
    /// Logical key, e.g. for file-name rules and workspace reports.
    public var key: LintDocumentKey?
    /// Labels the report; it does not select grammar retroactively.
    public var dialect: MarkdownDialect = .commonMark
    /// Parser extensions the document was parsed with, e.g. `footnotes`.
    /// A `Document` does not record them, so rules that need an extension
    /// are skipped unless it is listed here.
    public var extensions: Set<String> = []
    public var tokenizer: LintTokenizer?
    /// Named literal term lists, e.g. replacement lexicons.
    public var lexicons: [String: [String]] = [:]
    /// A paste fragment inside the analysed snapshot, for paste-time rules.
    public var pasteFragment: SourceRange?
    /// Further named, typed facts.
    public var facts: LintObject = .empty
    /// Expected title text; never inferred from a filename or process state.
    public var expectedTitle: String?
    /// Expected serialized timestamp text, supplied and formatted by the host.
    /// The library neither reads a clock nor converts time zones.
    public var expectedTimestamp: String?
    /// Compiled native schema for the document's metadata/headings instance.
    public var schema: LintSchema?
    /// Explicit resource profile for the complete metadata/headings instance.
    /// Metadata reading and schema compilation keep their separate limits.
    public var schemaValidationProfile: LintSchemaValidationProfile = .standard
    /// Authoritative generated bodies in this exact snapshot. nil lets the TOC
    /// rule discover native markers; [] explicitly declares no generated body.
    public var generatedRegions: [LintGeneratedRegion]?

    public init() {}
}
