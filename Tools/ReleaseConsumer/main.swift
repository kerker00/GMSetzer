import GMSetzer
import SetzerSyntax
import SetzerParser
import SetzerExtensions
import SetzerHTML
import SetzerAnalysis
import SetzerMarkdown
import SetzerExtensionsHTML

// Own WP25c public-API consumer, extended with WP12 read services. Preconditions stay active in Release.
precondition(CommandLine.arguments.count == 2)
precondition(GMSetzerVersion.current == CommandLine.arguments[1])
let parser = SetzerParser.MarkdownParser(collectSyntaxDetails: true)
let document = parser.parse("# Client 😀\n\n[Guide](guide.md)\n")
precondition(document.source == Array("# Client 😀\n\n[Guide](guide.md)\n".utf8))
precondition(document.tokens?.isEmpty == false)
precondition(SetzerSyntax.DocumentIndex(document).outline().count == 1)
precondition(SetzerSyntax.SourceIndex(document).utf16Count == "# Client 😀\n\n[Guide](guide.md)\n".utf16.count)
let html = SetzerHTML.HTMLRenderer().render(document)
precondition(html.contains("<h1>Client 😀</h1>"))
let convenience = try GMSetzer.MarkdownHTML.render("# Client\n")
precondition(convenience == "<h1>Client</h1>\n")
print("PASS parser, source coordinates, tokens, HTML and umbrella facade")

let normalized = SetzerMarkdown.MarkdownWriter().write(document)
precondition(normalized.status == .complete && normalized.markdown != nil)
var generated = SetzerMarkdown.GeneratedDocumentBuilder()
let generatedParagraph = try generated.append(.paragraph)
try generated.append(.text("Imported"), to: generatedParagraph)
let generatedDocument = try generated.build()
precondition(MarkdownWriter().write(generatedDocument).markdown == "Imported\n")
let imported = SetzerMarkdown.HTMLReader(baseURL: "https://example.test/a/")
    .markdown("<p><a href='../guide'>Guide</a></p>")
precondition(imported.status == .complete && imported.markdown?.contains("https://example.test/guide") == true)
precondition(HTMLReader().markdown("<script>unsafe()</script>").status == .refused)
print("PASS public Markdown writer, generated trees, HTML fragments and conversion modes")

let metadataProfile = Profile(name: "consumer-metadata", extensions: [ExtensionConfiguration("frontmatter")])
let metadataParser = try MarkdownParser(profile: metadataProfile,
    extensions: [SetzerExtensions.FrontMatter.implementation]).validated()
let metadataDocument = metadataParser.parse("---\ntitle: Client\n---\n\n# Client\n")
let metadata = LintMetadataReader.read(metadataDocument)
precondition(metadata.isPresent && metadata.issues.isEmpty)
precondition(metadata.metadata?.root.member(named: "title")?.node.value == .string("Client"))
print("PASS optional extension and typed metadata")

let catalog = SetzerAnalysis.LintRuleCatalog.builtIn
precondition(catalog.descriptors.count == 171)
precondition(catalog.descriptors.filter { !$0.id.isLegacy }.count == 168)
let layer = LintConfigurationLayer(origin: "independent-consumer", assignments: [
    .init(selector: LintRuleID.trailingSpaces.rawValue, setting: .init(enabled: true))
])
let compiled = LintConfigurationCompiler.compile([layer])
precondition(compiled.issues.isEmpty)
let configuration = compiled.configuration
let key = LintDocumentKey(path: "client.md")!
var context = LintContext()
context.key = key
let source = Array("Client   \n".utf8)
let report = try LintAnalyzer.analyze(parser.parse(bytes: source), context: context,
    configuration: configuration)
precondition(report.completeness == .complete && report.findings.count == 1)
precondition(report.findings[0].rule == .trailingSpaces && !report.findings[0].fixes.isEmpty)
let german = LintMessages.text(for: report.findings[0].diagnostic.message, languageTag: "de")
precondition(!german.isEmpty)
print("PASS 168 native rules plus three legacy rules, native analysis and localization")

