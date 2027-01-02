import SetzerSyntax
import SetzerParser

internal enum ListEditEvent: Equatable {
    case semantic(SourceEditSemanticEvent)
    case marker([UInt8])
}

/// Source-independent expected topology for one declared structural edit.
/// List wrappers inside the admitted scope are derived from item markers and
/// blank lines; outside wrappers retain their complete original payloads.
internal struct ListEditModel {
    struct Entry {
        var data: NodeData
        var children: [Int] = []
        var marker: [UInt8]?
        var reference: [UInt8]?
        var form = 0
        var fallback: [UInt8]?
    }
    var entries: [Entry] = []
    var parents: [Int?] = []
    var original: [Int?]

    init(_ facts: InlineSourceEditing.Facts, scope: SourceRange, budget: inout DocumentServiceBudget) throws {
        let document = facts.document
        try budget.emit(document.nodes.count)
        original = Array(repeating: nil, count: document.nodes.count)
        var pending: [(Int, Int?)] = [(0, nil)]
        while let (i, parent) = pending.popLast() {
            try budget.visit()
            let node = document.nodes[i]
            let flatten = node.kind == .list && scope.contains(node.range)
            if flatten, case .list(let attributes) = node.data {
                guard let first = node.firstChild,
                      let marker = (facts.tokens[first] ?? []).first(where: { $0.role == "core.list.marker" }), marker.range.count <= 10 else {
                    throw ListSourceEditing.issue("missingMarker", "A list requires its native first-item marker.")
                }
                try budget.write(marker.range.count)
                guard MarkdownContainerSource.style(of: Array(document.source[marker.range.lowerBound..<marker.range.upperBound])) == attributes.style else {
                    throw ListSourceEditing.issue("inconsistentList", "List semantics and native first marker disagree.")
                }
            }
            var nextParent = parent
            if !flatten {
                let (reference, form) = try SourceEditSemantics.reference(node: i, facts: facts, budget: &budget)
                try SourceEditSemantics.chargePayload(node.data, budget: &budget)
                var marker: [UInt8]?
                if node.kind == .listItem || node.kind == .taskListItem {
                    let tokens = (facts.tokens[i] ?? []).filter { $0.role == "core.list.marker" }
                    guard tokens.count == 1, let range = tokens.first?.range, range.count <= 10 else {
                        throw ListSourceEditing.issue("missingMarker", "A list item requires its single native source marker.")
                    }
                    try budget.write(range.count)
                    marker = Array(document.source[range.lowerBound..<range.upperBound])
                }
                let fallback = document.customLeafFallbacks[i]
                if let fallback { try budget.write(fallback.utf8.count) }
                let new = try append(.init(data: node.data, marker: marker, reference: reference, form: form,
                                          fallback: fallback.map { Array($0.utf8) }), parent: parent, budget: &budget)
                original[i] = new; nextParent = new
            }
            var child = node.firstChild, children: [Int] = []
            while let i = child { try budget.visit(); try budget.emit(); children.append(i); child = document.nodes[i].nextSibling }
            for child in children.reversed() { pending.append((child, nextParent)) }
        }
    }

    @discardableResult
    mutating func append(_ entry: Entry, parent: Int? = nil, budget: inout DocumentServiceBudget) throws -> Int {
        try budget.emit()
        let index = entries.count; entries.append(entry); parents.append(parent)
        if let parent { entries[parent].children.append(index) }
        return index
    }

    mutating func detach(_ child: Int) {
        if let parent = parents[child] { entries[parent].children.removeAll { $0 == child } }
        parents[child] = nil
    }
    mutating func replaceChildren(_ parent: Int, _ children: [Int]) {
        entries[parent].children = children
        for child in children { parents[child] = parent }
    }

    func isEmpty(_ entry: Int, budget: inout DocumentServiceBudget) throws -> Bool {
        for block in entries[entry].children {
            try budget.step()
            guard entries[block].data == .paragraph else { return false }
            for inline in entries[block].children {
                try budget.step()
                if case .text(let value) = entries[inline].data {
                    try budget.step(value.utf8.count)
                    if !value.utf8.allSatisfy({ $0 == 32 || $0 == 9 }) { return false }
                } else if entries[inline].data != .softBreak { return false }
            }
        }
        return true
    }

    func events(budget: inout DocumentServiceBudget) throws -> [ListEditEvent] {
        var output: [ListEditEvent] = [], text: [UInt8] = [], pending: [(Int, Bool)] = [(0, false)]
        func flush(_ output: inout [ListEditEvent], _ text: inout [UInt8], _ budget: inout DocumentServiceBudget) throws {
            if !text.isEmpty { try budget.emit(); output.append(.semantic(.text(text))); text = [] }
        }
        while let (i, leaving) = pending.popLast() {
            try budget.visit()
            let entry = entries[i]
            if leaving {
                try flush(&output, &text, &budget); try budget.emit(); output.append(.semantic(.close)); continue
            }
            if case .text(let literal) = entry.data { try budget.write(literal.utf8.count); text.append(contentsOf: literal.utf8); continue }
            try flush(&output, &text, &budget)
            if let marker = entry.marker { try budget.emit(); output.append(.marker(marker)) }
            try budget.emit()
            output.append(.semantic(.open(entry.data, reference: entry.reference, form: entry.form, fallback: entry.fallback)))
            pending.append((i, true))
            for child in entry.children.reversed() { try budget.step(); pending.append((child, false)) }
        }
        try flush(&output, &text, &budget)
        return output
    }
}
