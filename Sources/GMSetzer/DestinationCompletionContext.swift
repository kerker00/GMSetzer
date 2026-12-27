public import SetzerSyntax
public import SetzerParser

public struct MarkdownDestinationCompletionContext: Sendable {
    /// One contiguous single-line component in the original source bytes.
    public let range: SourceRange
    /// Native decoded destination; no percent decoding is added here.
    public let destination: String
    /// The parser admitted the context only after a bounded closing probe.
    public let isIncomplete: Bool
}
public enum DestinationCompletionContextError: Error, Sendable {
    case unsupported, invalidPosition, limited, cancelled
}
public enum MarkdownDestinationCompletion {
    /// Escape an already URI-spelled destination for a Markdown component.
    /// Whitespace/controls refuse; callers may percent-encode URI data first.
    /// This does not add surrounding link/angle delimiters or approve a scheme.
    public static func sourceSpelling(for destination: String, maximumOutputBytes: Int = 8192) throws -> String {
        guard destination.utf8.count <= 4096, !destination.utf8.contains(where: { $0 <= 32 || $0 == 127 }) else {
            throw DestinationCompletionContextError.unsupported
        }
        var result: [UInt8] = []
        for byte in destination.utf8 {
            let escaped = [UInt8(92), 38, 60, 62, 40, 41].contains(byte)
            guard (escaped ? 2 : 1) <= max(0, maximumOutputBytes) - result.count else { throw DestinationCompletionContextError.limited }
            if escaped { result.append(92) }; result.append(byte)
        }
        return String(decoding: result, as: UTF8.self)
    }
    /// Native parsing determines both complete and still-open destination
    /// contexts. A closing probe is never returned as an edit or persisted.
    public static func context(in document: Document, atUTF8Offset offset: Int,
                               parser: MarkdownParser = .init(collectSyntaxDetails: true),
                               control: DocumentServiceControl = .init()) throws -> MarkdownDestinationCompletionContext? {
        guard !control.isCancelled() else { throw DestinationCompletionContextError.cancelled }
        guard document.tokens != nil, document.diagnostics.isEmpty else { throw DestinationCompletionContextError.unsupported }
        guard document.source.count <= min(4 << 20, control.maximumSourceBytes),
              document.nodes.count <= min(65_536, control.maximumVisitedNodes) else { throw DestinationCompletionContextError.limited }
        let index = SourceIndex(document)
        guard let position = index.position(atUTF8Offset: offset), index.utf16Offset(atUTF8Offset: offset) != nil else { throw DestinationCompletionContextError.invalidPosition }
        var remainingWork = control.maximumWork
        func select(_ parsed: Document, incomplete: Bool, closingBytes: Int = 0) throws -> MarkdownDestinationCompletionContext? {
            guard !control.isCancelled() else { throw DestinationCompletionContextError.cancelled }
            guard parsed.diagnostics.isEmpty, parsed.nodes.count <= min(65_536, control.maximumVisitedNodes),
                  let tokens = parsed.tokens, tokens.count <= remainingWork else { throw DestinationCompletionContextError.limited }
            remainingWork -= tokens.count
            var counts: [Int: Int] = [:], candidates: [SyntaxToken] = []
            for (ordinal, token) in tokens.enumerated() {
                if ordinal & 255 == 0, control.isCancelled() { throw DestinationCompletionContextError.cancelled }
                guard token.role == "core.link.destination" else { continue }
                counts[token.owner, default: 0] += 1
                if token.range.lowerBound <= offset && offset <= token.range.upperBound { candidates.append(token) }
            }
            for candidate in candidates {
                guard counts[candidate.owner] == 1,
                      candidate.range.upperBound <= document.source.count,
                      index.position(atUTF8Offset: candidate.range.lowerBound)?.line == position.line,
                      index.position(atUTF8Offset: candidate.range.upperBound)?.line == position.line else { continue }
                if incomplete {
                    guard candidate.range.upperBound == offset, parsed.nodes[candidate.owner].range.upperBound == offset + closingBytes else { continue }
                }
                let destination: String
                switch parsed.nodes[candidate.owner].data {
                case .link(let value, _), .image(let value, _): destination = value
                default: continue
                }
                guard control.maximumEntries >= 1, destination.utf8.count <= min(4096, control.maximumOutputBytes) else { throw DestinationCompletionContextError.limited }
                return .init(range: candidate.range, destination: destination, isIncomplete: incomplete)
            }
            return nil
        }
        if let result = try select(document, incomplete: false) { return result }
        let parser = try parser.validated()
        for closing: [UInt8] in [[41], [62, 41]] {
            guard document.source.count <= min(4 << 20, control.maximumSourceBytes) - closing.count else { throw DestinationCompletionContextError.limited }
            var bytes = document.source
            bytes.insert(contentsOf: closing, at: offset)
            let probe = parser.parse(bytes: bytes)
            if let result = try select(probe, incomplete: true, closingBytes: closing.count) { return result }
        }
        return nil
    }
}
