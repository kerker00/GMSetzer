# Historical release implementation plans

Moved from `Docs/Development.md` at `a98f916` on 24 December 2026.
These checkpoint statements, commands, flags and counts describe their recorded
source; they are not current release or qualification claims. Read the
[current handbook](../Development.md) for active policy and workflows.

### 1.0 — publish the existing scope

CommonMark/GFM, optional front matter/footnotes/math/alerts/callouts, original-byte
trees/tokens, position/query/analysis services and full/progressive HTML are
implemented. M8's validated HTML facade, six DocC catalogs and API guard are
merged. Complete owner review of the declared API/documentation and M7 robustness/
performance scope, verify the exact merged release source and follow the release
checklist. No intermediate 0.7 tag is required; new syntax stays outside 1.0.

### 1.1 — comprehensive native Markdown linting

**Owner direction, 4 December 2026:** make GMSetzer the common native analysis
engine; complete this library milestone before resuming the consuming editor's
feature work. Vale is excluded for now. Version 1.1.0 is now published as a
stable source release; see the [release record](../Validation/Release/1.1.0.md).
The implementation plan and historical checkpoints below retain their original
evidence scope and documented performance limitations.
Baseline: `origin/main` `819e7d8`; the separate, unmerged
`feature/parser-throughput` work is preserved and is not an implicit prerequisite.

The former 1.1 proposal for new wikilink/attribute grammar moves to the following
syntax milestone. Linting must not silently activate that grammar. Existing
heading source anchors remain distinct from content-derived fragment identifiers.

#### Scope and release boundary

The goal is one analysis API for Markdown structure, consistency, accessibility,
document metadata and project integrity, with independently selectable rules,
exact original-source locations, explanations and advisory edits. Rules operate
on the same parse semantics as rendering. Valid literal Markdown fallbacks are
not parser errors; style rules can explicitly flag suspicious forms.

The reference inventory below freezes **427 overlapping reference entries**,
not 427 distinct GMSetzer rules: 53 active markdownlint rules, 80 maintained
remark-lint packages, 74 mdsmith rules, 91 rumdl entries, 68 documented
obsidian-linter rules, 38 mado entries and 23 gomarklint rules. Count and option
claims apply to those exact revisions, not the comparison website's moving
headlines. The mdsmith comparison is discovery material; upstream rule documents
and independently authored acceptance fixtures define each reference comparison.

Conflicting upstream defaults are separate named option profiles, not rules to
activate simultaneously. Track feature coverage, option/default parity, finding
parity and fix parity independently. Record deliberate differences with fixtures;
a faster or newer tool is not automatically a correctness oracle for another.

1.1 includes native equivalents of the document-local Markdown rules within
CommonMark/GFM and GMSetzer's already supported extensions; deterministic
front-matter/schema/metric rules; project checks over caller-supplied snapshots;
and explicit, safe source-edit planning. Equivalent findings from several
references map to one canonical rule rather than duplicate messages.

The following boundaries are deliberate and must appear in the coverage ledger:

- **Vale, general grammar/style-guide engines and LLM judgment:** outside 1.1.
  Literal terminology/replacement lists and deterministic numeric metrics remain
  possible without a language model. No built-in claims of linguistic correctness.
- **New foreign grammars:** full MDX/JSX, Quarto, Pandoc/MyST and directive grammars
  are not smuggled into this lint release. Rules requiring them are marked
  `unsupported-syntax`; recognised opaque regions or caller-supplied, validated
  facts may be checked, with that narrower scope named. No full flavour-parity claim.
- **Execution/distribution products:** CLI/LSP servers, editor plugins, npm custom
  JavaScript execution, CI hooks, build execution and embedded-code formatters are
  host products, not new runtime dependencies or library targets. Deterministic
  checks of their supplied data can still use the analysis API.
- **Networking/files:** hosts load files, resolve permissions and obtain HTTP or
  build receipts. The library neither crawls the filesystem nor fetches URLs.
  Missing, inaccessible, excluded and unknown targets are distinct outcomes.
- **Schema dialects:** provide the named declarative schema subset below; do not
  advertise complete CUE, JSON Schema, TOML or YAML language compatibility.
- **Formatting:** provide local fixes and explicit batch plans. A whole-document
  Markdown writer, general Prettier/Panache parity and formatting embedded code
  remain separate work. Syntax-preserving fixes cover overlapping lint functions.

These boundaries do not remove rows from the inventory. Every row must receive
one of `native`, `alias`, `host-input`, `unsupported-syntax`, `host-product` or
`excluded`, with rationale, own rule ID, options, fixtures and evidence. A row
cannot be labelled compatible merely because its name resembles an existing rule.
Any proposed removal of an in-scope behaviour is a scope decision, not a way to
make the release gate pass.

#### Public API and ownership contract

All work stays in the existing six products, primarily `SetzerAnalysis` and
`SetzerSyntax`. Keep Swift 6.2, declared Apple deployment floors, Linux, no
Foundation in library targets, no runtime dependencies and no consumer checkout.
The frozen 1.0 API and protected specification IDs are not regenerated to hide
changes. Existing public enums, including `NativeRule`, `DiagnosticCategory` and
`DiagnosticLocation`, do not acquire cases that break exhaustive client switches.

Preserve `NativeAnalyzer`, its three rules, identifiers, configuration identity,
default-off behaviour, message arguments, suppression semantics and existing fix
behaviour. New markdownlint-compatible behaviour must not change a legacy rule
silently; for example, the legacy first-heading and duplicate-heading semantics
need not equal an upstream rule's defaults. Legacy parity covers semantic fields
and configuration identity; the documented parser/provider release identity
continues to track `GMSetzerVersion.current` rather than pretending to remain 1.0.0.

**Naming decision, owner-confirmed 4 December 2026:** the rule collection is
called **GMSetzer Lint**. Every new native rule has one stable, descriptive ID
under `gmsetzer.lint.<name>`, for example `gmsetzer.lint.heading-increment`.
Names use lowercase ASCII words separated by hyphens; IDs are case-sensitive
and contain neither a release number nor a severity or translated wording.
Display names and explanations are separately localisable. A new numbered
`GMS001` identity scheme is not introduced.

Foreign identifiers are qualified references, for example `markdownlint/MD001`,
`remark-lint/heading-increment`, `mdsmith/MDS003` or `rumdl/MD001`. Store their
source revision, option profile and proven equivalence level in the descriptor.
Several references can describe one native rule; that does not create multiple
findings or establish identical behaviour automatically. Different defaults or
semantics need explicit profiles or distinct native rules. A reference becomes
an executable configuration alias only after its declared mapping is validated.
The original foreign identifier is retained for explanations and migration.

Native configuration uses canonical IDs or validated qualified aliases. Bare
foreign names/numbers are accepted only in the matching import/profile context,
where the upstream case and ordering rules apply. Never resolve a bare `MD001`
globally by whichever catalogue was registered first. Unknown or ambiguous
selectors are configuration issues. Changing a translated label does not rename
an ID; fundamentally changing a rule's meaning requires a new ID and a documented
migration. Existing 1.0 IDs remain supported with their existing semantics.

Add a parallel API. The following names and responsibilities are the planning
contract; final additive signatures are reviewed in L11-A before rule batches:

| Planned value/service | Responsibility |
| --- | --- |
| `LintRuleID`, `LintRuleDescriptor`, `LintRuleCatalog`, `LintForeignRuleReference` | Stable descriptive IDs, localisable names, categories/tags, validated qualified aliases, typed options/defaults, required context, explanation key, reference revision/profile/equivalence and fix capability. New IDs use `gmsetzer.lint.<name>`; legacy IDs remain intact. |
| `LintConfiguration`, `LintPreset`, `LintConfigurationCompiler` | Compile explicit layers into validated, immutable settings and a stable canonical identity. Configuration problems are separate from document findings. |
| `LintConfigurationSource`, `LintValue`, `LintConfigurationReader` | Caller-provided bytes and logical origin; JSON/JSONC and the explicitly supported YAML data subset. JSON values include null/bool/number/string/array/object; preserve order where compatibility requires it. No path discovery or code evaluation. |
| `LintContext`, `LintWorkspaceSnapshot` | Immutable caller-supplied logical document keys, exact source/parse snapshots, normalised relative paths and optional resource/foreign-region/build facts. No URL or application session types required. |
| `LintAnalyzer`, `LintReport`, `LintRunControl` | Single-document analysis, current-source findings, configuration identity, completeness/cancellation/resource status and deterministic ordering. Rules share indexed traversals. |
| `LintWorkspaceAnalyzer`, `WorkspaceLintReport` | Cross-document links/anchors, path and schema checks with related locations bound to each target snapshot. Unknown/unavailable inputs never become invented missing-file errors. |
| `LintFixDescriptor`, `LintFixPlanner` | Fix safety/applicability plus non-overlapping byte-edit plans, conflicts and complete snapshot preconditions; never editor or filesystem mutation. |
| `LintMessages` | Optional English/German lookup for every built-in finding and fix, with stable keys/typed arguments and plain fallback; language choice never reruns analysis. |

Use the existing validated `DocumentDiagnostic`, `DiagnosticReport`,
`SuggestedFix` and `SuggestedEdit` where they fit. Add companion types for
cross-document locations, classification and fix metadata rather than widening
existing enums. Pure rule analysis consumes an existing `Document`; it never
reparses or renders. A convenience facade in `GMSetzer` may orchestrate parsing
and later validation passes explicitly, retaining this dependency direction.