let written = LintConfigurationWriter.write(layer)
let nativeRead = LintConfigurationReader.read(.init(origin: "roundtrip", bytes: written.bytes!))
precondition(nativeRead.issues.isEmpty && nativeRead.layer != nil)
let reread = LintConfigurationCompiler.compile([nativeRead.layer!])
precondition(reread.issues.isEmpty && reread.configuration.identity == configuration.identity)
let foreignRead = LintConfigurationReader.read(.init(origin: ".markdownlint.json",
    bytes: Array("{\"default\":false,\"MD010\":true}".utf8), profile: .markdownlint))
precondition(foreignRead.issues.isEmpty && foreignRead.layer != nil)
let foreign = LintConfigurationCompiler.compile([foreignRead.layer!])
precondition(foreign.issues.isEmpty)
let effective = foreign.configuration.effectiveRules(for: nil)
precondition(effective.count == 1 && effective[0].profile == .markdownlint)
let foreignReport = try MarkdownLint.lint(bytes: Array("A\tB\n".utf8), configuration: foreign.configuration)
precondition(foreignReport.completeness == .complete && foreignReport.findings.count == 1)
let foreignPreset = LintConfigurationCompiler.compile([.init(origin: "foreign", preset: .markdownlint)])
precondition(foreignPreset.issues.isEmpty)
precondition(foreignPreset.configuration.effectiveRules(for: nil).count == 53)
print("PASS native configuration serialization, markdownlint import and 53-rule profile")

let selection = LintFixSelection(document: key, snapshot: LintSnapshotIdentity(source),
    finding: report.findings[0], fixIndex: 0)
let plan = LintFixPlanner.plan([selection])
precondition(plan.isApplicable)
let fixed = try plan.applying(to: [key: source])
precondition(fixed[key] == Array("Client\n".utf8))
do {
    _ = try plan.applying(to: [key: Array("Changed\n".utf8)])
    preconditionFailure("Stale source was accepted")
} catch let error as LintFixPlanError {
    precondition(error.code == .staleSnapshot)
}
print("PASS explicit fix plan and stale-snapshot rejection")

let result = try GMSetzer.MarkdownLint.fixAll(bytes: source, context: context,
    configuration: configuration)
precondition(result.source == Array("Client\n".utf8))
precondition(result.stopReason == .converged && result.rounds == 1 && result.issue == nil)
precondition(result.report?.source == result.source && result.findings.isEmpty)
let deferred = try MarkdownLint.fixAll(bytes: source, context: context,
    configuration: configuration, conflictPolicy: .deferConflicting)
precondition(deferred.source == result.source && deferred.stopReason == .converged)
precondition(deferred.history[0].deferredFixes == 0)
print("PASS default and explicit conflict-policy fix-all entry points")

let workspaceConfig = LintConfigurationCompiler.compile([.init(origin: "workspace", assignments: [
    .init(selector: LintRuleID.crossFileLinks.rawValue, setting: .init(enabled: true))
])])
precondition(workspaceConfig.issues.isEmpty)
let index = LintWorkspaceDocument(key: LintDocumentKey(path: "index.md")!,
    document: parser.parse("[Destination](docs/destination.md#destination)\n"))
let destination = LintWorkspaceDocument(key: LintDocumentKey(path: "docs/destination.md")!,
    document: parser.parse("# Destination\n"))
let workspace = try LintWorkspaceAnalyzer.analyze(.init(documents: [index, destination],
    isComplete: true), configuration: workspaceConfig.configuration)
precondition(workspace.completeness == .complete && workspace.crossDocumentFindings.isEmpty)
precondition(workspace.documents.count == 2 && !workspace.dependencies.isEmpty)
let missing = try LintWorkspaceAnalyzer.analyze(.init(documents: [index], isComplete: true),
    configuration: workspaceConfig.configuration)
precondition(missing.crossDocumentFindings.count == 1)
print("PASS workspace dependency and missing-target analysis")

