/// A compiled gmsetzer.schema.v1 declarative schema. This is a named native
/// subset, not a JSON Schema/CUE implementation. No references are loaded.
/// Types, enum/range/count, properties/required/additionalProperties, items,
/// literal/glob text patterns and field agreements are supported.
public struct LintSchema: Sendable {
    let root: NativeSchemaNode

    /// Unknown keywords and invalid bounds reject the entire schema. Nothing
    /// executable, recursive by reference, or environment-dependent is accepted.
    public static func read(_ definition: LintValue, limits: LintDataLimits = .init()) -> LintSchemaReadResult {
        var compiler = NativeSchemaCompiler(limits: limits)
        let root = compiler.compile(definition)
        return .init(schema: compiler.issues.isEmpty ? root.map { Self(root: $0) } : nil, issues: compiler.issues)
    }

    /// Validates caller-supplied typed data with its own source annotations.
    /// Work/finding limits and cancellation never produce a valid clean result.
    public func validate(_ data: LintMetadataNode, limits: LintDataLimits = .init(),
                         isCancelled: @escaping @Sendable () -> Bool = { false }) -> LintSchemaValidationResult {
        var validator = NativeSchemaValidator(limits: SchemaValidationLimits(limits), isCancelled: isCancelled)
        return validator.validate(data, schema: root)
    }

    /// Validates the complete supplied instance using an explicit resource profile.
    /// This does not change schema-compilation or metadata-reader limits.
    public func validate(_ data: LintMetadataNode, profile: LintSchemaValidationProfile,
                         isCancelled: @escaping @Sendable () -> Bool = { false }) -> LintSchemaValidationResult {
        var validator = NativeSchemaValidator(limits: profile.limits, isCancelled: isCancelled)
        return validator.validate(data, schema: root)
    }
}

/// Fixed resource ceilings for validating a complete native schema instance.
/// Both profiles retain depth 32, at most 1,000 issues and cancellation checks.
public enum LintSchemaValidationProfile: Hashable, Sendable {
    /// The default: 65,536 decoded bytes, 10,000 nodes and 100,000 checks.
    case standard
    /// Explicit opt-in: 1 MiB decoded bytes, 100,000 nodes and 1,000,000 checks.
    /// These are instance-data limits, not Markdown file-size guarantees.
    case largeDocument

    var limits: SchemaValidationLimits {
        var limits = SchemaValidationLimits(LintDataLimits())
        if self == .largeDocument {
            limits.bytes = 1 << 20
            limits.nodes = 100_000
            limits.checks = 1_000_000
        }
        return limits
    }
}

struct SchemaValidationLimits {
    var bytes: Int
    let depth: Int
    var nodes: Int
    let findings: Int
    var checks: Int

    init(_ limits: LintDataLimits) {
        bytes = limits.bytes; depth = limits.depth; nodes = limits.nodes
        findings = limits.findings; checks = limits.checks
    }
}

public struct LintSchemaReadResult: Sendable {
    public let schema: LintSchema?
    public let issues: [LintDataIssue]
}

public struct LintSchemaValidationResult: Sendable {
    public let isComplete: Bool
    /// Explains an incomplete result even when the finding allowance is zero.
    public let stopReason: LintDataIssueCode?
    public let issues: [LintDataIssue]
    public var isValid: Bool { isComplete && issues.isEmpty }
}

/// Immutable recursive compiled nodes are shared safely across analyses.
final class NativeSchemaNode: Sendable {
    struct Property: Sendable { let name: String; let schema: NativeSchemaNode }
    let definition: LintObject
    let properties: [Property]
    let indices: [[UInt8]: Int]
    let items: NativeSchemaNode?
    let enumerations: [[UInt8]]?
    init(_ definition: LintObject, properties: [Property], items: NativeSchemaNode?) {
        self.definition = definition; self.properties = properties; self.items = items
        indices = Dictionary(uniqueKeysWithValues: properties.enumerated().map { (Array($0.element.name.utf8), $0.offset) })
        if case .array(let values) = definition["enum"] { enumerations = values.map { MetadataSemantics.fingerprint(MetadataSemantics.metadata($0)) } }
        else { enumerations = nil }
    }
}

private struct NativeSchemaCompiler {
    let limits: LintDataLimits
    var issues: [LintDataIssue] = []
    private var remainingNodes = 0
    private var remainingBytes = 0
    private let keywords: Set<String> = ["$schema", "type", "required", "properties", "additionalProperties", "items", "enum",
        "minimum", "maximum", "minLength", "maxLength", "minItems", "maxItems", "literal", "glob", "agreements"]
    private let types: Set<String> = ["null", "boolean", "integer", "number", "string", "array", "object"]
    init(limits: LintDataLimits) { self.limits = limits }