Each finding identifies its rule, severity, explanation, exact original byte
location, optional related locations and available fixes. Line/document findings
remain line/document findings; no fabricated character range. Scalar, malformed
UTF-8 subpart, surrogate and CRLF interiors are never rounded. Editor adapters
can derive UTF-16 from the same snapshot. Logical document keys are supplied by
the host and are not persistent file identity guarantees.

Sort reports by normalised logical path, byte location, rule ID and stable
finding discriminator; input dictionary/hash iteration cannot affect output.
Reports carry an explicit completeness status. Default limits: 10,000 findings
per document, 10,000 workspace documents and 256 MiB supplied workspace source;
callers can lower these. Exceeding a limit or cancellation is never a clean pass.
Rule callbacks remain trusted compiled code; limits cannot interrupt arbitrary
callbacks or establish a hard total-memory/time guarantee.

#### Proposed additive API (WP02, for owner review)

This proposal turns the planning contract above into reviewable Swift
signatures. It is not implemented; names and shapes become binding only after
owner review, and later packets may add members but not change reviewed ones.
Bodies, internal storage and private helpers are omitted.

**Design rules.**

1. **Open value sets are structs, not enums.** Categories, fix safety,
   completeness, context requirements, issue codes and similar sets grow with
   the rule packets. They are `RawRepresentable` structs with static constants,
   following `NodeKind`, so a later value never breaks an exhaustive client
   `switch`. The only new enum is `LintValue`, because the JSON data model is closed.
2. **Reuse validated 1.0 types.** Findings are `DocumentDiagnostic` values,
   edits are `SuggestedFix`/`SuggestedEdit`, and messages are
   `DiagnosticMessage` keys with typed arguments. Companion types add rule
   identity, fix metadata and cross-document locations without widening
   `DiagnosticCategory`, `DiagnosticLocation` or `ConfigurationIssue.Code`.
3. **Legacy stays intact.** `NativeAnalyzer`, `NativeRule`,
   `NativeAnalysisConfiguration` and `NativeAnalysisMessages` are unchanged.
   The catalogue also describes the three legacy IDs with their 1.0 semantics,
   so `LintAnalyzer` can run them; it never redirects them to new rules.
4. **Values only.** Everything is `Sendable` and `Hashable` where meaningful.
   There is no Foundation, no file or URL type and no application session type.
   The only callbacks are trusted compiled code: cancellation and a supplied tokenizer.
5. **Built-in rules only in 1.1, custom rules prepared.** Rules are
   implemented inside `SetzerAnalysis` and share internal traversals. 1.1 has
   no public custom-rule protocol (decision A), but the implementation must keep
   one possible later without changing reviewed types: every built-in rule
   conforms to one internal rule protocol whose requirements use only public
   types (`LintRuleDescriptor`, `LintContext`, `Document`, `LintFinding`,
   `LintFixDescriptor`); shared traversal state is reached through an internal
   visitor interface that could later be published; `LintRuleCatalog` is built
   from rule values rather than a hard-coded list, so it can later accept
   additional rules; and namespaces outside `gmsetzer.` stay reserved for
   such rules, so admitting them later is an additive change.

**Module placement.** All types below live in `SetzerAnalysis`, except the
parsing convenience facade, which lives in `GMSetzer`. `SetzerSyntax` gains no
new public type. The dependency direction is unchanged.

##### Identity, descriptors and catalogue

```swift
/// Stable rule identity: `gmsetzer.lint.<name>` or one of the three 1.0 IDs.
public struct LintRuleID: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let rawValue: String
    public init?(_ rawValue: String)          // 1.1: gmsetzer IDs only; other namespaces reserved for custom rules
    public init(_ legacy: NativeRule)         // added in WP03: the unchanged 1.0 ID
    public var isLegacy: Bool { get }         // the three `gmsetzer.<name>` 1.0 IDs
    // Static constants are added per rule packet, e.g. `.headingIncrement` (decision D: yes).
}

/// Qualified foreign reference such as `markdownlint/MD001`.
public struct LintForeignRuleReference: Hashable, Sendable {
    public let catalogue: String              // "markdownlint", "remark-lint", ...
    public let identifier: String             // "MD001"
    public let names: [String]                // upstream aliases, e.g. ["heading-increment"]
    public let revision: String               // pinned 40-hex commit
    public let profile: String?               // option profile reproduced by the mapping
    public let equivalence: LintEquivalence
    public var qualifiedName: String { get }  // "markdownlint/MD001"
}

/// Parity is tracked separately per dimension; nothing is assumed.
public struct LintEquivalence: Hashable, Sendable {
    public let optionParity: LintParity
    public let findingParity: LintParity
    public let fixParity: LintParity
    public var isExecutableAlias: Bool { get } // option and finding parity verified
}
public struct LintParity: RawRepresentable, Hashable, Sendable {
    public static let unverified, verified, differs, notApplicable: LintParity
}

public struct LintCategory: RawRepresentable, Hashable, Sendable {
    public static let structure, consistency, whitespace, accessibility,
                      links, tables, code, metadata, metrics, project: LintCategory
    public var diagnosticCategory: DiagnosticCategory { get } // syntax/style/accessibility
}

public struct LintContextRequirement: RawRepresentable, Hashable, Sendable {
    public static let documentKey, workspace, resourceFacts, clock, tokenizer,
                      lexicon, linkReceipts, generatedContent, pasteFragment: LintContextRequirement
}

public struct LintFixCapability: RawRepresentable, Hashable, Sendable {
    public static let none, safe, reviewRequired, mixed: LintFixCapability
}

public struct LintRuleScope: RawRepresentable, Hashable, Sendable {
    public static let document, workspace: LintRuleScope
}

public struct LintRuleDescriptor: Hashable, Sendable {
    public let id: LintRuleID
    public let displayName: DiagnosticMessage      // localisable, never an identifier
    public let explanation: DiagnosticMessage
    public let category: LintCategory
    public let tags: [String]
    public let scope: LintRuleScope
    public let defaultSeverity: DiagnosticSeverity
    public let options: [LintOptionDescriptor]      // ordered as documented
    public let requirements: Set<LintContextRequirement>
    public let requiredExtensions: Set<String>      // e.g. footnotes, front matter
    public let fixes: LintFixCapability
    public let references: [LintForeignRuleReference]
}

public struct LintOptionDescriptor: Hashable, Sendable {
    public let name: String
    public let kind: LintOptionKind
    public let defaultValue: LintValue
    public let explanation: DiagnosticMessage
}
/// Typed option shapes; validation lives in the configuration compiler.
public struct LintOptionKind: Hashable, Sendable {
    public static let boolean, string, stringList: LintOptionKind
    public static func integer(in range: ClosedRange<Int>) -> LintOptionKind
    public static func number(in range: ClosedRange<Double>) -> LintOptionKind
    public static func choice(_ values: [String]) -> LintOptionKind
    public static func list(of element: LintOptionKind) -> LintOptionKind
    public static func object(_ fields: [LintOptionDescriptor]) -> LintOptionKind
}

public struct LintRuleCatalog: Sendable {
    public static let builtIn: LintRuleCatalog
    public var descriptors: [LintRuleDescriptor] { get }   // sorted by ID
    public func descriptor(for id: LintRuleID) -> LintRuleDescriptor?
    /// Resolves a canonical ID or a qualified alias; a bare foreign name
    /// resolves only inside the given import profile.
    public func resolve(_ selector: String, profile: LintImportProfile = .native) -> LintSelectorResolution
}
public struct LintSelectorResolution: Hashable, Sendable {
    public let selector: String
    public let rules: [LintRuleID]                 // empty when unknown
    public let status: LintSelectorStatus          // .canonical, .alias, .tag, .ambiguous, .unknown, .unvalidatedAlias
}
public struct LintImportProfile: RawRepresentable, Hashable, Sendable {
    public static let native, markdownlint: LintImportProfile
}
```

##### Configuration data and compilation