// WP12 read-only services exercise only public symbols in an independent package.
let serviceDocument = MarkdownParser(profile: .gfm).parse("# Services\n\n[x](/target)\n\n- [x] done\n\n| a |\n| - |\n| b |\n")
let services = DocumentServices(serviceDocument)
let sectionReport = services.sections()
precondition(sectionReport.isComplete && sectionReport.value?.sections.count == 1)
let sectionSource = services.source(of: sectionReport.value!.sections[0], includeHeading: false)
precondition(sectionSource.isComplete)
let projection = services.text(in: sectionSource.value!, policy: .prose)
precondition(projection.isComplete)
let publicMetrics = DocumentMetrics.measure(projection.value!)
precondition(publicMetrics.isComplete && publicMetrics.value!.words >= 3)
precondition(services.links().value?.first?.destination == "/target")
precondition(services.tasks().value?.first?.isChecked == true)
precondition(services.tables().value?.first?.rows.count == 2)
let partitions = services.partitions(maximumBytes: 16)
precondition(partitions.isComplete)
let reassembled = partitions.value!.flatMap { services.bytes(in: $0.source).value! }
precondition(reassembled == serviceDocument.source)
var entered = 0
let walked = services.walk { event in if event.isEntering { entered += 1 }; return .descend }
precondition(walked.isComplete && entered > 1)
precondition(DocumentServices(serviceDocument).bytes(in: services.wholeSource).status == .invalidSelection)
print("PASS public sections, projections/metrics, typed queries, traversal and exact source partitions")

// WP14 selection uses only handles owned by one public services view.
let selectedWriter = MarkdownWriter(options: .init(flavor: .gfm))
let selectedSection = sectionReport.value!.sections[0]
let selectedOutput = selectedWriter.write(services, section: selectedSection, includeHeading: false)
precondition(selectedOutput.status == .complete && selectedOutput.markdown?.contains("# Services") == false)
precondition(selectedWriter.write(services, subtree: services.root).markdown == selectedWriter.write(serviceDocument).markdown)
precondition(selectedWriter.write(services, sectionStartingAt: selectedSection.heading).status == .complete)
precondition(selectedWriter.write(DocumentServices(serviceDocument), subtree: services.root).status == .refused)
print("PASS owned subtree/section Markdown and foreign-selection rejection")

let conversionRegistry = [FrontMatter.implementation, Footnotes.implementation,
    Math.implementation, Alert.implementation, Callout.implementation]
let conversionParser = try MarkdownParser(profile: Profile(name: "consumer-writer",
    extensions: conversionRegistry.map { .init($0.identifier) }), extensions: conversionRegistry).validated()
let conversionDocument = conversionParser.parse("---\ntitle: Writer\n---\n\n# Chosen\n\n$x$ and note[^a].\n\n# Other\n\n[^a]: A[^b]\n\n[^b]: B[^a]\n")
let conversionServices = DocumentServices(conversionDocument)
let conversionSection = conversionServices.sections().value!.sections[0]
let extensionWriter = MarkdownWriter(options: .init(extensions: .all))
let extensionOutput = extensionWriter.write(conversionServices, section: conversionSection)
precondition(extensionOutput.status == .complete && extensionOutput.markdown != nil)
precondition(!extensionOutput.markdown!.contains("title: Writer"))
precondition(Footnotes.Index(conversionParser.parse(extensionOutput.markdown!)).notes.count == 2)
precondition(extensionWriter.write(conversionParser.parse(extensionOutput.markdown!)).markdown == extensionOutput.markdown)
var metadataBuilder = GeneratedDocumentBuilder()
try metadataBuilder.appendFrontMatter(format: .yaml, content: "title: Generated\n")
let generatedMetadata = try metadataBuilder.build()
precondition(extensionWriter.write(generatedMetadata).markdown == "---\ntitle: Generated\n---\n")
precondition(extensionWriter.write(conversionParser.parse("> [!NOTE]\n> Alert\n\n> [!custom]- Title\n> Callout\n")).status == .complete)
precondition(extensionWriter.write(conversionParser.parse("[\\^a](/target)\n\n[^a]: Note\n")).status == .complete)
precondition(extensionWriter.write(conversionParser.parse("&#36;$x$&#36;\n")).status == .complete)
print("PASS existing-extension Markdown, cyclic footnote closure and source-free metadata")

