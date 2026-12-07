public import SetzerSyntax

/// Explicit permission for advisory fixes. A review grant never grants consent
/// for reflow, key reordering, case/link changes or clock edits implicitly.
public struct LintFixPolicy: Hashable, Sendable {
    public var allowReviewRequired = false
    public var consent: Set<LintFixConsent> = []
    public init() {}

    /// Whether this descriptor is permitted; unknown safety values are declined.
    public func permits(_ descriptor: LintFixDescriptor) -> Bool {
        (descriptor.safety == .safe || (descriptor.safety == .reviewRequired && allowReviewRequired))
            && descriptor.consent.isSubset(of: consent)
    }
}

/// One alternative selected from one finding, bound to its complete source.
public struct LintFixSelection: Hashable, Sendable {
    public let document: LintDocumentKey?
    public let snapshot: LintSnapshotIdentity
    public let finding: LintFinding
    public let fixIndex: Int
    public init(document: LintDocumentKey? = nil, snapshot: LintSnapshotIdentity, finding: LintFinding, fixIndex: Int = 0) {
        self.document = document; self.snapshot = snapshot; self.finding = finding; self.fixIndex = fixIndex
    }
}

/// Why a selected proposal was excluded. Open set; no source is changed.
public struct LintFixSkipReason: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let stale = Self(rawValue: "stale")
    public static let consentRequired = Self(rawValue: "consent-required")
    public static let reviewRequired = Self(rawValue: "review-required")
    public static let conflict = Self(rawValue: "conflict")
    public static let duplicate = Self(rawValue: "duplicate")
    public static let noChange = Self(rawValue: "no-change")
    public static let invalidSelection = Self(rawValue: "invalid-selection")
    public static let unsupportedSafety = Self(rawValue: "unsupported-safety")
}
public struct LintSkippedFix: Hashable, Sendable {
    public let selection: LintFixSelection
    public let reason: LintFixSkipReason
    public let missingConsent: Set<LintFixConsent>
}
public struct LintFixConflict: Hashable, Sendable {
    public let document: LintDocumentKey?
    /// Both competing selections, in deterministic order.
    public let selections: [LintFixSelection]
    /// First overlapping span, or an empty range for an insertion collision.
    public let range: SourceRange
}
public struct LintFixTarget: Sendable {
    public let document: LintDocumentKey?
    public let snapshot: LintSnapshotIdentity
    /// Whole, nonconflicting transactions. No part of a conflicted fix survives.
    public let fixes: [SuggestedFix]
    public let selections: [LintFixSelection]
    /// All transaction edits in original source order.
    public let edits: [SuggestedEdit]
}

public struct LintFixPlanErrorCode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let incompletePlan = Self(rawValue: "incomplete-plan")
    public static let conflict = Self(rawValue: "conflict")
    public static let missingSnapshot = Self(rawValue: "missing-snapshot")
    public static let staleSnapshot = Self(rawValue: "stale-snapshot")
    public static let invalidBoundary = Self(rawValue: "invalid-boundary")
    public static let staleEdit = Self(rawValue: "stale-edit")
    public static let outputLimitReached = Self(rawValue: "output-limit-reached")
}
public struct LintFixPlanError: Error, Hashable, Sendable {
    public let code: LintFixPlanErrorCode
    public let document: LintDocumentKey?
    public let range: SourceRange?
}

/// A pure multi-document edit plan. It retains fingerprints and edited-byte
/// preconditions, not copies of complete input snapshots. It performs no I/O.
public struct LintFixPlan: Sendable {
    public let targets: [LintFixTarget]
    public let conflicts: [LintFixConflict]
    public let skipped: [LintSkippedFix]
    public let completeness: LintCompleteness
    public let selectionCount: Int
    public let processedSelections: Int
    let byteLimit: Int

    public var isApplicable: Bool { completeness == .complete && conflicts.isEmpty }

    /// Validates all target fingerprints, exact edited bytes and Unicode/CRLF
    /// boundaries before the host commits any change. Extra snapshots are ignored.
    /// Conflicts or an incomplete plan prohibit application, including its
    /// otherwise nonconflicting targets.
    public func validate(_ snapshots: [LintDocumentKey?: [UInt8]]) throws {
        guard conflicts.isEmpty else { throw LintFixPlanError(code: .conflict, document: conflicts[0].document, range: conflicts[0].range) }
        guard completeness == .complete else { throw LintFixPlanError(code: .incompletePlan, document: nil, range: nil) }
        var outputBytes = 0
        for target in targets {
            guard let source = snapshots[target.document] else { throw LintFixPlanError(code: .missingSnapshot, document: target.document, range: nil) }
            guard source.count == target.snapshot.byteCount, LintSnapshotIdentity(source) == target.snapshot else {
                throw LintFixPlanError(code: .staleSnapshot, document: target.document, range: nil)
            }
            let index = SourceIndex(source)
            var removed = 0, inserted = 0
            for edit in target.edits {
                guard index.utf16Range(for: edit.range) != nil else { throw LintFixPlanError(code: .invalidBoundary, document: target.document, range: edit.range) }
                guard source[edit.range.lowerBound..<edit.range.upperBound].elementsEqual(edit.expected) else {
                    throw LintFixPlanError(code: .staleEdit, document: target.document, range: edit.range)
                }
                removed += edit.range.count; inserted += edit.replacement.count
            }
            let size = source.count - removed + inserted
            guard size <= byteLimit - outputBytes else { throw LintFixPlanError(code: .outputLimitReached, document: target.document, range: nil) }
            outputBytes += size
        }
    }

    /// Returns transformed values only after every target validates. Unrelated
    /// snapshots are preserved. Filesystem/editor transactions remain host-owned.
    public func applying(to snapshots: [LintDocumentKey?: [UInt8]]) throws -> [LintDocumentKey?: [UInt8]] {
        try validate(snapshots)
        var result = snapshots
        for target in targets {
            let source = snapshots[target.document]!
            var output: [UInt8] = [], cursor = 0
            for edit in target.edits {
                output.append(contentsOf: source[cursor..<edit.range.lowerBound])
                output.append(contentsOf: edit.replacement); cursor = edit.range.upperBound
            }
            output.append(contentsOf: source[cursor...]); result[target.document] = output
        }
        return result
    }
}