    mutating func compile(_ definition: LintValue) -> NativeSchemaNode? {
        remainingNodes = limits.nodes; remainingBytes = limits.bytes
        var pending: [(LintValue, Int)] = [(definition, 0)]
        while let (value, depth) = pending.popLast() {
            guard remainingNodes > 0, depth <= limits.depth else { issue(.limitExceeded, [], "schema nodes/depth"); return nil }
            remainingNodes -= 1
            switch value {
            case .number(let number):
                if !number.isFinite { issue(.invalidSchema, [], "non-finite schema number"); return nil }
            case .string(let text): remainingBytes -= text.utf8.count
            case .array(let array):
                guard array.count <= remainingNodes - pending.count else { issue(.limitExceeded, [], "schema nodes"); return nil }
                pending.append(contentsOf: array.map { ($0, depth + 1) })
            case .object(let object):
                guard object.count <= remainingNodes - pending.count else { issue(.limitExceeded, [], "schema nodes"); return nil }
                for member in object { remainingBytes -= member.key.utf8.count; pending.append((member.value, depth + 1)) }
            default: break
            }
            guard remainingBytes >= 0 else { issue(.limitExceeded, [], "schema bytes"); return nil }
        }
        return node(definition, path: [])
    }

    private mutating func issue(_ code: LintDataIssueCode = .invalidSchema, _ path: [String], _ detail: String) {
        if issues.count < max(1, limits.findings) { issues.append(.init(code, path: path, detail: detail)) }
    }

    private mutating func node(_ value: LintValue, path: [String]) -> NativeSchemaNode? {
        guard case .object(let definition) = value else { issue(.invalidSchema, path, "schema must be an object"); return nil }
        var properties: [NativeSchemaNode.Property] = [], items: NativeSchemaNode?
        for field in definition {
            let here = path + [field.key]
            guard keywords.contains(field.key) else { issue(.invalidSchema, here, "unsupported keyword " + field.key); continue }
            switch field.key {
            case "$schema":
                if field.value != .string("gmsetzer.schema.v1") { issue(.invalidSchema, here, "gmsetzer.schema.v1") }
            case "type":
                let values: [String]
                if case .string(let type) = field.value { values = [type] }
                else if case .array(let array) = field.value { values = array.compactMap { if case .string(let type) = $0 { type } else { nil } }
                    if values.count != array.count { issue(.invalidSchema, here, "type names must be strings") }
                } else { values = [] }
                if values.isEmpty || !values.allSatisfy(types.contains) || Set(values).count != values.count { issue(.invalidSchema, here, "type names") }
            case "properties":
                guard case .object(let object) = field.value else { issue(.invalidSchema, here, "properties must be an object"); continue }
                for property in object {
                    if let child = node(property.value, path: here + [property.key]) { properties.append(.init(name: property.key, schema: child)) }
                }
            case "items": items = node(field.value, path: here)
            case "required":
                guard case .array(let array) = field.value else { issue(.invalidSchema, here, "required must be a string list"); continue }
                let names = array.compactMap { if case .string(let text) = $0 { text } else { nil } }
                if names.count != array.count || Set(names.map { Array($0.utf8) }).count != names.count { issue(.invalidSchema, here, "required member names") }
            case "additionalProperties":
                if case .boolean = field.value {} else { issue(.invalidSchema, here, "additionalProperties must be boolean") }
            case "enum":
                if case .array(let values) = field.value, !values.isEmpty {} else { issue(.invalidSchema, here, "enum must be a nonempty value list") }
            case "minimum", "maximum":
                if MetadataSemantics.number(field.value) == nil { issue(.invalidSchema, here, "finite numeric bound") }
            case "minLength", "maxLength", "minItems", "maxItems":
                if case .integer(let count) = field.value, count >= 0 {} else { issue(.invalidSchema, here, "nonnegative integer count") }
            case "literal", "glob":
                guard case .string(let pattern) = field.value else { issue(.invalidSchema, here, "pattern must be a string"); continue }
                if field.key == "glob", pattern.utf8.count > 256 || pattern.contains("[") || pattern.contains("]") || pattern.contains("\\") {
                    issue(.invalidSchema, here, "glob supports only literal characters, * and ?; at most 256 bytes")
                }
            case "agreements":
                guard case .array(let agreements) = field.value else { issue(.invalidSchema, here, "agreements must be a list"); continue }
                for (index, agreement) in agreements.enumerated() {
                    let whereAt = here + [String(index)]
                    guard case .object(let pair) = agreement, Set(pair.keys) == ["left", "right"] else {
                        issue(.invalidSchema, whereAt, "agreement needs exactly left and right paths"); continue
                    }
                    for side in ["left", "right"] {
                        guard case .array(let segments) = pair[side], !segments.isEmpty,
                              segments.allSatisfy({ if case .string = $0 { true } else { false } }) else {
                            issue(.invalidSchema, whereAt + [side], "path must be a nonempty string list"); continue
                        }
                    }
                }
            default: break
            }
        }
        for pair in [("minimum", "maximum"), ("minLength", "maxLength"), ("minItems", "maxItems")] {
            if let lower = definition[pair.0], let upper = definition[pair.1], MetadataSemantics.compareNumbers(lower, upper) == 1 {
                issue(.invalidSchema, path, pair.0 + " > " + pair.1)
            }
        }
        return NativeSchemaNode(definition, properties: properties, items: items)
    }
}