// WP15 adoption: import HTML, transform headings/resources, then append existing content.
// This client uses no package internals and owns serialization/I/O decisions.
let transformer = DocumentTransformer()
let importedTransform = HTMLReader().read("<h1>Import</h1><p><a href='/guide'>Guide</a></p>")
precondition(importedTransform.status == .complete)
let importedView = DocumentServices(importedTransform.document!)
let headingPreparation = transformer.prepare(importedView, headings: .shift(by: 1))
precondition(headingPreparation.value?.headingEdits.map(\.level) == [2])
let headingOutput = transformer.execute(headingPreparation.value!, on: importedView).value!
precondition(headingOutput.document.source.isEmpty && headingOutput.document.tokens == nil)
precondition(headingOutput.origins.count == headingOutput.document.nodes.count)
precondition(transformer.execute(headingPreparation.value!, on: DocumentServices(importedTransform.document!)).status == .refused)
print("PASS source-free heading plans, original ownership and explicit provenance")

let destinationPreparation = transformer.prepare(headingOutput.services, destinations: { context in
    precondition(context.kind == .link && context.destination == "/guide")
    return .replace("https://example.test/guide")
})
precondition(destinationPreparation.value?.destinationEdits.count == 1)
let destinationOutput = transformer.execute(destinationPreparation.value!, on: headingOutput.services).value!
let destinationMarkdown = MarkdownWriter().write(destinationOutput.document).markdown!
precondition(DocumentServices(parser.parse(destinationMarkdown)).links().value?.first?.destination == "https://example.test/guide")
precondition(transformer.mapDestinations(importedView) { _ in .replace("javascript:x") }.status == .refused)
print("PASS decoded typed destination mapping and replacement URI admission")

let combinedImport = transformer.combine([.init(services), .init(destinationOutput.services)],
    options: .init(renderingPolicy: []))
precondition(combinedImport.status == .complete)
let combinedImportMarkdown = selectedWriter.write(combinedImport.value!.document).markdown!
precondition(combinedImportMarkdown.contains("# Services") && combinedImportMarkdown.contains("## Import"))
precondition(combinedImport.value!.origins.count == combinedImport.value!.document.nodes.count - 1)
precondition(combinedImport.value!.sourceRoots == [services.root, destinationOutput.services.root])
let combinationPreparation = transformer.prepareCombination([
    .init(conversionServices, scope: .section(startingAt: conversionSection.heading)),
    .init(conversionServices, scope: .section(startingAt: conversionSection.heading))
])
precondition(combinationPreparation.value?.footnoteRenames.map(\.replacement) == ["gms-2-1", "gms-2-2"])
let combinedNotes = transformer.execute(combinationPreparation.value!, on: [conversionServices, conversionServices]).value!
precondition(Footnotes.Index(combinedNotes.document).notes.count == 4)
let combinedMarkdown = extensionWriter.write(combinedNotes.document).markdown!
precondition(extensionWriter.write(conversionParser.parse(combinedMarkdown)).markdown == combinedMarkdown)
precondition(Footnotes.Index(conversionParser.parse(combinedMarkdown)).notes.count == 4)
precondition(transformer.combine([.init(conversionServices), .init(conversionServices)]).status == .refused)
let chosenMetadata = transformer.combine([.init(conversionServices), .init(conversionServices)], options: .init(metadata: .select(input: 1)))
precondition(chosenMetadata.status == .complete)
precondition(extensionWriter.write(chosenMetadata.value!.document).markdown!.hasPrefix("---\ntitle: Writer\n---\n"))
print("PASS ordered import combination, cyclic footnote reconciliation and metadata selection")

let standaloneHTML = SetzerExtensionsHTML.FootnotesHTMLRenderer(
    renderer: SetzerExtensionsHTML.AdmonitionHTML.renderer()).render(conversionDocument)