```swift
/// JSON data model. Closed by the JSON specification, hence an enum.
public enum LintValue: Hashable, Sendable {
    case null
    case boolean(Bool)
    case integer(Int)
    case number(Double)                       // finite only; rejected otherwise
    case string(String)
    case array([LintValue])
    case object(LintObject)
}
/// Order-preserving object with unique keys (duplicates are reader issues).
public struct LintObject: Hashable, Sendable, Sequence {
    public init?(_ members: [(key: String, value: LintValue)])  // nil on duplicate key
    public subscript(key: String) -> LintValue? { get }
    public var keys: [String] { get }
}

public struct LintConfigurationFormat: RawRepresentable, Hashable, Sendable {
    public static let json, jsonc, yamlSubset: LintConfigurationFormat
}
/// Caller-supplied bytes; the library never discovers or opens files.
public struct LintConfigurationSource: Hashable, Sendable {
    public var origin: String                 // logical name for messages, e.g. "docs/.gmsetzerlint.json"
    public var bytes: [UInt8]
    public var format: LintConfigurationFormat
    public var profile: LintImportProfile
    public init(origin: String, bytes: [UInt8], format: LintConfigurationFormat = .json,
                profile: LintImportProfile = .native)
}
public struct LintConfigurationLimits: Hashable, Sendable {
    public var maximumBytes = 1 << 20, maximumDepth = 64, maximumLayers = 64
}
public enum LintConfigurationReader {
    /// Parses one source into a layer; `extends` references are returned for
    /// the host to resolve, never followed by the library.
    public static func read(_ source: LintConfigurationSource,
                            limits: LintConfigurationLimits = .init()) -> LintConfigurationReadResult
}
public struct LintConfigurationReadResult: Sendable {
    public let layer: LintConfigurationLayer?
    public let extends: [String]
    public let issues: [LintConfigurationIssue]
}

public struct LintPreset: RawRepresentable, Hashable, Sendable {
    public static let none, recommended, consistent, markdownlint: LintPreset
}
public struct LintRuleSetting: Hashable, Sendable {
    public var enabled: Bool?                 // nil keeps the inherited state
    public var severity: DiagnosticSeverity?
    public var options: LintObject
}
/// One ordered layer; assignment order is preserved where upstream semantics need it.
public struct LintConfigurationLayer: Hashable, Sendable {
    public var origin: String
    public var profile: LintImportProfile
    public var preset: LintPreset?
    public var assignments: [LintRuleAssignment]
    public var pathOverrides: [LintPathOverride]
    public var directives: LintDirectivePolicy? // .native, .markdownlint, .disabled; nil inherits
}
public struct LintPathOverride: Hashable, Sendable {
    public var patterns: [String]             // documented glob subset over document keys
    public var assignments: [LintRuleAssignment]
    public var range: SourceRange?
}
public struct LintRuleAssignment: Hashable, Sendable {
    public var selector: String               // canonical ID, qualified alias, tag or preset-scoped name
    public var setting: LintRuleSetting
    public var range: SourceRange?            // position in the configuration bytes, for issues
}

public enum LintConfigurationCompiler {
    /// Layers run from outermost to nearest; host overrides come last.
    /// `graph` lists each layer's resolved `extends` origins for cycle checks.
    public static func compile(_ layers: [LintConfigurationLayer],
                               graph: [String: [String]] = [:],
                               catalog: LintRuleCatalog = .builtIn,
                               limits: LintConfigurationLimits = .init()) -> LintConfigurationResult
}
public struct LintConfigurationResult: Sendable {
    public let configuration: LintConfiguration   // always usable; invalid parts are dropped *and* reported
    public let issues: [LintConfigurationIssue]
}
public struct LintConfiguration: Hashable, Sendable {
    public static let off: LintConfiguration      // the API default: no rule enabled
    public let directives: LintDirectivePolicy    // the nearest layer's policy
    public var identity: String { get }           // canonical, process-hash independent
    public func effectiveRules(for key: LintDocumentKey?) -> [LintEffectiveRule]
}
/// Explainable effective setting: value plus the layer/selector that set it.
public struct LintEffectiveRule: Hashable, Sendable {
    public let id: LintRuleID
    public let severity: DiagnosticSeverity
    public let options: LintObject
    public let origins: [LintSettingOrigin]
}
public struct LintConfigurationIssue: Hashable, Sendable {
    public let code: LintConfigurationIssueCode   // open struct: unknownRule, unknownOption,
                                                   // invalidValue, duplicateKey, cycle, missingOrigin,
                                                   // unsupportedConstruct, ambiguousSelector, limitExceeded ...
    public let origin: String
    public let range: SourceRange?                 // inside the configuration bytes, never the document
    public let message: DiagnosticMessage
}
```

##### Context, analysis and reports

```swift
/// Host-supplied logical key: normalised relative path with `/`, no `..`.
/// Not a persistent file identity.
public struct LintDocumentKey: Hashable, Comparable, Sendable {
    public let rawValue: String
    public init?(path: String)
    public var fileName: String { get }
}

public struct LintContext: Sendable {
    public var key: LintDocumentKey?
    public var dialect: MarkdownDialect = .commonMark
    public var extensions: Set<String>             // added in WP04: a Document does not record its parser extensions
    public var clock: LintTimestamp?               // supplied value, never the system clock; arrives with its first rule (G)
    public var tokenizer: LintTokenizer?
    public var lexicons: [String: [String]]        // named literal term lists
    public var foreignRegions: [LintForeignRegion] // validated opaque regions; arrives with packet E
    public var pasteFragment: SourceRange?         // fragment inside the supplied snapshot
    public var facts: LintObject                   // further named, typed facts
    public init()
}
public struct LintTokenizer: Sendable {
    public let name: String                        // reported with every token count
    public init(name: String, count: @escaping @Sendable (ArraySlice<UInt8>) -> Int)
}

public struct LintRunControl: Sendable {
    public var maximumFindings = 10_000            // per document
    public var maximumDocuments = 10_000
    public var maximumWorkspaceBytes = 256 << 20
    public var isCancelled: @Sendable () -> Bool = { false }
    public init()
}

public enum LintAnalyzer {
    public static let provider = "gmsetzer.lint"
    /// Pure analysis of an existing parse: no reparse, no rendering, no effects.
    public static func analyze(_ document: Document, context: LintContext = .init(),
                               configuration: LintConfiguration,
                               catalog: LintRuleCatalog = .builtIn,
                               control: LintRunControl = .init()) throws -> LintReport
}

public struct LintFinding: Hashable, Sendable {
    public let rule: LintRuleID
    public let diagnostic: DocumentDiagnostic       // code == rule.rawValue
    public let discriminator: String                // stable tie-breaker within one rule and location
    public let fixes: [LintFixDescriptor]           // parallel to diagnostic.fixes
}
public struct LintCompleteness: RawRepresentable, Hashable, Sendable {
    public static let complete, findingLimitReached, cancelled, incompleteContext: LintCompleteness
}
public struct LintReport: Sendable {
    public let source: [UInt8]
    public let configurationIdentity: String
    public let findings: [LintFinding]              // byte location, rule ID, discriminator
    public let completeness: LintCompleteness
    public let skippedRules: [LintSkippedRule]      // enabled-rule skips, including an incomplete ordinary run
    public var diagnosticReport: DiagnosticReport { get } // existing 1.0 view and ordering
}
```

##### Workspace

```swift
public struct LintWorkspaceDocument: Sendable {
    public let key: LintDocumentKey
    public let document: Document
    public var context: LintContext
}
public struct LintResourceStatus: RawRepresentable, Hashable, Sendable {
    public static let present, missing, inaccessible, excluded, unknown: LintResourceStatus
}
public struct LintResourceFact: Hashable, Sendable {
    public let key: LintDocumentKey
    public let isDirectory: Bool
    public let status: LintResourceStatus
}
public struct LintLinkReceipt: Hashable, Sendable {
    public let destination: String
    public let outcome: LintLinkOutcome             // open struct: reachable, clientError, serverError, transportError, notChecked
    public let statusCode: Int?
}
public struct LintWorkspaceSnapshot: Sendable {
    public init(documents: [LintWorkspaceDocument], resources: [LintResourceFact] = [],
                linkReceipts: [LintLinkReceipt] = [], generatedContent: [LintDocumentKey: [UInt8]] = [:],
                isComplete: Bool)
}
public struct LintLocation: Hashable, Sendable {
    public let document: LintDocumentKey
    public let location: DiagnosticLocation
}
public enum LintWorkspaceAnalyzer {
    public static func analyze(_ snapshot: LintWorkspaceSnapshot, configuration: LintConfiguration,
                               catalog: LintRuleCatalog = .builtIn,
                               control: LintRunControl = .init()) throws -> WorkspaceLintReport
}
public struct WorkspaceLintReport: Sendable {
    public let documents: [LintDocumentReport]                        // sorted by key
    public let crossDocumentFindings: [LintWorkspaceFinding]          // related locations carry their key
    public let dependencies: [LintDependencyEdge]                     // portable values for renames/moves
    public let completeness: LintCompleteness
}
```

##### Fixes, planning and messages

```swift
public struct LintFixSafety: RawRepresentable, Hashable, Sendable {
    public static let safe, reviewRequired: LintFixSafety
}
public struct LintFixConsent: RawRepresentable, Hashable, Sendable {
    public static let reflow, keyReorder, caseChange, linkRewrite, clockEdit: LintFixConsent
}
public struct LintFixDescriptor: Hashable, Sendable {
    public let fix: SuggestedFix
    public let safety: LintFixSafety
    public let reason: DiagnosticMessage?            // required for reviewRequired
    public let consent: Set<LintFixConsent>          // explicit policy needed before applying
}

/// Complete-input identity: byte length plus SHA-512 of the whole snapshot
/// (decision C), computed by an internal pure-Swift implementation.
public struct LintSnapshotIdentity: Hashable, Sendable {
    public init(_ source: [UInt8])
}
public struct LintFixPolicy: Hashable, Sendable {
    public var allowReviewRequired = false
    public var consent: Set<LintFixConsent> = []
}
public struct LintFixSelection: Hashable, Sendable {
    public let document: LintDocumentKey?
    public let snapshot: LintSnapshotIdentity
    public let finding: LintFinding
    public let fixIndex: Int
}
public enum LintFixPlanner {
    public static func plan(_ selections: [LintFixSelection], policy: LintFixPolicy = .init()) -> LintFixPlan
}
public struct LintFixPlan: Sendable {
    public let targets: [LintFixTarget]               // one per document, sorted by key
    public let conflicts: [LintFixConflict]           // overlap/insertion collisions, never resolved silently
    public let skipped: [LintSkippedFix]              // with explainable reason
    /// Checks every target snapshot before the host commits any change.
    public func validate(_ snapshots: [LintDocumentKey?: [UInt8]]) throws
    public func applying(to snapshots: [LintDocumentKey?: [UInt8]]) throws -> [LintDocumentKey?: [UInt8]]
}

public enum LintMessages {
    public static let supportedLanguages: [String]    // ["de", "en"]
    public static func text(for message: DiagnosticMessage, languageTag: String) -> String
}
```

