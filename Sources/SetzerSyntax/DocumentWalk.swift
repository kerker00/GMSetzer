/// Extensible synchronous visitor decision. Skip applies on entry, stop on either event.
public struct DocumentVisitAction: RawRepresentable, Hashable, Sendable {
    /// Stable extensible identifier; it is not an internal storage index.
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let descend = Self(rawValue: "descend")
    public static let skipChildren = Self(rawValue: "skipChildren")
    public static let stop = Self(rawValue: "stop")
}

/// One enter/leave event, following linked tree order, never flat storage order.
public struct DocumentVisit: Sendable {
    /// Opaque snapshot-view-owned node reference.
    public let node: DocumentNodeHandle
    /// Parent within the requested subtree, absent for its root.
    public let parent: DocumentNodeHandle?
    /// Public semantic node kind, independent of storage order.
    public let kind: NodeKind
    /// Depth relative to the requested traversal/query root.
    public let depth: Int
    /// True on entry, false on the balanced leave event.
    public let isEntering: Bool
    /// Original source scope, owned by the originating document view.
    public let source: DocumentSelection
}

public struct DocumentWalkSummary: Sendable {
    /// Number of nodes entered before completion or caller stop.
    public let enteredNodes: Int
    /// Whether the visitor explicitly requested stop.
    public let stoppedByCaller: Bool
}

extension DocumentServices {
    // The pending stack contains ancestors/siblings, not an entire child array.
    func scan(from root: Int = 0, budget: inout DocumentServiceBudget,
              _ body: (Int, Int?, Int, inout DocumentServiceBudget) throws -> Bool) throws {
        var next: (Int, Int?, Int)? = (root, nil, 0), siblings: [(Int, Int?, Int)] = []
        while let (index, parent, depth) = next {
            try budget.visit()
            let descend = try body(index, parent, depth, &budget)
            let node = document.nodes[index]
            let sibling = index == root ? nil : node.nextSibling
            if descend, let child = node.firstChild {
                if let sibling { siblings.append((sibling, parent, depth)) }
                next = (child, index, depth + 1)
            } else if let sibling { next = (sibling, parent, depth) }
            else { next = siblings.popLast() }
        }
    }

    /// Calls the visitor on entry/leave; stop has its own outcome, not a limit.
    /// Callbacks are trusted synchronous code and must provide their own time bounds.
    public func walk(from node: DocumentNodeHandle? = nil, control: DocumentServiceControl = .init(),
                     _ visitor: (DocumentVisit) -> DocumentVisitAction) -> DocumentServiceResult<DocumentWalkSummary> {
        let result = run(control: control) { budget in
            let start = try node.map(validate) ?? 0
            budget.scope = selection([document.nodes[start].range])
            // (node, parent, depth, leave); only depth-sized state is retained.
            var stack: [(Int, Int?, Int, Bool)] = [(start, nil, 0, false)]
            var entered = 0, stopped = false
            while let (index, parent, depth, leaving) = stack.popLast() {
                if !leaving { try budget.visit(); entered += 1 }
                try budget.emit()
                let value = document.nodes[index]
                let action = visitor(DocumentVisit(node: handle(index), parent: parent.map(handle), kind: value.kind,
                                                   depth: depth, isEntering: !leaving, source: selection([value.range])))
                try budget.check()
                guard [DocumentVisitAction.descend, .skipChildren, .stop].contains(action) else {
                    throw DocumentServiceIssue("walk.invalidAction", "Unsupported visitor decision.", status: .unsupported)
                }
                if action == .stop { stopped = true; break }
                if leaving {
                    if index != start, let sibling = value.nextSibling { stack.append((sibling, parent, depth, false)) }
                } else {
                    stack.append((index, parent, depth, true))
                    if action != .skipChildren, let child = value.firstChild { stack.append((child, index, depth + 1, false)) }
                }
            }
            return DocumentWalkSummary(enteredNodes: entered, stoppedByCaller: stopped)
        }
        guard result.isComplete, result.value?.stoppedByCaller == true else { return result }
        return .init(value: result.value, status: .stopped, issues: [], progress: result.progress,
                     coverage: .init(requested: result.coverage.requested, completed: nil))
    }
}