precondition(standaloneHTML.contains("data-footnotes"))
let combinedHTML = SetzerExtensionsHTML.FootnotesHTMLRenderer().render(combinedNotes.document)
precondition(GMSetzer.FootnotesHTMLRenderer().render(combinedNotes.document) == combinedHTML)
for note in Footnotes.Index(combinedNotes.document).notes {
    for occurrence in 1...note.references.count {
        let id = "fn-ref-\(note.number)-\(occurrence)"
        precondition(combinedHTML.contains("href=\"#fn-note-\(note.number)\" id=\"\(id)\" data-footnote-ref=\"\">\(note.number)</a>"))
        precondition(combinedHTML.contains("href=\"#\(id)\" data-footnote-backref"))
    }
}
for plan in [try GMSetzer.FootnotesHTMLRenderer().prepare(combinedNotes.document),
             try SetzerExtensionsHTML.FootnotesHTMLRenderer().prepare(combinedNotes.document)] {
    let groupedHTML = try plan.groups.map { try plan.renderGroup(at: $0.ordinal) }.joined()
    precondition(groupedHTML == combinedHTML)
}
print("PASS standalone native-extension HTML presentation")

// 1.6 adoption uses only public APIs and independently chosen byte fixtures.
let editorReferences = parser.parse("[Guide][Key]\n\n[KEY]: old.md\n")
let editorReferenceFacts = DocumentServices(editorReferences).references()
precondition(editorReferenceFacts.status == .complete && editorReferenceFacts.value?.count == 2)
precondition(editorReferenceFacts.value!.allSatisfy { $0.key == Array("key".utf8) && !$0.labelRanges.isEmpty })
let editorAnchors = try LintDocumentAnchors.collect(in: parser.parse("# Consumer\n\n# Consumer\n"))
precondition(editorAnchors.map(\.identifier) == ["consumer", "consumer-1"])
let editorRename = try MarkdownReferenceRename.prepare(bytes: editorReferences.source, atUTF8Offset: 2, newName: "updated")
let editorRenamedBytes = try editorRename.fix.applying(to: editorReferences.source)
precondition(editorRenamedBytes == editorRename.source)
precondition(DocumentServices(parser.parse(bytes: editorRename.source)).references().value!.allSatisfy { $0.key == Array("updated".utf8) })
precondition(DocumentServices(MarkdownParser().parse("[x][id]\n\n[id]: /target\n")).references().status == .unsupported)
print("PASS native reference/anchor facts, checked label rename and explicit missing-detail refusal")

let editorSelection = LintFixSelection(document: key, snapshot: LintSnapshotIdentity(source), finding: report.findings[0], fixIndex: 0)
let editorFixed = try MarkdownLint.applySelected(bytes: source, selections: [editorSelection], parser: parser,
    context: context, configuration: configuration)
precondition(editorFixed.source == Array("Client\n".utf8) && editorFixed.report.source == editorFixed.source)
let editorWorkspace = LintWorkspaceSnapshot(documents: [.init(key: key, document: parser.parse(bytes: source), context: context)], isComplete: true)
let editorWorkspaceFixed = try MarkdownLint.applySelected(bytes: source, selections: [editorSelection], parser: parser,
    context: context, configuration: configuration, workspace: editorWorkspace)
precondition(editorWorkspaceFixed.source == editorFixed.source)
print("PASS checked selected safe fixes locally and in a supplied complete workspace")

let editorSourceKey = LintDocumentKey(path: "docs/note.md")!
let editorDestination = try LintWorkspaceDestination("../old.md#consumer", from: editorSourceKey)
precondition(editorDestination.target == LintDocumentKey(path: "old.md") && editorDestination.fragment == "consumer")
let editorLinks = parser.parse("[go](../old.md#consumer)\n")
let editorFileEdits = try MarkdownFileLinkRename.prepare(documents: [.init(key: editorSourceKey, document: editorLinks)],
    from: LintDocumentKey(path: "old.md")!, to: LintDocumentKey(path: "new.md")!, parser: parser)
