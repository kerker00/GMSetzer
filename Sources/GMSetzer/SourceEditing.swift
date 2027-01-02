public import SetzerSyntax
public import SetzerParser

/// A validated command result bound to the entire original byte snapshot.
/// Hosts additionally validate their document/configuration revision and apply
/// through their own undo/IME-safe transaction. This value performs no I/O.
public struct MarkdownSourceEditPlan: Sendable {
    private let original: [UInt8]
    private let candidate: [UInt8]
    /// Original-byte replacements; empty for a validated no-op.
    public let edits: [SuggestedEdit]
    /// Original construct admitted by the command.
    public let affectedRange: SourceRange
    /// Resulting UTF-8 selection, not UTF-16 coordinates. Heading/task/list
    /// actions collapse it to a caret; inline actions select their resulting content.
    /// Table navigation/row/column actions select a cell; table formatting and
    /// alignment preserve a collapsed caret relative to its payload.
    public let selection: SourceRange

    fileprivate init(original: [UInt8], candidate: [UInt8], edits: [SuggestedEdit],
                     affectedRange: SourceRange, caret: Int) {
        self.original = original; self.candidate = candidate; self.edits = edits
        self.affectedRange = affectedRange; self.selection = .init(caret, caret)
    }

    internal init(original: [UInt8], candidate: [UInt8], edits: [SuggestedEdit],
                  affectedRange: SourceRange, selection: SourceRange) {
        self.original = original; self.candidate = candidate; self.edits = edits
        self.affectedRange = affectedRange; self.selection = selection
    }

    /// Rejects any changed source, including changes outside the edited span.
    /// Returning the immutable result does not authorize an application write.
    public func applying(to source: [UInt8]) throws -> [UInt8] {
        guard source == original else {
            throw DocumentServiceIssue("edit.staleSource", "The complete source snapshot changed.", status: .invalidSelection)
        }
        return candidate
    }
}

