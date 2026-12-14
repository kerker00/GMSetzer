# ``SetzerAnalysis``

Analyze an existing Markdown snapshot using explicit native rules.

## Overview

No rule is enabled by default. `NativeAnalyzer` supplies the three stable
1.0 rules for heading-level jumps, duplicate headings and trailing whitespace.
The additive `LintAnalyzer` catalogue is in development for 1.1 and also
supports typed metadata, compiled native document schemas, structure checks,
literal terminology rules and deterministic text metrics.
`LintWorkspaceAnalyzer` jointly checks supplied parses, resource facts, explicit
link receipts and navigation entries without filesystem or network access.
The remaining heading and generated-content checks complete all planned native
rule IDs, with explicit include ranges and supplied build-output snapshots.
`LintFixPlanner` combines selected fixes into bounded, complete-snapshot plans
with explicit conflicts and policy skips. Final 1.1 acceptance remains open.
Callers choose rule subsets and source-scoped suppressions. Findings and
suggested fixes retain byte locations and original-byte preconditions, without
UI, file I/O, implicit parsing or source mutation.

Workspace reports expose coded, localisable issues through
``WorkspaceLintReport/codedIssues``; ``LintWorkspaceError`` exposes its code and
message. ``LintMessages`` supplies English/German text. Legacy report `issues`
and error `detail` strings retain each message's exact English default text.
``LintSkippedRule/message`` adds the same explicit language lookup for rule
skips, retaining the legacy detail and preserving structured arguments through
cached workspace failures. Typed metadata skips reuse their original messages.

`NativeAnalysisMessages` supports explicit English/German lookup. Unknown
language tags, keys or invalid arguments retain a message's default text.
Applications can use the stable key/argument catalogue for other translations.

## Topics

### Workspace analysis (in development for 1.1)
- ``LintWorkspaceAnalyzer``
- ``LintWorkspaceSnapshot``
- ``LintWorkspaceDocument``
- ``WorkspaceLintReport``
- ``LintWorkspaceIssue``
- ``LintWorkspaceIssueCode``
- ``LintWorkspaceError``
- ``LintWorkspaceErrorCode``
- ``LintWorkspaceFinding``
- ``LintResourceFact``
- ``LintLinkReceipt``
- ``LintSlugPolicy``
- ``LintNavigationEntry``
- ``LintDependencyEdge``
- ``LintGeneratedRegion``
- ``LintGeneratedRegionKind``
- ``LintSnapshotIdentity``

### Native rules
- ``NativeAnalyzer``
- ``NativeRule``
- ``NativeAnalysisConfiguration``
- ``NativeSuppression``
- ``NativeAnalysisError``
- ``NativeAnalysisMessages``

### GMSetzer Lint catalogue (in development for 1.1)
- ``LintRuleCatalog``
- ``LintRuleID``
- ``LintRuleDescriptor``
- ``LintCategory``
- ``LintRuleScope``
- ``LintFixCapability``
- ``LintContextRequirement``
- ``LintOptionDescriptor``
- ``LintOptionKind``
- ``LintOptionControl``
- ``LintRuleAvailability``
- ``LintValue``
- ``LintObject``
- ``LintForeignRuleReference``
- ``LintEquivalence``
- ``LintParity``
- ``LintImportProfile``
- ``LintSelectorResolution``
- ``LintSelectorStatus``

### GMSetzer Lint analysis (in development for 1.1)
- ``LintAnalyzer``
- ``LintReport``
- ``LintFinding``
- ``LintCompleteness``
- ``LintSkippedRule``
- ``LintSkipReason``
- ``LintRunControl``
- ``LintDirectiveIssue``
- ``LintDirectiveIssueCode``
- ``LintContext``
- ``LintDocumentKey``
- ``LintTokenizer``
- ``LintFixDescriptor``
- ``LintFixSafety``
- ``LintFixConsent``
- ``LintMessages``

### GMSetzer Lint configuration (in development for 1.1)
- ``LintConfigurationReader``
- ``LintConfigurationSource``
- ``LintConfigurationFormat``
- ``LintConfigurationReadResult``
- ``LintConfigurationCompiler``
- ``LintConfigurationLayer``
- ``LintRuleAssignment``
- ``LintRuleSetting``
- ``LintPathOverride``
- ``LintPreset``
- ``LintDirectivePolicy``
- ``LintConfigurationLimits``
- ``LintConfigurationResult``
- ``LintConfigurationIssue``
- ``LintConfigurationIssueCode``
- ``LintConfiguration``
- ``LintEffectiveRule``
- ``LintSettingOrigin``
- ``LintFixOffer``
- ``LintConfigurationWriter``
- ``LintConfigurationWriteResult``
- ``LintRuleDifference``
- ``LintResetTarget``

### Native metadata and schemas (in development for 1.1)
- ``LintMetadataReader``
- ``LintMetadataReadResult``
- ``LintMetadata``
- ``LintMetadataValue``
- ``LintMetadataNode``
- ``LintMetadataMember``
- ``LintMetadataStyle``
- ``LintDataLimits``
- ``LintDataIssue``
- ``LintDataIssueCode``
- ``LintSchema``
- ``LintSchemaValidationProfile``
- ``LintSchemaReadResult``
- ``LintSchemaValidationResult``

### Batch fix planning (in development for 1.1)
- ``LintFixPlanner``
- ``LintFixPolicy``
- ``LintFixSelection``
- ``LintFixPlan``
- ``LintFixTarget``
- ``LintFixConflict``
- ``LintSkippedFix``
- ``LintFixSkipReason``
- ``LintFixPlanError``
- ``LintFixPlanErrorCode``