precondition(editorFileEdits.count == 1)
let editorMovedBytes = try editorFileEdits[0].fix.applying(to: editorLinks.source)
precondition(editorMovedBytes == editorFileEdits[0].source)
precondition(DocumentServices(parser.parse(bytes: editorFileEdits[0].source)).links().value?.first?.destination == "../new.md#consumer")
let editorIncomplete = parser.parse("[go](old")
let editorCompletion = try MarkdownDestinationCompletion.context(in: editorIncomplete, atUTF8Offset: editorIncomplete.source.count, parser: parser)
precondition(editorCompletion?.isIncomplete == true && editorCompletion?.destination == "old")
let editorSpelling = try MarkdownDestinationCompletion.sourceSpelling(for: "new(2).md")
precondition(DocumentServices(parser.parse("[go](" + editorSpelling + ")")).links().value?.first?.destination == "new(2).md")
print("PASS native workspace destinations, checked file-link edits and still-open destination completion")

let editorFootnoteParser = MarkdownParser(profile: Profile(name: "consumer-footnotes", extensions: [.init(Footnotes.identifier)]),
    extensions: [Footnotes.implementation], collectSyntaxDetails: true)
let editorFootnoteFacts = try Footnotes.occurrences(in: editorFootnoteParser.parse("Use[^A]\n\n[^a]: note body\n"))
precondition(editorFootnoteFacts.count == 2 && editorFootnoteFacts.allSatisfy { $0.key == Array("a".utf8) })
precondition(editorFootnoteFacts[0].definition == editorFootnoteFacts[1].source && editorFootnoteFacts[1].isDefinition)
let editorMixedNotes = editorFootnoteParser.parse("[guide][old] note[^n]\n\n[old]: old.md\n[^n]: [inside][old]\n")
let editorMixedRename = try MarkdownReferenceRename.prepare(bytes: editorMixedNotes.source, atUTF8Offset: 3,
    newName: "updated", parser: editorFootnoteParser)
precondition(Footnotes.Index(editorFootnoteParser.parse(bytes: editorMixedRename.source)).notes.count == 1)
let editorMixedMove = try MarkdownFileLinkRename.prepare(documents: [.init(key: key, document: editorMixedNotes)],
    from: LintDocumentKey(path: "old.md")!, to: LintDocumentKey(path: "new.md")!, parser: editorFootnoteParser)
precondition(editorMixedMove.count == 1 && Footnotes.Index(editorFootnoteParser.parse(bytes: editorMixedMove[0].source)).notes.count == 1)
do {
    _ = try Footnotes.occurrences(in: editorFootnoteParser.parse("[^a]: note\n"), control: .init(isCancelled: { true }))
    preconditionFailure("Cancelled footnote collection must refuse")
} catch let issue as DocumentServiceIssue { precondition(issue.status == .cancelled) }
print("PASS bounded footnote identity/binding, mixed-document rename and cancellation")

let editorPortableOptions = LintObject([("portable", .boolean(true))])!
let editorPortable = LintConfigurationCompiler.compile([.init(origin: "consumer-portable", preset: LintPreset.none,
    assignments: [.init(selector: LintRuleID.fileNameCharacters.rawValue,
        setting: .init(enabled: true, options: editorPortableOptions))])])
precondition(editorPortable.issues.isEmpty)
var editorPortableContext = LintContext(); editorPortableContext.key = LintDocumentKey(path: "CON.md")!
let editorPortableReport = try MarkdownLint.lint(bytes: [], context: editorPortableContext, configuration: editorPortable.configuration)
precondition(editorPortableReport.findings.count == 1 && editorPortableReport.findings[0].fixes.isEmpty)
let editorDefaultNames = LintConfigurationCompiler.compile([.init(origin: "consumer-default-names", preset: LintPreset.none,
    assignments: [.init(selector: LintRuleID.fileNameCharacters.rawValue, setting: .init(enabled: true))])])
let editorDefaultNameReport = try MarkdownLint.lint(bytes: [], context: editorPortableContext, configuration: editorDefaultNames.configuration)
precondition(editorDefaultNameReport.findings.isEmpty)
print("PASS opt-in portable logical filenames and unchanged default policy")

print("GMSetzer independent consumer passed: 20 public API groups; runtime version \(GMSetzerVersion.current)")