/// Pure, explicitly requested source commands. No general source-splice API is
/// exposed: each operation validates its own intended semantic change.
public enum MarkdownSourceEdit {
    /// Changes a parsed ATX heading's level, preserving closing markers and
    /// all other source bytes. Setext conversion is explicitly unsupported.
    public static func headingLevel(bytes: [UInt8], atUTF8Offset offset: Int, level: Int,
                                    parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
                                    control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
                                        maximumVisitedNodes: 200_000, maximumEntries: 4096,
                                        maximumOutputBytes: 8 << 20, maximumWork: 32 << 20)) throws -> MarkdownSourceEditPlan {
        guard (1...6).contains(level) else { throw issue("invalidLevel", "Heading level must be in 1...6.") }
        return try prepare(bytes, offset: offset, command: .heading(level), parser: parser, control: control)
    }

    /// Toggles an existing parsed GFM task item; does not create a list or
    /// enable task syntax in a grammar that does not contain it.
    public static func toggleTask(bytes: [UInt8], atUTF8Offset offset: Int,
                                  parser: MarkdownParser = .init(profile: .gfm, collectSyntaxDetails: true),
                                  control: DocumentServiceControl = .init(maximumSourceBytes: 8 << 20,
                                      maximumVisitedNodes: 200_000, maximumEntries: 4096,
                                      maximumOutputBytes: 8 << 20, maximumWork: 32 << 20)) throws -> MarkdownSourceEditPlan {
        try prepare(bytes, offset: offset, command: .task, parser: parser, control: control)
    }

    private enum Command { case heading(Int), task }
    private static func issue(_ code: String, _ text: String) -> DocumentServiceIssue {
        .init("edit." + code, text, status: .unsupported)
    }
    private static func prepare(_ bytes: [UInt8], offset: Int, command: Command,
                                parser: MarkdownParser, control: DocumentServiceControl) throws -> MarkdownSourceEditPlan {
        var budget = try DocumentServiceBudget(control, sourceBytes: bytes.count)
        guard bytes.count <= 8 << 20 else { throw DocumentServiceIssue("limit.sourceBytes", "Source exceeds the command limit.", status: .limited) }
        try budget.step(bytes.count)
        guard String(validating: bytes, as: UTF8.self) != nil else { throw issue("invalidUTF8", "Source must be valid UTF-8.") }
        let index = SourceIndex(bytes)
        guard index.utf16Offset(atUTF8Offset: offset) != nil else {
            throw DocumentServiceIssue("edit.invalidPosition", "Position is not an addressable source boundary.", status: .invalidSelection)
        }
        let parser = try parser.validated()
        let document = parser.parse(bytes: bytes)
        guard document.diagnostics.isEmpty else { throw issue("incompleteParse", "A complete parse is required.") }
        var target: Int?
        let terminalCaret = offset == bytes.count && bytes.last != 10 && bytes.last != 13
        for (i, node) in document.nodes.enumerated() {
            try budget.visit()
            guard node.range.lowerBound <= offset,
                  offset < node.range.upperBound || terminalCaret && offset == node.range.upperBound else { continue }
            let matches: Bool
            switch (command, node.data) {
            case (.heading, .heading), (.task, .taskListItem): matches = true
            default: matches = false
            }
            if matches {
                if let previous = target {
                    if node.range.count < document.nodes[previous].range.count { target = i }
                } else { target = i }
            }
        }
        guard let target else { throw issue("notApplicable", "No matching parsed construct at this position.") }
        let node = document.nodes[target]
        let range: SourceRange, replacement: [UInt8], expectedData: NodeData
        switch (command, node.data) {
        case (.heading(let level), .heading(let oldLevel)):
            var start = node.range.lowerBound
            if start == 0, bytes.starts(with: [0xEF, 0xBB, 0xBF]) { start = 3 }
            while start < node.range.upperBound, bytes[start] == 32 || bytes[start] == 9 { start += 1 }
            let end = start + oldLevel
            guard end <= node.range.upperBound, bytes[start..<end].allSatisfy({ $0 == 35 }),
                  end == node.range.upperBound || [UInt8(32), 9, 10, 13].contains(bytes[end]) else {
                throw issue("unsupportedHeading", "Only source-spelled ATX headings are supported.")
            }
            range = .init(start, end); replacement = Array(repeating: 35, count: level)
            expectedData = .heading(level: level)
        case (.task, .taskListItem(let checked)):
            guard let tokens = document.tokens else { throw issue("missingDetails", "Task source details are required.") }
            var markers: [SourceRange] = []
            for token in tokens {
                try budget.step()
                if token.owner == target && token.role == "gfm.tasklist.marker" {
                    try budget.emit(); markers.append(token.range)
                }
            }
            guard markers.count == 1, let marker = markers.first, marker.count == 3,
                  marker.upperBound <= bytes.count, bytes[marker.lowerBound] == 91,
                  bytes[marker.upperBound - 1] == 93 else { throw issue("missingMarker", "A single native task marker is required.") }
            range = .init(marker.lowerBound + 1, marker.lowerBound + 2)
            replacement = [checked ? 32 : 120]; expectedData = .taskListItem(checked: !checked)
        default: throw issue("notApplicable", "Unsupported construct.")
        }
        let size = bytes.count - range.count + replacement.count
        guard size <= 8 << 20 else { throw DocumentServiceIssue("limit.outputBytes", "Output exceeds the command limit.", status: .limited) }
        try budget.write(size); try budget.step(size)
        let edit = SuggestedEdit(range: range, expected: Array(bytes[range.lowerBound..<range.upperBound]), replacement: replacement)
        let edits = edit.expected == replacement ? [] : [edit]
        if !edits.isEmpty { try budget.emit() }
        let candidate = edits.isEmpty ? bytes : try SuggestedFix(message: .init("source.edit", defaultText: "Edit Markdown construct"), edits: edits).applying(to: bytes)
        let next = parser.parse(bytes: candidate)
        guard next.diagnostics.isEmpty, next.nodes.count == document.nodes.count else {
            throw issue("semanticChange", "Candidate changed unrelated structure.")
        }
        for i in document.nodes.indices {
            try budget.visit()
            let before = document.nodes[i], after = next.nodes[i]
            guard after.data == (i == target ? expectedData : before.data),
                  after.firstChild == before.firstChild, after.nextSibling == before.nextSibling else {
                throw issue("semanticChange", "Candidate changed unrelated content or bindings.")
            }
        }
        try budget.check()
        let delta = replacement.count - range.count
        let caret = offset >= range.upperBound ? offset + delta : offset >= range.lowerBound ? range.lowerBound + min(offset - range.lowerBound, replacement.count) : offset
        return .init(original: bytes, candidate: candidate, edits: edits, affectedRange: node.range, caret: caret)
    }
}