`GMSetzer` adds a convenience facade that owns parsing, so `SetzerAnalysis`
keeps no parser dependency:

```swift
public enum MarkdownLint {
    public static func lint(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                            context: LintContext = .init(), configuration: LintConfiguration,
                            control: LintRunControl = .init()) throws -> LintReport
    /// Opt-in fix-all: at most `maximumRounds` (≤ 10) reparse/reanalyse rounds,
    /// repeated-state detection and an explicit stop reason.
    public static func fixAll(bytes: [UInt8], parser: MarkdownParser = MarkdownParser(),
                              context: LintContext = .init(), configuration: LintConfiguration,
                              policy: LintFixPolicy = .init(), maximumRounds: Int = 10) throws -> LintFixAllResult
}
```

##### Supporting value types

These complete the signatures above. Each is a plain value; `open` marks a
`RawRepresentable` struct with static constants (design rule 1).

| Type | Shape |
| --- | --- |
| `LintSelectorStatus` | open: `canonical`, `alias`, `tag`, `ambiguous`, `unknown`, `unvalidatedAlias` |
| `LintDirectivePolicy` | open: `native`, `markdownlint`, `disabled` |
| `LintSettingOrigin` | layer origin, selector, optional configuration range |
| `LintConfigurationIssueCode` | open: `invalidSyntax`, `unknownKey`, `unknownRule`, `unknownOption`, `unknownPreset`, `invalidValue`, `duplicateKey`, `ambiguousSelector`, `unvalidatedAlias`, `cycle`, `missingOrigin`, `layerOrder`, `unsupportedConstruct`, `limitExceeded` |
| `LintTimestamp` | validated ISO 8601 date or date-time text supplied by the host; compared lexically after normalisation, never via the system clock |
| `LintForeignRegion` | source range, grammar name (`mdx`, `quarto`, ...), validated facts as `LintObject` |
| `LintSkippedRule` | Rule ID, detail and open `LintSkipReason`: missing requirement, missing extension, workspace scope, unknown rule, unsupported syntax or `incompleteRun` (`incomplete-run`). For deferred suppression auditing, detail is `LintCompleteness.rawValue`. |
| `LintDocumentReport` | document key and its `LintReport` |
| `LintWorkspaceFinding` | `LintFinding` plus its `LintLocation` and related `LintLocation`s |
| `LintDependencyEdge` | source key, target key, kind (`link`, `include`, `catalog`, `toc`), source range |
| `LintLinkOutcome` | open: `reachable`, `clientError`, `serverError`, `transportError`, `notChecked` |
| `LintFixTarget` | optional document key, `LintSnapshotIdentity`, ordered whole fixes/selections and flattened source-ordered edits |
| `LintFixConflict` | the competing selections and the overlapping byte range |
| `LintSkippedFix` | selection, missing consents and reason: stale, consent/review required, conflict, duplicate, no-op, invalid selection or unsupported safety |
| `LintFixAllResult` | accepted source/history, optional fresh report, issue and snapshot identity, unapplied plan, separate rejected report; stop (`converged`, `noApplicableFixes`, `roundLimit`, `repeatedState`, `conflict`, `incomplete`) |

##### Owner decisions on the proposal

| | Question | Decision (owner, 4 December 2026) |
| --- | --- | --- |
| A | Public custom-rule protocol in 1.1? | **No**, but the implementation must keep it possible later; see design rule 5 for the binding constraints. |
| B | Finding order | **As planned:** `LintReport` orders by byte location, rule ID and discriminator. `diagnosticReport` keeps the 1.0 `DiagnosticReport` order, which places severity before the code. |
| C | Complete-snapshot precondition | **Byte length plus SHA-512** over the whole snapshot, using an internal pure-Swift SHA-512, in addition to the exact edited bytes. Full snapshots are not retained in a plan. |
| D | Static rule-ID constants such as `LintRuleID.headingIncrement` | **Yes.** Each rule packet adds the constants for its rules; typos are caught at compile time and the additions are additive. |

#### Rule families and implementation packets

| Packet | Scope / deliverable | Required completion evidence |
| --- | --- | --- |
| **L11-A — catalogue and additive foundation** | Freeze every reference row and option profile; implement registry, descriptors, typed settings, completeness and deterministic reporting. Preserve all legacy entry points. | Catalogue coverage has no unclassified rows; legacy golden results/API baseline pass; independently authored source-position and ordering tests. |
| **L11-B — configuration and suppressions** | Native configuration plus markdownlint import, presets, per-path overrides, scoped inline exceptions and explainable effective settings. | Precedence/alias/unknown-option tests; Unicode/code/comment cases; configuration errors never underline unrelated document text. |
| **L11-C — whitespace and headings** | All spacing/newline/heading rules in the fixed markdownlint/remark inventories, including suspected malformed headings, heading consistency and duplicate scopes. | All reference option/default cases, positive and negative fixtures; legal code/literal text excluded as specified; legacy semantics unchanged. |
| **L11-D — lists, quotes and inline style** | Bullet/ordered/task lists, nesting/indentation, blockquote continuity, emphasis/strong/strikethrough, hard breaks and horizontal rules. | Tight/loose/nested/empty cases, tabs/projections, task-checkbox cases, emphasis-versus-literal examples and safe edit tests. |
| **L11-E — code, HTML and extension boundaries** | Code fence style/language, fenced/indented code, shell-prompt checks, HTML policy and supported callout/math/extension consistency. Explicit foreign-region handling. | Nested fences, info strings, opaque content and supported extension combinations; no execution or diagnostics inside protected content by accident. |
| **L11-F — links, images, tables and footnotes** | All local link/reference/image rules, descriptive link/alt text, table shape/pipes/alignment, footnote definitions/references and optional normalisation edits. | Escapes/entities, reference-label normalisation, Unicode, duplicate/unused definitions, code/HTML exclusions and original-byte fixes; no guessed targets. |
| **L11-G — metadata and deterministic document checks** | Front-matter structure/style, portable schemas, required sections/mentions/patterns, file/section/paragraph limits, repetition, terminology, readability and token-budget data. | Named schema/metric scope, grammar rejection tests, fixed clock/tokenizer inputs, no linguistic/model claims, every mdsmith/obsidian row classified. |
| **L11-H — project context and generated-region validation** | Cross-file links/fragments, caller-selectable slugs, resource/directory conventions, file kinds, cross-file metadata agreement, duplicate content and TOC/include/catalog/build freshness checks. | Multi-document fixtures; cycles, relative paths/case/duplicates/unknown permissions, incoming/outgoing references and stale input; dependency edges are portable values. |
| **L11-I — advisory fixes and batch planning** | Safe/review-required fixes, conflict detection, multi-file edit proposals, explicit fix-all rounds and explainable skipped fixes. | Exact-source preconditions, overlapping/insertion conflicts, idempotence/cycle detection and parse/semantic checks for the declared safe subset. |
| **L11-J — hardening, portability and reference acceptance** | Complete differential corpus, parser/spec regressions, API/DocC, minimum Swift/macOS/Linux checks and measured all-rule costs. | Protected spec IDs unchanged; old consumers compile; exact reference revisions/results retained; no unsupported row counted as parity. |
| **L11-K — source release and consumer handoff** | Final 1.1.0 identity, release notes, source-only archives and independent exact-version consumer. | Owner merge/release approval, immutable release commit/tag, reproducible source archives and compatible native lint API. Consumer UI remains separate. |

Order is A → B → C → D → E → F → G → H → I → J → K. I's low-level
fix metadata is designed in A and exercised by every earlier rule packet; the
batch orchestrator is finalised in I. Rule families do not wait until J for tests.
Each packet uses a scoped branch/PR and owner merge; do not rewrite or reuse the
unmerged throughput branch. If that work merges separately, rebase/reconcile and
rerun affected parser equivalence checks before combining claims.

#### Work packages (PR-sized)

