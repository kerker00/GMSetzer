import SetzerSyntax

/// Bounded, parser-independent planning of explicitly selected advisory fixes.
public enum LintFixPlanner {
    public static let maximumSelections = 10_000
    public static let maximumEdits = 100_000
    public static let maximumConflicts = 10_000
    public static let maximumEditBytes = 32 << 20
    public static let maximumSourceBytes = 256 << 20
    private static let maximumComparisons = 2_000_000
    private static let maximumInspectedEdits = 2 * maximumEdits
    private static let maximumInspectedEditBytes = 2 * maximumEditBytes

    public static func plan(_ selections: [LintFixSelection], policy: LintFixPolicy = .init()) -> LintFixPlan {
        plan(selections, policy: policy, control: .init())
    }
    /// Adds cancellation and the run's workspace byte/document limits. Findings
    /// and directive limits remain analyzer settings, not selection limits.
    /// Unique transactions consume the edit/byte allowances. A separate
    /// preflight caps inspected selected edits at twice those allowances,
    /// including duplicates and policy-excluded fixes, before sorting.
    public static func plan(_ selections: [LintFixSelection], policy: LintFixPolicy = .init(), control: LintRunControl) -> LintFixPlan {
        let byteLimit = max(0, min(control.maximumWorkspaceBytes, maximumSourceBytes))
        var skipped: [LintSkippedFix] = [], conflicts: [LintFixConflict] = [], candidates: [Candidate] = []
        var completeness: LintCompleteness = .complete, processed = 0, editCount = 0, editBytes = 0
        func result(_ targets: [LintFixTarget] = []) -> LintFixPlan {
            .init(targets: targets, conflicts: conflicts, skipped: skipped, completeness: completeness,
                  selectionCount: selections.count, processedSelections: processed, byteLimit: byteLimit)
        }
        guard !control.isCancelled() else { completeness = .cancelled; return result() }
        guard selections.count <= maximumSelections else { completeness = .fixLimitReached; return result() }
        // Sorting and duplicate hashing can inspect edit payloads. Bound their
        // total input before either pass, independently of retained edits.
        var inspectedEdits = 0, inspectedBytes = 0
        for selection in selections {
            guard !control.isCancelled() else { completeness = .cancelled; return result() }
            guard selection.finding.fixes.indices.contains(selection.fixIndex) else { continue }
            let edits = selection.finding.fixes[selection.fixIndex].fix.edits
            guard edits.count <= maximumInspectedEdits - inspectedEdits else { completeness = .fixLimitReached; return result() }
            inspectedEdits += edits.count
            for edit in edits {
                guard !control.isCancelled() else { completeness = .cancelled; return result() }
                guard edit.expected.count <= maximumInspectedEditBytes - inspectedBytes else { completeness = .fixLimitReached; return result() }
                inspectedBytes += edit.expected.count
                guard edit.replacement.count <= maximumInspectedEditBytes - inspectedBytes else { completeness = .fixLimitReached; return result() }
                inspectedBytes += edit.replacement.count
            }
        }
        let ordered = selections.enumerated().sorted {
            if less($0.element, $1.element) { return true }
            if less($1.element, $0.element) { return false }
            return $0.offset < $1.offset
        }.map(\.element)
        var identities: [LintDocumentKey?: LintSnapshotIdentity] = [:], stale: Set<LintDocumentKey?> = []
        for selection in ordered {
            if control.isCancelled() { completeness = .cancelled; return result() }
            guard (selection.document?.rawValue.utf8.count ?? 0) <= 4096 else { continue }
            if let previous = identities[selection.document], previous != selection.snapshot { stale.insert(selection.document) }
            else { identities[selection.document] = selection.snapshot }
        }
        guard identities.count <= max(0, min(control.maximumDocuments, LintRunControl.defaultMaximumDocuments)) else {
            completeness = .fixLimitReached; return result()
        }
        var sourceBytes = 0
        for identity in identities.values {
            guard identity.byteCount <= byteLimit - sourceBytes else { completeness = .fixLimitReached; return result() }
            sourceBytes += identity.byteCount
        }
        var duplicates: [LintDocumentKey?: Set<[SuggestedEdit]>] = [:]
        for selection in ordered {
            if control.isCancelled() { completeness = .cancelled; return result() }
            processed += 1
            var reason: LintFixSkipReason?
            var missing: Set<LintFixConsent> = []
            if (selection.document?.rawValue.utf8.count ?? 0) > 4096 { reason = .invalidSelection }
            else if stale.contains(selection.document) { reason = .stale }
            else if !selection.finding.fixes.indices.contains(selection.fixIndex) { reason = .invalidSelection }
            else {
                let descriptor = selection.finding.fixes[selection.fixIndex], edits = descriptor.fix.edits
                if descriptor.safety != .safe && descriptor.safety != .reviewRequired { reason = .unsupportedSafety }
                else if descriptor.safety == .reviewRequired && !policy.allowReviewRequired { reason = .reviewRequired }
                else {
                    missing = descriptor.consent.subtracting(policy.consent)
                    if !missing.isEmpty { reason = .consentRequired }
                    else if edits.contains(where: { $0.range.upperBound > selection.snapshot.byteCount }) { reason = .invalidSelection }
                    else if edits.allSatisfy({ $0.expected == $0.replacement }) { reason = .noChange }
                    else if duplicates[selection.document, default: []].contains(edits) { reason = .duplicate }
                    else {
                        guard edits.count <= maximumEdits - editCount else { completeness = .fixLimitReached; return result() }
                        for edit in edits {
                            guard edit.expected.count <= maximumEditBytes - editBytes else { completeness = .fixLimitReached; return result() }
                            editBytes += edit.expected.count
                            guard edit.replacement.count <= maximumEditBytes - editBytes else { completeness = .fixLimitReached; return result() }
                            editBytes += edit.replacement.count
                        }
                        editCount += edits.count
                        duplicates[selection.document, default: []].insert(edits)
                        candidates.append(.init(selection: selection, fix: descriptor.fix))
                    }
                }
            }
            if let reason {
                skipped.append(.init(selection: selection, reason: reason, missingConsent: missing))
                if [.stale, .invalidSelection, .unsupportedSafety].contains(reason) { completeness = .incompleteContext }
            }
        }
        let items = candidates.enumerated().flatMap { candidate, value in
            value.fix.edits.map { Item(range: $0.range, candidate: candidate, document: value.selection.document) }
        }.sorted {
            if $0.document != $1.document { return keyLess($0.document, $1.document) }
            if $0.range.lowerBound != $1.range.lowerBound { return $0.range.lowerBound < $1.range.lowerBound }
            if $0.range.upperBound != $1.range.upperBound { return $0.range.upperBound < $1.range.upperBound }
            return $0.candidate < $1.candidate
        }
        var active: [Item] = [], pairs: Set<Pair> = [], blocked: Set<Int> = [], comparisons = 0
        for item in items {
            if control.isCancelled() { completeness = .cancelled; return result() }
            active.removeAll { $0.document != item.document || $0.range.upperBound < item.range.lowerBound }
            for previous in active where previous.candidate != item.candidate {
                comparisons += 1
                guard comparisons <= maximumComparisons else { completeness = .fixLimitReached; return result() }
                guard collides(previous.range, item.range) else { continue }
                let pair = Pair(left: min(previous.candidate, item.candidate), right: max(previous.candidate, item.candidate))
                blocked.insert(pair.left); blocked.insert(pair.right)
                if pairs.insert(pair).inserted {
                    guard conflicts.count < maximumConflicts else { completeness = .fixLimitReached; return result() }
                    let overlap = SourceRange(max(previous.range.lowerBound, item.range.lowerBound), min(previous.range.upperBound, item.range.upperBound))
                    conflicts.append(.init(document: item.document,
                        selections: [candidates[pair.left].selection, candidates[pair.right].selection], range: overlap))
                }
            }
            active.append(item)
        }
        for index in blocked.sorted() { skipped.append(.init(selection: candidates[index].selection, reason: .conflict, missingConsent: [])) }
        var groups: [LintDocumentKey?: [Candidate]] = [:]
        for (index, candidate) in candidates.enumerated() where !blocked.contains(index) { groups[candidate.selection.document, default: []].append(candidate) }
        let targets = groups.keys.sorted(by: keyLess).map { key in
            let values = groups[key]!.sorted {
                let a = $0.fix.edits[0].range, b = $1.fix.edits[0].range
                if a.lowerBound != b.lowerBound { return a.lowerBound < b.lowerBound }
                if a.upperBound != b.upperBound { return a.upperBound < b.upperBound }
                return less($0.selection, $1.selection)
            }
            let edits = values.flatMap(\.fix.edits).sorted {
                ($0.range.lowerBound, $0.range.upperBound) < ($1.range.lowerBound, $1.range.upperBound)
            }
            return LintFixTarget(document: key, snapshot: values[0].selection.snapshot,
                                 fixes: values.map(\.fix), selections: values.map(\.selection), edits: edits)
        }
        skipped.sort { less($0.selection, $1.selection) }
        return result(targets)
    }
    private struct Candidate { let selection: LintFixSelection; let fix: SuggestedFix }
    private struct Item { let range: SourceRange; let candidate: Int; let document: LintDocumentKey? }
    private struct Pair: Hashable { let left: Int; let right: Int }
    private static func collides(_ a: SourceRange, _ b: SourceRange) -> Bool {
        if a.isEmpty || b.isEmpty { return a.lowerBound <= b.upperBound && b.lowerBound <= a.upperBound }
        return a.lowerBound < b.upperBound && b.lowerBound < a.upperBound
    }
    private static func keyLess(_ a: LintDocumentKey?, _ b: LintDocumentKey?) -> Bool {
        switch (a, b) { case (nil, .some): true; case (.some(let a), .some(let b)): a < b; default: false }
    }
    private static func less(_ a: LintFixSelection, _ b: LintFixSelection) -> Bool {
        if a.document != b.document { return keyLess(a.document, b.document) }
        func position(_ location: DiagnosticLocation) -> (Int, Int, Int, Int) {
            switch location { case .document: (0, 0, 0, 0); case .line(let n): (1, n, 0, n); case .source(let r): (1, r.lowerBound, 1, r.upperBound) }
        }
        let x = position(a.finding.diagnostic.location), y = position(b.finding.diagnostic.location)
        if x != y { return x < y }
        if a.finding.rule != b.finding.rule { return a.finding.rule < b.finding.rule }
        if !a.finding.discriminator.utf8.elementsEqual(b.finding.discriminator.utf8) { return a.finding.discriminator.utf8.lexicographicallyPrecedes(b.finding.discriminator.utf8) }
        if a.fixIndex != b.fixIndex { return a.fixIndex < b.fixIndex }
        if a.snapshot.byteCount != b.snapshot.byteCount { return a.snapshot.byteCount < b.snapshot.byteCount }
        if a.snapshot.digest != b.snapshot.digest { return a.snapshot.digest.lexicographicallyPrecedes(b.snapshot.digest) }
        if a.finding.fixes.indices.contains(a.fixIndex), b.finding.fixes.indices.contains(b.fixIndex) {
            let x = a.finding.fixes[a.fixIndex].fix.edits, y = b.finding.fixes[b.fixIndex].fix.edits
            for (left, right) in zip(x, y) {
                if left.range != right.range { return (left.range.lowerBound, left.range.upperBound) < (right.range.lowerBound, right.range.upperBound) }
                if left.expected != right.expected { return left.expected.lexicographicallyPrecedes(right.expected) }
                if left.replacement != right.replacement { return left.replacement.lexicographicallyPrecedes(right.replacement) }
            }
            if x.count != y.count { return x.count < y.count }
        }
        return a.finding.diagnostic.message.defaultText.utf8.lexicographicallyPrecedes(b.finding.diagnostic.message.defaultText.utf8)
    }
}
