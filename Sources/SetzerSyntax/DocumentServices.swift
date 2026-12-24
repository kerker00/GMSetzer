/// Extensible outcome of a bounded read-only document operation.
public struct DocumentServiceStatus: RawRepresentable, Hashable, Sendable {
    /// Stable extensible identifier; it is not an internal storage index.
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let complete = Self(rawValue: "complete")
    public static let cancelled = Self(rawValue: "cancelled")
    public static let limited = Self(rawValue: "limited")
    public static let unsupported = Self(rawValue: "unsupported")
    public static let invalidSelection = Self(rawValue: "invalidSelection")
    public static let incompleteParse = Self(rawValue: "incompleteParse")
    public static let stopped = Self(rawValue: "stopped")
}

/// Machine-readable reason, separate from a human description.
public struct DocumentServiceIssue: Error, Hashable, Sendable {
    /// Stable machine-readable issue code.
    public let code: String
    /// Human-readable issue description.
    public let message: String
    /// Explicit completion, refusal, cancellation or limit outcome.
    public let status: DocumentServiceStatus
    package init(_ code: String, _ message: String, status: DocumentServiceStatus) {
        self.code = code; self.message = message; self.status = status
    }
}

/// Limits apply to each operation; callbacks are trusted caller code.
public struct DocumentServiceControl: Sendable {
    /// Maximum bytes in the admitted source scope (the full snapshot for view operations).
    public let maximumSourceBytes: Int
    /// Maximum node visits, including repeated projection visits.
    public let maximumVisitedNodes: Int
    /// Maximum allocated/emitted records, runs or metric scalar units.
    public let maximumEntries: Int
    /// Maximum copied source or produced text/payload bytes; metadata-only results use entry limits.
    public let maximumOutputBytes: Int
    /// Maximum logical work units; not a wall-clock or callback instruction limit.
    public let maximumWork: Int
    /// Caller cancellation probe; operations check it before work and at bounded checkpoints.
    public let isCancelled: @Sendable () -> Bool
    public init(maximumSourceBytes: Int = 256 << 20, maximumVisitedNodes: Int = 1_000_000,
                maximumEntries: Int = 100_000, maximumOutputBytes: Int = 1 << 20,
                maximumWork: Int = 4_000_000, isCancelled: @escaping @Sendable () -> Bool = { false }) {
        precondition([maximumSourceBytes, maximumVisitedNodes, maximumEntries, maximumOutputBytes, maximumWork].allSatisfy { $0 >= 0 })
        self.maximumSourceBytes = maximumSourceBytes; self.maximumVisitedNodes = maximumVisitedNodes
        self.maximumEntries = maximumEntries; self.maximumOutputBytes = maximumOutputBytes
        self.maximumWork = maximumWork; self.isCancelled = isCancelled
    }
}

/// Progress counters do not imply that visiting a container analyzed its bytes.
public struct DocumentServiceProgress: Sendable {
    /// Number of node visits charged to this operation.
    public let visitedNodes: Int
    /// Number of records/runs/units charged, including intermediate projection records.
    public let producedEntries: Int
    /// Logical work units charged before performing bounded work.
    public let work: Int
    package init(visitedNodes: Int, producedEntries: Int, work: Int) {
        self.visitedNodes = visitedNodes; self.producedEntries = producedEntries; self.work = work
    }
}

/// Source scope is admitted only after ownership/limit validation. No partial
/// range is certified: completed is present only for a complete operation.
public struct DocumentServiceCoverage: Sendable {
    /// Owner-validated admitted scope, or nil if admission failed.
    public let requested: DocumentSelection?
    /// Scope whose requested operation completed, not proof every byte was semantically analyzed.
    public let completed: DocumentSelection?
    package init(requested: DocumentSelection?, completed: DocumentSelection?) {
        self.requested = requested; self.completed = completed
    }
}

/// Limited/cancelled operations return no value; a stopped walk has a summary.
/// Parser diagnostics retain a fallback value, explicitly marked incomplete.
public struct DocumentServiceResult<Value: Sendable>: Sendable {
    /// Available result; nil after a refusal, limit or cancellation.
    public let value: Value?
    /// Explicit completion, refusal, cancellation or limit outcome.
    public let status: DocumentServiceStatus
    /// Machine-coded reasons for an incomplete or refused operation.
    public let issues: [DocumentServiceIssue]
    /// Actual charged progress; visiting a container does not imply analyzing all its source.
    public let progress: DocumentServiceProgress
    /// Admitted/completed request scope; incomplete operations certify no completed source selection.
    public let coverage: DocumentServiceCoverage
    /// Whether the requested operation completed without parser diagnostics or an early stop.
    public var isComplete: Bool { status == .complete }
    package init(value: Value?, status: DocumentServiceStatus, issues: [DocumentServiceIssue], progress: DocumentServiceProgress, coverage: DocumentServiceCoverage? = nil) {
        self.coverage = coverage ?? .init(requested: nil, completed: nil)
        self.value = value; self.status = status; self.issues = issues; self.progress = progress
    }
}

final class DocumentServiceOwner: Sendable {}

/// Opaque handle bound to one DocumentServices view; copying the view preserves it.
/// A new view, even over equal bytes, has a different owner. No storage ID leaks.
public struct DocumentNodeHandle: Hashable, Sendable {
    let owner: DocumentServiceOwner
    let index: Int
    init(owner: DocumentServiceOwner, index: Int) { self.owner = owner; self.index = index }
    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.owner === rhs.owner && lhs.index == rhs.index }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(owner)); hasher.combine(index) }
}