**Owner decisions, 4 December 2026:** the packets above are split into the
PR-sized work packages below; each uses its own branch from `main` and an owner
merge. The `.recommended` preset is delivered early as a vertical slice (WP10)
across C and F, so that the new API is proven on real rules before the large
families build on it. The remaining packet order is unchanged. After WP01
reported 168 distinct native rules (see the
[frozen reference ledger](#frozen-reference-ledger-planning-baseline)), the owner
kept the complete scope in 1.1, including WP20 and WP22 (4 December 2026).
This table records the agreed package sequence; the [current-state record](../Development.md#current-state) identifies implemented and merged work.

| WP | Packet | Scope | Done when |
| --- | --- | --- | --- |
| **WP01 — machine-readable ledger** | A | Move the 427 frozen rows into a data file with a Python check; map every row to a planned `gmsetzer.lint.<name>` ID or a boundary class and merge overlaps. | No unclassified row; pinned revisions and counts verified; the number of distinct native rules is reported for the scope decision. |
| **WP02 — API proposal review** | A | Final additive signatures for the planned values/services, including low-level fix metadata. Documentation only. | Owner has reviewed and accepted the signatures. |
| **WP03 — catalogue types** | A | `LintRuleID`, `LintRuleDescriptor`, `LintRuleCatalog`, `LintForeignRuleReference`, `LintValue` and typed options; the three legacy rules described without new enum cases. | API check shows only additive changes; legacy golden results unchanged. |
| **WP04 — analyzer and report** | A | `LintAnalyzer`, `LintReport`, `LintRunControl`: shared single traversal, deterministic ordering, completeness, limits and cancellation. | Ordering/source-position tests; off mode produces no findings. |
| **WP05 — messages** | A | `LintMessages` English/German infrastructure. `LintFixDescriptor` (`safe` / `review-required`) moved to WP04 because `LintFinding` needs it. | Every later rule can ship its messages with it. |
| **WP06 — analysis measurement baseline** | A/J | Committed harness for pure analysis cost with frozen inputs. | Harness committed; the measured run follows owner authorisation. |
| **WP07 — native configuration** | B | `LintConfiguration`, compiler, `.none`/`.recommended`/`.consistent`, canonical identity, JSON/JSONC reader for `.gmsetzerlint.json(c)`. | Precedence/unknown-option tests; configuration issues separate from findings. |
| **WP08 — inline directives** | B | Native directives in eligible HTML comments only; scoped suppressions. | Code/escaped/malformed directive cases. |
| **WP09 — markdownlint import** | B | YAML subset, MD aliases/names/tags and markdownlint directives in their profile. Needs WP11a and the alias acceptance WP09a; WP11b is not a prerequisite. | Aliases run only where WP09a verified them; rejected YAML constructs reported. |
| **WP10 — `.recommended` slice** | C/F | MD001, MD009, MD024, MD042, MD045, MD051, MD052, MD053, MD056, MD059 equivalents plus `footnote-undefined` and `frontmatter-duplicate-key`. | Complete fixtures, messages and fixes for the preset; first analysis cost measured. |
| **WP11a — C1 core whitespace and lines** | C | `hard-tabs` (MD010), `multiple-blank-lines` (MD012), `final-newline` (MD047), `line-ending-style`, `indentation-character`, `multiple-consecutive-spaces`. | Fixtures protect Markdown indentation, code and hard breaks; safe fixes keep structure and displayed text, structural or literal edits need review. |
| **WP11b — C1 text hygiene** | C | `character-spacing`, `cjk-latin-spacing`, `ellipsis-character`, `hyphenated-line-break`, `invalid-utf8`, `invisible-characters`, `mojibake`, `merge-conflict-markers`, `unclosed-html-comment`. | Conservative detection, above all for mojibake, invisible characters and typography; meaning-changing fixes need review. |
| **WP09a — markdownlint alias acceptance** | B/J | The 13 markdownlint mappings of WP10 and WP11a (MD001, MD009, MD010, MD012, MD024, MD042, MD045, MD047, MD051, MD052, MD053, MD056, MD059) against the pinned markdownlint: defaults, every supported option and normalised findings including source ranges and exclusions; the six open WP10 comparison cases are included. | Option and finding parity marked verified only with an executed receipt; fix parity is a separate dimension; unresolved aliases stay blocked. |
| **WP09b — host settings support** | B | The library side of a settings screen in which every rule can be switched and configured, including a global off switch; see [Settings support](#settings-support-for-host-applications). | Settings round trip, global off, option metadata and validation tests; no UI type in the library. |
| **WP12 — C2 length rules** | C | MD013, heading/line length with explicitly defined measurement units. | Unit/profile fixtures, including markdownlint counting. |
| **WP13a — C3 heading spacing** | C | Six rules: MD018–MD023, including open/closed ATX separators, blank lines and indentation. | Own/reference option and source-range evidence; safe versus review-required fixes; legacy rules unchanged. |
| **WP13b — C3 heading style and structure** | C | Five rules: MD003, MD025, MD026, MD036 and MD041; consistent style follows the first occurrence. | Packet C evidence; legacy heading semantics unchanged. |
| **WP14 — D1 lists** | D | Markers, indentation, ordered values, spacing, task checkboxes. | Packet D evidence for list rows. |
| **WP15 — D2 quotes and inline style** | D | Blockquotes, emphasis/strong/strikethrough markers, hard breaks, horizontal rules. | Packet D evidence for the remaining rows. |
| **WP16 — E code, HTML, extensions** | E | Code style/language, shell prompts, HTML policy, extension consistency; foreign syntax classified `unsupported-syntax`; `flavor-compatibility` (moved from C by owner decision, 4 December 2026). | Packet E evidence. |
| **WP17 — F1 links, references, images** | F | Remaining link/reference/image and literal-URL rules, definition order/case. | Packet F evidence for these rows. |
| **WP18 — F2 tables and footnotes** | F | MD055, MD058, MD060, padding/alignment/hidden cells, footnote rules. | Packet F evidence for the remaining rows. |
| **WP19 — G1 front matter and schemas** | G | Front-matter structure/style and the declarative schema subset. | Packet G evidence for these rows. |
| **WP20 — G2 metrics and structure** | G | Required sections, proper names, limits, repetition, readability, token budget. | Packet G evidence. |
| **WP21 — H1 workspace analysis** | H | `LintWorkspaceAnalyzer`: cross-file links/fragments, slugs, file-name rules. | Packet H multi-document evidence. |
| **WP22 — H2 generated regions and C completion** | H/C | TOC/catalog/include and supplied build freshness; six outstanding heading rules. Full-snapshot identity foundation brought forward from WP23. | Packet H/C evidence. |
| **WP23 — fix planner** | I | `LintFixPlanner`: multi-file plans, conflicts, at most ten fix-all rounds. | Packet I evidence. |
| **WP24 — reference acceptance** | J | Differential runs against the pinned reference tools under `Tools/`. | Packet J evidence; long runs need owner authorisation. |
| **WP25 — hardening and performance** | J | Platforms, regressions and all-rule cost against the acceptance ceilings. | Packet J evidence. |
| **WP26 — 1.1.0 release** | K | Release identity, notes and archives. | Packet K evidence; tag and release only after separate owner confirmation. |

Order: WP01 → WP02 → WP03–WP06 → WP07–WP08 → WP10 → WP11a → WP11b → WP09a →
WP09 → WP09b → WP12 → WP13a → WP13b → WP14–WP22 → WP23 → WP24–WP25 → WP26. Every rule package adds its fixtures,
messages and ledger rows; it does not wait for J.

#### Configuration and rule semantics

- **Native presets:** `.none` is the API default. `.recommended` selects the
  native equivalents of MD001, MD009, MD024, MD042, MD045, MD051, MD052, MD053,
  MD056 and MD059, plus `gmsetzer.lint.footnote-undefined` and
  `gmsetzer.lint.frontmatter-duplicate-key` when those extensions are selected.
  `.consistent` adds the equivalents of MD003, MD004, MD029, MD046, MD047,
  MD048, MD049 and MD050, inferring supported markers from the first valid
  occurrence at the documented document/list scope and identifying that origin.
  `.markdownlint` selects exactly the 53 frozen upstream rules/default options,
  without silently adding project or extension checks. A records the concrete
  descriptors/alias mappings for these fixed memberships. Conflicting policies
  never all become enabled accidentally.
- **Resolution:** host-provided explicit overrides follow ordered project layers
  from outermost to nearest. Native project data uses `.gmsetzerlint.json` or
  `.gmsetzerlint.jsonc`; importing `.markdownlint.json/.jsonc/.yaml/.yml` is explicit
  input, not a filesystem scan. `extends` references are resolved by the host and
  supplied as a bounded acyclic graph; missing/cyclic origins are configuration issues.
- **Compatibility:** accept the frozen MD aliases/names, documented tags/options,
  severities and comment directives only in their declared profile. Preserve
  meaningful source order for default/tag/explicit assignments; canonical final
  identity is independent of process hashes. Unknown rules/options and unsupported
  executable configs/custom plugins are reported, never silently dropped.
- **Data formats:** JSON is complete for configuration data; JSONC supports line/
  block comments and trailing commas outside strings. YAML supports mappings,
  sequences, quoted/plain scalars and block scalars required by named fixtures;
  anchors, merges, aliases, tags and executable extensions are rejected explicitly
  until individually specified. Duplicate keys, non-finite/out-of-range numbers,
  nesting and byte limits have deterministic errors. This is a declared import
  subset, not a complete YAML/TOML/CUE implementation.
- **Inline policy:** support GMSetzer directives and the frozen markdownlint
  disable/enable/line/next-line/file/capture/restore/configure behaviours in that
  compatibility profile. Parse actual eligible HTML comments, not arbitrary matches
  in code or escaped literals. Scope names use canonical aliases and validated
  original coordinates; malformed/unknown directives are separate diagnostics.
- **Style measurement:** define each rule's units, hard-break exclusions, nested
  projections and source-versus-decoded text. markdownlint profile reproduces its
  pinned counting/normalisation; native Unicode modes are separately named.
  Display width in a consumer's font is not a library byte/character count.
- **Context:** required metadata/resource/project facts are advertised by each
  descriptor. Incomplete facts produce an explicit incomplete/unknown outcome,
  not false findings. External URL verification consumes host-supplied receipts;
  request scheduling, authentication, rate limiting and network effects remain host-owned.
- **Schemas:** native declarative schemas cover required/allowed keys, primitive
  field types, enum/range/count constraints, nested mappings/sequences, literal/glob
  patterns and field-agreement constraints. Unknown schema constructs are rejected.
  Typed front-matter/kind data and constraints are reusable without application names.
- **Metrics:** word/character/section counts name their Unicode/tokenisation policy.
  Readability states its formula and applicable language; token counts require a
  named supplied tokenizer or are explicitly estimates. No current locale, clock,
  model, network or filesystem is consulted. Time-dependent metadata uses a supplied
  clock value; generated/build freshness uses supplied expected content/receipts.
- **Generated regions:** built-in TOC/catalog expectations can be derived from
  supplied documents/paths; include/build expectations may be supplied. Validate
  declared boundaries and cycles. Never execute a recipe, include a real file or
  overwrite content. Renames/moves return dependency information and advisory
  multi-file edits, not filesystem operations.

#### Fix and editor handoff contract

Mark fixes as `safe` or `review-required` with a reason; absence of a fix is
normal. A safe fix must preserve the declared Markdown/extension semantics and
unaffected original bytes. Reflow, front-matter key reordering, case changes,
link rewrites and supplied-clock edits require explicit policy/consent. Never
silently sort lists, change hard breaks, discard comments or deduplicate metadata.

A plan checks complete input-snapshot identity in addition to edited substrings.
All target documents are checked before a host commits any multi-file change.
Collisions are surfaced rather than resolved by whichever rule ran last. Fix-all
is opt-in; use at most ten explicit rounds, reanalysis on each new snapshot and
repeated-state detection. Stop with remaining findings/conflicts/incomplete status;
do not call that a fully fixed document. Parsing for semantic validation belongs
to the facade/host, not a new parser dependency in `SetzerAnalysis`.

The consuming editor owns blue wavy underlines, severity presentation, hover/
context menus, problem lists, accessibility rotors, localization preferences,
latest-result scheduling and undo/IME-safe application. GMSetzer supplies every
required range, stable message key/arguments, explanation, related target and fix.
No color, SwiftUI/AppKit/UIKit type or application revision enters the library.
The library can be accepted by independent consumers before editor UI acceptance.

#### Settings support for host applications

Owner decision, 4 December 2026: every rule must be switchable and configurable
in a host application's settings, including a global switch that turns linting
off, and with everything such a screen needs. The settings screen itself stays
in the consuming application; GMSetzer supplies the data and operations, without
SwiftUI/AppKit/UIKit types. WP09b closed the gaps below; later rule packages
need no settings work because the screen is driven by the catalogue. The
consumer view is in [host settings support](../README.md#host-settings-support).

| Need | Library support | State |
| --- | --- | --- |
| Global off switch | `LintConfiguration.off` does no analysis work and reports nothing; a host toggles between it and the compiled configuration. The layer key `fixes` (`LintFixOffer`: `all`, `safe`, `none`) filters proposals without changing findings; inline directives switch off with `directives: disabled`. | Exists (off WP04, fix offer WP09b) |
| List every rule | `LintRuleCatalog.builtIn.descriptors` with ID, category, tags, default severity, scope, required extensions/context, fix capability and foreign references; English/German name and explanation through `LintMessages`. Rules that need an absent extension or context are shown as unavailable with the reason, not hidden: `LintRuleCatalog.availability(of:in:)` gives the analyzer's skip reason and detail. | Exists (availability WP09b) |
| Group, search, filter | Category and tags, canonical ID, foreign identifiers and names, localized text. | Exists |
| Switch and tune one rule | A host layer with `LintRuleAssignment`/`LintRuleSetting`: enabled, severity and options; selectors also work for tags (switch a whole group). | Exists (WP07) |
| Typed option controls | Each option has a public, read-only shape so a UI can render a toggle, number field with range, choice list, text, list or regex field, plus its default and localized explanation: `LintOptionKind.control` (open `LintOptionControl`), `integerRange`, `numberRange`, `choices`, `element`, `fields` and `accepts(_:)`. | Exists (WP09b) |
| Presets and reset | Presets as starting points; reset one rule, a group or everything to the preset or rule defaults; list the settings that differ from the chosen preset: `LintConfigurationLayer.resetting(_:to:catalog:)` with `LintResetTarget` (`inherited`, `ruleDefaults`) and `LintConfiguration.differences(from:for:)`. | Exists (helpers WP09b) |
| Explain the effective value | `effectiveRules(for:)` with the origin of every value (preset, project file, host layer). | Exists |
| Validate input | Compiler issues with codes, localized messages and the selector/option they concern, so a UI can mark the field; issues carry `selector`, `rule` and `option`. | Exists (field reference WP09b) |
| Persist and share | Write a host layer back as canonical `.gmsetzerlint.json`, so `read(write(layer))` reproduces it and CLI/CI use the same settings; comments of hand-written files are not preserved. markdownlint files are imported since WP09. `LintConfigurationWriter.write(_:extends:)` writes native layers only. | Exists (writer WP09b) |
| Per-folder and per-file rules | Path overrides and inline directives. | Exists (WP07/WP08) |
| Fix preferences | Offer safe fixes only, or also review-required ones (`fixes: safe`); consents such as `linkRewrite` are granted by the fix planner when fixes are applied. | Offer filter exists (WP09b); independent review/consent grants exist in the WP23 planner |
| Apply changes | A changed setting changes `identity`; the host reanalyses without reparsing, except when parser extensions change. | Exists |

WP09b acceptance: tests show that the global off switch does no rule work; that
every built-in option has a public shape, default and German/English
explanation; that writing and reading a host layer round-trips, including
options, path overrides, preset and directive policy; that reset and preset
difference helpers are exact; and that an invalid option value yields an issue
naming the rule and option. The public additions are additive and checked by the
API check. Consumer UI acceptance remains outside this repository.

#### Acceptance gates and retained evidence

**21 December release exception:** the owner chose release preparation with
unmet/unqualified performance objectives documented as known limitations.
L11-G06 latency/full-campaign closure and parallel production adoption no longer
block 1.1 preparation. This does not mark them passed or waive resource bounds,
correctness, compatibility or the remaining final-source checks. Preserve the
original targets and evidence; see the [decision](../Plans/release-1.1-readiness.md).

| Gate | Mandatory result before 1.1 release |
| --- | --- |
| L11-G01 coverage | Every frozen reference entry and option is classified and traceable to an own rule or an explicit boundary; every claimed equivalent has an executed comparison. No unclassified/untested in-scope row is accepted as complete. |
| L11-G02 correctness | Independently authored positive/negative/corner fixtures for every rule; LF/CRLF/CR, BOM, tabs, Unicode/combining/emoji/RTL/CJK, invalid bytes, empty input, projected containers and all supported extensions. No global regex substitute for Markdown context. |
| L11-G03 compatibility | Frozen 1.0 signatures, enum cases, defaults, old native findings/messages/fixes and all 652 CommonMark/672 GFM protected example IDs preserved. Do not edit the baseline to make regressions disappear. |
| L11-G04 deterministic/config | Stable effective configuration, output order and suppression scope; complete error reporting for unknown/unsupported/duplicate/cyclic data; off mode remains off. |
| L11-G05 edits | Source/semantic preservation for the safe subset; stale/overlap/CRLF/scalar/invalid-byte cases; independent multi-file snapshot validation; deterministic skipped edits and convergence limits. |
| L11-G06 bounds/performance | Measure pure analysis separately from parse/index, fixes and workspace loading. Reuse shared passes; no per-finding reparse or quadratic all-line rescans. Respect existing parser budgets, including off mode. |
| L11-G07 platforms | Current/minimum Swift 6.2, Debug/Release and existing macOS/Linux lanes; declared Apple target builds and independent clients. Minimum-OS runtime/UI evidence remains scoped separately. |
| L11-G08 docs/release | Every descriptor has options/defaults, examples, exclusions, fix-safety and English/German messages; warnings-as-errors DocC and API check pass. Release identity/notes/archives match the exact accepted source; owner separately authorises tag/release. |

Retain fixtures, catalogue/reference identities and machine-readable outcomes in
existing Tests/Tools and `Docs/Validation` locations, with hashes and exact
commands. Do not import another project's implementation, translated source,
AI-paraphrased algorithm or foreign test bodies. Their published specifications,
rule documentation and program behaviour are references; develop our own code
and fixtures. Test-only reference tools are pinned under Tools and never become
library runtime dependencies.

Prepare these campaigns per packet; commands below describe the intended checks,
not new executed evidence:

```sh
swift test --filter LintCatalogTests
swift test --filter LintConfigurationTests
swift test --filter WhitespaceRuleTests
swift test --filter WorkspaceLintTests
swift test --filter LintFixPlannerTests
swift test --filter LintFixAllTests
swift test
swift test -c release
swift test --package-path Tools/SetzerTools
swift run --package-path Tools/SetzerTools setzer-tools build-docs
swift run --package-path Tools/SetzerTools setzer-tools check-api --graph-dir .build/documentation/symbolgraph
```

The named suites now exist; a zero-match filter is not evidence. These command
examples do not substitute for the per-packet execution records. Obtain existing required authorisation for
long test/benchmark campaigns before execution. Use existing Linux hosts/CI;
creating VMs/containers is not part of this plan. No new execution is implied by these command examples.

For the recommended single-document preset, initial Release acceptance ceilings
on the existing declared Mac benchmark host are **5 / 50 / 250 ms additional
analysis** at nominal 100 KB / 1 MB / 5 MB, excluding parse and loading. Freeze
inputs/runtime identity and establish the first measured baseline in A/J; these
are proposed acceptance limits, not existing results or portable promises.
The WP06/WP10 harness is `LintBenchmarks` in `Tools/`. It parses frozen
`mixed-v1` at nominal 100 KB / 1 MB / 5 MB once outside the clock and measures
`.off`, the three 1.0 rules through `NativeAnalyzer`, and `.recommended`.
All three use the same GFM profile, selected in WP10 before the first measured
baseline; the original WP06 unmeasured harness used CommonMark. Actual sizes
are 100,284 / 1,000,100 / 5,000,500 UTF-8 bytes. The corpus contains no front
matter or footnotes, so those two conditional members do not run. The repeated
headings/link text cause `.recommended` to reach its 10,000-finding cap at
5 MB; this is explicitly partial and cannot satisfy the full-document gate.
WP25d2 retains these nine mixed-v1 controls and adds three frozen complete
recommended/GFM candidates. There is still no markdownlint/all-rule timing mode;
compatibility acceptance does not add one automatically. List with
`swift package --package-path Tools benchmark list --target LintBenchmarks`;
measured runs follow the [performance measurement](../Development.md#performance-measurements)
rules and need owner authorisation. Owner decision, 4 December 2026: the first
measured baseline runs with WP10, when the `.recommended` preset exists; an
`.off`-only run would show little.
After building/listing, `swift run -c release --package-path Tools/SetzerTools
setzer-tools lint-benchmarks --tool Tools/.build/release/BenchmarkTool --binary
Tools/.build/release/LintBenchmarks --output /path/to/new-results --run` executes the authorized twelve cases through
the direct driver (nine controls plus three complete GFM candidates). It records source/binary/allocator hashes, environment,
configuration identities, actual sizes, preflight completeness and raw output.
Warmup is one iteration, with at most 10,000 iterations / five seconds per case.

WP10 measured medians on Apple M2 / 16 GB / macOS 27.0.1 / Swift 6.4.2 /
Xcode 27.2 (4 December 2026), pure analysis over GFM parses:

| Actual UTF-8 bytes | Off | Native legacy | Recommended | Recommended completeness |
| ---: | ---: | ---: | ---: | --- |
| 100,284 | below 1 μs display resolution | 0.332 ms | 4.608 ms | Complete, 547 findings |
| 1,000,100 | below 1 μs display resolution | 3.332 ms | 44.335 ms | Complete, 5,473 findings |
| 5,000,500 | below 1 μs display resolution | 17.809 ms | 115.147 ms | Partial, 10,000-finding cap |

The [optimized receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/BenchmarkData/lint-recommended-2026-12-04/optimized/receipt.json)
identifies committed source `55f20c5`, a clean tree, binaries/allocator/lockfile,
configuration, actual sizes, sample counts and unchanged hashes. The 100 KB /
1 MB medians fall under 5/50 ms; the partial 5 MB result cannot close the 250 ms
full-document gate. Off mode has real samples and zero allocation requests;
its displayed zero median is a resolution limit, not a claim of zero time.
No own build/test workload ran during timing; the desktop host was not dedicated
and active desktop/system background processes were observed. These results are
scoped evidence, not portable latency promises.

The [initial measured series](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/BenchmarkData/lint-recommended-2026-12-04/initial/receipt.json)
at `9f8b461` records 7.541 / 75.497 / 172.098 ms for recommended analysis
(last case partial), exceeding the first two ceilings. Both earlier driver
attempts are retained: a tagged-name filter produced no samples, and the next
attempt rejected a real off-mode median rounded to zero. Neither is counted as
a successful series. The [sampling profile](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/BenchmarkData/lint-recommended-2026-12-04/profile/gmsetzer-wp10-profile.sample)
is diagnostic evidence only; its instrumented run is not an acceptance timing.
Measure full compatibility/all-rule workloads separately within the existing
all-services **10 / 200 / 1000 ms** goal. A conflict with an established parser/
service budget requires review; never silently enlarge a gate. Workspace
measurements use fixed 1,000/10,000-document fixtures, include dependency-graph
construction and report peak resident memory; repeated changes may reuse
host-supplied immutable indexes, with full-invalidation equivalence checks.


#### Frozen reference ledger (planning baseline)

Captured on 4 December 2026 from first-party documentation/package metadata.
These rows assign work and define comparison inputs; they do not report passes.
Reference IDs are not GMSetzer implementation code. Every option/default, native
ID, positive/negative fixture and reference result is filled into the executable
coverage ledger by L11-A/B and updated with its owning packet. Compatibility is
only claimed after those checks. All seven input lists are exhaustive at their
pinned revisions; overlaps do not inflate the native rule count.

| Reference | Frozen source | Entries | Authoritative catalogue |
| --- | --- | ---: | --- |
| markdownlint | `92992da11c2da77f8c4261378563098f3dc77f80` | 53 | [documentation](https://github.com/DavidAnson/markdownlint/blob/92992da11c2da77f8c4261378563098f3dc77f80/doc/Rules.md) |
| remark-lint (maintained packages) | `ce81d46b649884aae040562c670c588dd32d706d` | 80 | [documentation](https://github.com/remarkjs/remark-lint/blob/ce81d46b649884aae040562c670c588dd32d706d/readme.md) |
| mdsmith | `28af6a912eaa37361e3a6419363d43400498b9d7` | 74 | [documentation](https://github.com/jeduden/mdsmith/tree/28af6a912eaa37361e3a6419363d43400498b9d7/internal/rules) |
| rumdl | `7b3d918b5a746ed1ac12003bcc39a2eb09601de9` | 91 | [documentation](https://github.com/rvben/rumdl/blob/7b3d918b5a746ed1ac12003bcc39a2eb09601de9/rules.json) |
| obsidian-linter (documented rules) | `4a73414626c3c8bd66329d4f507b724e9a436855` | 68 | [documentation](https://github.com/platers/obsidian-linter/tree/4a73414626c3c8bd66329d4f507b724e9a436855/docs/docs/settings) |
| mado (documented matrix entries) | `fa8fca7837f235efe5ed1472b237c8f56d72c2b0` | 38 | [documentation](https://github.com/akiomik/mado/blob/fa8fca7837f235efe5ed1472b237c8f56d72c2b0/README.md) |
| gomarklint | `250fbe1aace625f5c53f27eff3aabd1b2d0e04a0` | 23 | [documentation](https://github.com/shinagawa-web/gomarklint/blob/250fbe1aace625f5c53f27eff3aabd1b2d0e04a0/docs/content/docs/rules.md) |

The [discovery comparison](https://mdsmith.dev/background/markdown-linters/)
also names formatters, prose frameworks and application products. Prettier,
Panache, textlint's arbitrary npm plugins, Hugo, mdbase and Obsidian application
behaviour are not blanket compatibility targets. Their overlapping Markdown
checks fit the families above; complete execution engines/new grammars need
separate scope. Vale is explicitly excluded by the owner.

`native` means independently implemented analysis of supported syntax/data;
`host-input` means the same API can check supplied facts but performs no effects.
The foreign-syntax and execution boundaries remain visible and are never counted
as complete native parity. Legacy MD002/MD006 requests from mado need separately
named compatibility rules/fixtures; do not silently alias them to newer defaults.

The machine-readable [reference ledger](../Validation/L11/reference-ledger.json)
is the single source for all 427 entries (WP01). Each entry records its packet,
boundary class, the planned `gmsetzer.lint.<name>` rules it maps to, its
equivalence status and a rationale where needed; the ledger also lists every
planned rule with its owning packet. Check it with:

```sh
swift run --package-path Tools/SetzerTools setzer-tools lint-ledger --summary
```

The check rejects unclassified or duplicate entries, unknown or malformed rule
IDs, boundary classes that claim rules, native entries outside their rule's
packet, unreferenced rules not marked as GMSetzer-only, and reference counts
that differ from the table above. On 4 December 2026 the seven catalogues were
compared with their pinned upstream revisions: every list matches exactly. The
[comparison receipt](https://github.com/kerker00/GMSetzer/blob/f8f44e492940a114744400166130ff2c3b3c6700/Docs/Validation/L11/reference-catalogues.json) records each
downloaded file's URL, size and SHA-256; repeat it with
`swift run --package-path Tools/SetzerTools setzer-tools reference-catalogues --fetch <empty-directory>`
(needs network access).

**WP01 result (planning data, no executed equivalence):** the 427 entries map to
**168 planned native rules** (B 1, C 38, D 30, E 14, F 38, G 31, H 16).
`gmsetzer.lint.frontmatter-duplicate-key` is GMSetzer-only. Entry classes:
378 `native`, 30 `host-input`, 16 `unsupported-syntax` (directive, MDX/JSX,
Quarto, Slidev, Dataview fields, Obsidian inline tags), 2 `host-product`
(mdsmith git hooks and build-recipe safety) and 1 `excluded` (the obsidian-linter
paste page's "Limitations" section, which is not a rule). No entry is `alias`
yet: an alias is assigned only after its mapping is validated. Every mapped
entry starts as `unverified`. WP24 verifies all 53 markdownlint references
against the explicitly named `markdownlint-0.42.2` profile. The ledger retains
prior native-profile classifications separately as `nativeProfileEquivalence`;
old differences are not rewritten as native equivalence. The six other tools'
option/default profiles are explicit native-profile boundaries, with their raw
executed observations retained independently from compatibility claims.

Classification moved 24 entries to another packet so that one rule has one
owner; each keeps its former packet as `plannedPacket`. Examples: all
emphasis-as-heading entries join C with MD036; checkbox rules join D with task
lists; rumdl MD087 (unused disable comments) joins B with inline directives;
paste-time rules are host-supplied fragments in I; Quarto, Slidev, Dataview
and Obsidian-tag entries are foreign syntax in E; MD057 and MD073/MD074 join
the workspace and generated-region work in H.

Owner decisions, 4 December 2026: WP11 is split into WP11a (core whitespace and
lines) and WP11b (text hygiene); `flavor-compatibility` moves from C to E with
WP16 (now C 37, E 15; 25 moved entries); the markdownlint alias acceptance is a
separate package WP09a after WP11b and before WP09. Fix parity stays a separate
evidence dimension and does not block executable aliases.

<a id="12--tools-for-ai-agents-and-automation"></a>

### 1.2 — portable document services

**Status:** published as 1.2.0; four-package scope approved by the owner on
22 December 2026 after publishing 1.1.0. All WP12 APIs are merged via PR #96
(`0cf761e`), with implementation/platform qualification recorded above. Release
1.2.0 is now published; see [contracts](../DocumentServices.md) and the
[release record](../Validation/Release/1.2.0.md).
The [detailed plan](../Plans/release-1.2-document-services.md) defines delivery order,
architecture, per-package acceptance and the integrated release gate.

| Order | Package | Library deliverable |
| --- | --- | --- |
| 1 | WP12.1 — sections and shared contracts | Public section relationships, heading/body ownership and exact original-source selections; shared result/provenance/limit conventions |
| 2 | WP12.2 — text projections and metrics | Policy-defined text with original-source mapping and public document/section/subtree metrics, reusing reviewed internal lint services |
| 3 | WP12.3 — traversal and typed queries | Source-ordered traversal, subtree control and typed block/link/image/task/table results suitable for consumer-defined structured output |
| 4 | WP12.4 — protected source partitions | Deterministic complete byte partitions, protected block boundaries and explicit oversized/unsupported cases |

**Common contract:** immutable document ownership, exact original byte ranges
and ordered segments, explicit generated text, completeness/limits/cancellation,
additive 1.x APIs, no Foundation/runtime dependencies and macOS/Linux acceptance.
Preserve existing lint/HTML/fix semantics and every protected specification ID.
Do not publish private lint caches or freeze internal AST storage as an output
format. Existing internal metrics/section facts are implementation inputs, not
an automatically valid extraction API.

**GMSetzerCLI and other adapters own:** selectors and snapshot-scoped output IDs;
JSON/JSONL envelopes/schema versions and SARIF; tokenizer/model integration,
context ranking/packing, agent presets and MCP; configuration discovery,
filesystem/process/terminal access and exit codes. The library supplies typed
Markdown facts and source provenance. CLI milestones and versions remain
independent, and shipping consumers adopt tested tagged library releases.

**Done when:** all four packages and public examples are accepted; source
partitions reassemble every original byte exactly once; protected blocks are
never silently cut; limits do not masquerade as complete results; six DocC
catalogs, the frozen/source-compatible API guards, protected corpora,
macOS/Linux Debug/Release, independent consumers and declared Apple-target
builds pass for the exact release source. Release publication needs separate
owner approval. No sibling consumer checkout is needed to build or test.

**Follow-up:** 1.3 delivered public Markdown writing and HTML input; see the
[detailed plan](../Plans/release-1.3-markdown-writer.md). The agreed 1.4 scope is
subtree output and writing existing extensions; new syntax and general
transformations remain later work. Source-splice editing still
needs an independent reparse/stale-source contract. Streaming/incremental parsing
and parallel-lint production integration are not part of 1.2. Apple UI/model-provider
integrations remain in consumers.

### 1.3 — public Markdown writer and HTML input

**Status:** WP13.1–3 merged via PR #99 (`d285409`) after integrated
qualification and published as 1.3.0. See the [release record](../Validation/Release/1.3.0.md). This supersedes the former 1.3 syntax / 1.4
writer ordering and the unscheduled HTML-input proposal of 20 December.
The [detailed plan](../Plans/release-1.3-markdown-writer.md) defines delivery packages,
semantic acceptance and the import boundary for future scanned documents.

**Goal:** expose a public, consumer-neutral writer that emits normalized
CommonMark/GFM from a validated document tree. Deliver it first, then a bounded
HTML reader using the same tree-to-Markdown path. HTML conversion takes priority
over additional authoring syntax.

| Order | Package | Library deliverable |
| --- | --- | --- |
| 1 | WP13.1 — writer and semantic contract | Public AST-to-Markdown API, explicit CommonMark/GFM profile, generated-tree ownership, structured conversion reports and strict/best-effort modes |
| 2 | WP13.2 — formatting options | Deterministic indentation, list markers/numbering, fences and safe line-wrapping policy |
| 3 | WP13.3 — HTML input | Bounded document/fragment reader, caller-controlled link/image destinations and explicit conversion losses |
| Optional | WP13.4 — subtree Markdown output | Self-contained section/subtree output with reference dependencies; defer to 1.4 if not independently accepted |
| Gate | WP13.R — integrated acceptance | Semantic round trips, normalization stability, public consumers, API/DocC/spec/platform qualification |

**GMSetzerCLI and other adapters own:** files, stdin/stdout, `mdsetzer format`,
Markdown output selection, `--check`, preview/diff and controlled overwriting.
The library owns serialization and semantic correctness. CLI versions remain
independent and adopt a tested published writer tag.

**Done when:** parse/write/parse preserves the declared semantic model for
CommonMark and GFM, formatting is stable on repetition, supported HTML converts
through the public writer and unsupported content cannot silently appear
successful. New APIs remain additive, portable and runtime-dependency-free.
A normalizing writer does not preserve original spelling or whitespace.
Structured conversion reports, a strict default with explicit best-effort
opt-in, HTML fragments and caller-controlled link/image handling are required
scope. Optional subtree output must not delay the required release packages.

<a id="html-input--planned-for-13"></a>

<a id="html-input--13-feature-branch"></a>

### HTML input — 1.3 (merged)

**Goal:** read HTML into a validated document tree, then use the public 1.3
writer for Markdown. Typical inputs are pasted rich text, clipped web pages,
HTML files and HTML that GMSetzer itself rendered. WP13.3 follows writer
acceptance; arbitrary CSS/browser layout fidelity is outside its contract.

- Cover a declared subset of headings, paragraphs, emphasis, links, images,
  lists, block quotes, code and GFM tables. Extensions need explicit coverage.
- Define text fallback, omission or refusal for unsupported elements, with
  conversion diagnostics; scripts, styles and event attributes are discarded.
  Apply the existing safe URL policy before emitting Markdown destinations.
- Keep parsing bounded for malformed or hostile inputs, without network/resource
  loading, Foundation or runtime dependencies; reuse generated entity data.
- Keep HTML input provenance separate from generated Markdown coordinates.
- Accept full documents and fragments through explicit input modes, including
  standalone paragraphs, lists, tables and mixed block/inline content.
- Provide an optional caller base URL and a pure link/image destination mapper;
  validate destinations before and after mapping, without fetching resources.
- Reuse public structured conversion reports and strict/best-effort modes.
  Strict mode refuses semantic loss; best effort reports every simplification
  or omission. Limited reports/results must not appear complete.

**Done when:** render/read/render and HTML/read/write/parse tests preserve the
specified subset; malformed inputs terminate within budgets and conversion
losses are visible. Strict mode accepts the declared lossless subset; foreign
HTML outside that subset needs explicit best-effort handling or refusal. See
[WP13.3](../Plans/release-1.3-markdown-writer.md#wp133--html-input).

### Future scanned documents — shared writer, separate import adapters

Scans and image/PDF documents can use the same validated-tree-to-Markdown path
after OCR and layout recognition. OCR engines, PDF/image decoding, model/provider
integration, files and resource loading belong in adapters, outside the portable
core and outside 1.3. A later import design must retain page/region provenance,
recognition uncertainty, reading order and explicit unsupported-layout handling.
The 1.3 writer must accept validated generated trees without requiring invented
Markdown source ranges. This prepares reuse without promising an OCR feature.

### 1.4 — self-contained Markdown output and existing extensions

**Owner-agreed focus, 23 December 2026:** finish the deferred WP13.4 subtree/
section writer and writing coverage for existing front matter, footnotes, math,
alerts and callouts. The [1.4 delivery plan](../Plans/release-1.4-writer-completeness.md)
defines four work packages, selection/dependency rules, matching reparse grammar,
strict/refusal behavior and release gates. Implementation merged through [PR #101](https://github.com/kerker00/GMSetzer/pull/101)
as `8d66c13` and is published as 1.4.0. Exact-main qualification, targeted tagged
recovery and publication are recorded in the [release record](../Validation/Release/1.4.0.md).

**Done when:** selected output is self-contained, resolves necessary reference/
footnote dependencies deterministically and preserves its decoded meaning after
reparse. Existing opt-in extension output has explicit configuration, collision/
nesting rules and verified payload semantics. Source-free trees, bounds and
cancellation remain supported; no stale or invented source coordinates escape.
CommonMark/GFM defaults and 1.x source compatibility remain protected.

New syntax and general transformations move to later independently scoped work:
wikilinks, heading IDs/classes, definition lists, highlight, superscript/subscript,
spoiler/inserted spans, smart punctuation and emoji. Source-splice editing still
requires its own invalidation contract. OCR/scan/PDF engines remain later adapters.