/// Ordered, non-overlapping original-byte segments minted by the owning view.
/// Concatenation is byte-preserving, not a promise of independently valid Markdown.
public struct DocumentSelection: Sendable {
    let owner: DocumentServiceOwner
    /// Ordered, non-overlapping original UTF-8 byte segments; no generated bytes.
    public let ranges: [SourceRange]
    init(owner: DocumentServiceOwner, ranges: [SourceRange]) { self.owner = owner; self.ranges = ranges }
    /// Sum of original source segment lengths.
    public var byteCount: Int { ranges.reduce(0) { $0 + $1.count } }
}

package struct DocumentServiceBudget {
    let control: DocumentServiceControl
    package var scope: DocumentSelection?
    var work = 0, nodes = 0, entries = 0, output = 0
    package var progress: DocumentServiceProgress { .init(visitedNodes: nodes, producedEntries: entries, work: work) }
    package init(_ control: DocumentServiceControl, sourceBytes: Int) throws {
        self.control = control
        try check()
        guard sourceBytes <= control.maximumSourceBytes else { throw limit("sourceBytes") }
    }
    func limit(_ name: String) -> DocumentServiceIssue { .init("limit.\(name)", "Document service limit reached: \(name).", status: .limited) }
    package func check() throws {
        if control.isCancelled() { throw DocumentServiceIssue("cancelled", "Document operation cancelled.", status: .cancelled) }
    }
    package mutating func step(_ count: Int = 1) throws {
        try check()
        guard count <= control.maximumWork - work else { throw limit("work") }
        work += count
    }
    package mutating func visit() throws {
        try step()
        guard nodes < control.maximumVisitedNodes else { throw limit("visitedNodes") }
        nodes += 1
    }
    package mutating func emit(_ count: Int = 1) throws {
        try step()
        guard count <= control.maximumEntries - entries else { throw limit("entries") }
        entries += count
    }
    package mutating func write(_ count: Int) throws {
        try step(count)
        guard count <= control.maximumOutputBytes - output else { throw limit("outputBytes") }
        output += count
    }
}

/// An immutable read view over one parsed snapshot. No parsing or global cache.
public struct DocumentServices: Sendable {
    let document: Document
    let owner: DocumentServiceOwner
    public init(_ document: Document) { self.document = document; owner = DocumentServiceOwner() }
    /// Opaque handle to this view’s document root.
    public var root: DocumentNodeHandle { handle(0) }
    /// Selection of every original source byte, including BOM and final terminators.
    public var wholeSource: DocumentSelection { selection([SourceRange(0, document.source.count)]) }
    package func handle(_ index: Int) -> DocumentNodeHandle { .init(owner: owner, index: index) }
    func selection(_ ranges: [SourceRange]) -> DocumentSelection { .init(owner: owner, ranges: ranges) }
    func validate(_ node: DocumentNodeHandle) throws -> Int {
        guard node.owner === owner else { throw foreign() }; return node.index
    }
    func validate(_ value: DocumentSelection) throws {
        guard value.owner === owner else { throw foreign() }
    }
    func foreign() -> DocumentServiceIssue { .init("selection.foreignOwner", "Selection belongs to another document view.", status: .invalidSelection) }

    func run<Value: Sendable>(control: DocumentServiceControl,
                             _ body: (inout DocumentServiceBudget) throws -> Value) -> DocumentServiceResult<Value> {
        var budget: DocumentServiceBudget
        do { budget = try .init(control, sourceBytes: document.source.count) }
        catch let issue as DocumentServiceIssue {
            return .init(value: nil, status: issue.status, issues: [issue], progress: .init(visitedNodes: 0, producedEntries: 0, work: 0))
        } catch { preconditionFailure("Unexpected service budget failure") }
        do {
            let value = try body(&budget)
            try budget.check()
            let issues: [DocumentServiceIssue] = document.diagnostics.isEmpty ? [] : [
                .init("parse.incomplete", "The owning document has parser diagnostics; inspect Document.diagnostics.", status: .incompleteParse)
            ]
            return .init(value: value, status: issues.isEmpty ? .complete : .incompleteParse, issues: issues, progress: budget.progress,
                         coverage: .init(requested: budget.scope, completed: issues.isEmpty ? budget.scope : nil))
        } catch let issue as DocumentServiceIssue {
            return .init(value: nil, status: issue.status, issues: [issue], progress: budget.progress,
                         coverage: .init(requested: budget.scope, completed: nil))
        } catch { preconditionFailure("Unexpected document service failure") }
    }

    /// Original syntax span of one node; container prefixes may lie outside it.
    public func source(of node: DocumentNodeHandle, control: DocumentServiceControl = .init()) -> DocumentServiceResult<DocumentSelection> {
        run(control: control) { budget in
            let index = try validate(node); budget.scope = selection([document.nodes[index].range]); try budget.emit()
            return selection([document.nodes[index].range])
        }
    }

    /// Copies selected original bytes only after checking owner and output bounds.
    public func bytes(in selected: DocumentSelection, control: DocumentServiceControl = .init()) -> DocumentServiceResult<[UInt8]> {
        run(control: control) { budget in
            try validate(selected)
            budget.scope = selected
            var bytes: [UInt8] = []
            for range in selected.ranges {
                try budget.emit(); try budget.write(range.count)
                bytes.append(contentsOf: document.source[range.lowerBound..<range.upperBound])
            }
            return bytes
        }
    }
}

// Package consumers can validate opaque handles without exposing storage IDs
// or making source-backed selections transferable between document views.
extension DocumentServices {
    package var snapshot: Document { document }
    package func validatedIndex(of node: DocumentNodeHandle) throws -> Int { try validate(node) }
}
