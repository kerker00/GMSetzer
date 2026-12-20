#if GMSETZER_METRIC_FACTS_PROTOTYPE && GMSETZER_LINT_PROTOTYPE
import BenchmarkCorpus
import GMSetzer
import Synchronization
import Testing
@testable import SetzerAnalysis

@Suite(.serialized)
struct MetricFactsPrototypeTests {
    private func options(_ workers: Int, batch: Int = 8) -> LintPrototypeOptions {
        var result = LintPrototypeOptions(workers: workers)
        result.metricMinimumRoots = 1; result.metricBatchSize = batch
        return result
    }
    private func compare(_ a: MetricFacts, _ b: MetricFacts) {
        #expect(a.blocks.count == b.blocks.count)
        for (x,y) in zip(a.blocks,b.blocks) {
            #expect(x.node == y.node && x.range == y.range && x.kind == y.kind)
            #expect(x.text.text.utf8.elementsEqual(y.text.text.utf8))
            #expect(x.text.units.map { [Int($0.scalar.value),$0.range.lowerBound,$0.range.upperBound,$0.exact ? 1 : 0] }
                == y.text.units.map { [Int($0.scalar.value),$0.range.lowerBound,$0.range.upperBound,$0.exact ? 1 : 0] })
            #expect(x.text.words.map { Array($0.text.utf8) } == y.text.words.map { Array($0.text.utf8) })
            #expect(x.text.words.map { [$0.start,$0.end] } == y.text.words.map { [$0.start,$0.end] })
            #expect(x.text.characters == y.text.characters && x.text.sentences == y.text.sentences)
        }
        #expect(a.sections.count == b.sections.count)
        for (x,y) in zip(a.sections,b.sections) {
            #expect([x.heading,x.level,x.bodyStart,x.end,x.directEnd] == [y.heading,y.level,y.bodyStart,y.end,y.directEnd])
            #expect(x.title.utf8.elementsEqual(y.title.utf8))
            #expect(a.wordCount(a.blockRange(x)) == b.wordCount(b.blockRange(y)))
        }
        for i in 0...min(a.blocks.count,b.blocks.count) { #expect(a.wordCount(0..<i) == b.wordCount(0..<i)) }
    }
    private func errorKey(_ operation: () throws -> MetricFacts) -> String {
        do { _ = try operation(); return "success" }
        catch LintStop.cancelled { return "cancelled" }
        catch let e as LintUnsupportedSyntax { return e.message.key }
        catch { return String(describing:error) }
    }
    private func asyncError(_ facts: RecommendedFacts, options: LintPrototypeOptions,
                            cancellation: @escaping @Sendable () -> Bool) async -> String {
        do { _ = try await facts.metricsPrototype(options: options, isCancelled: cancellation); return "success" }
        catch LintStop.cancelled { return "cancelled" }
        catch let e as LintUnsupportedSyntax { return e.message.key }
        catch { return String(describing:error) }
    }
    @Test func lexicalValuesAndPrefixCountsMatchAcrossBatchesAndWorkers() async throws {
        let parser = try NativeLintWorkload.parser()
        let doc = parser.parse("# é e\u{301} heading\n\n" + String(repeating: "A word word, 1.25! &amp; e\u{301} **bold** `barrier`.\n\n- first\n- second\n\n", count: 40) + "## next\n\nlast paragraph.\n")
        let oracle = RecommendedFacts(document: doc, context: .init())
        let oldPolls = Mutex(0)
        let expected = try oracle.metrics(isCancelled: { oldPolls.withLock { $0 += 1 }; return false })
        for workers in [1,2,4] {
            for batch in [1,8,256,Int.max] {
                let facts = RecommendedFacts(document: doc, context: .init()), polls = Mutex(0)
                let result = try await facts.metricsPrototype(options: options(workers,batch:batch), isCancelled: { polls.withLock { $0 += 1 }; return false })
                compare(expected,result)
                #expect(polls.withLock { $0 } == oldPolls.withLock { $0 })
                #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
                let before = polls.withLock { $0 }
                _ = try await facts.metricsPrototype(options: options(workers), isCancelled: { polls.withLock { $0 += 1 }; return false })
                #expect(polls.withLock { $0 } == before)
            }
        }
    }
    @Test func cancellationAndFailureCachesKeepTheOriginalPollOrder() async throws {
        let doc = MarkdownParser().parse(String(repeating:"words words.\n\n",count:100))
        for stop in [1,3,10,70,2000] {
            let a = RecommendedFacts(document:doc,context:.init()), b = RecommendedFacts(document:doc,context:.init())
            let x = Mutex(0), y = Mutex(0)
            let old = errorKey { try a.metrics(isCancelled:{ x.withLock { $0 += 1; return $0 >= stop } }) }
            let new = await asyncError(b, options:options(4), cancellation:{ y.withLock { $0 += 1; return $0 >= stop } })
            #expect(old == new)
            #expect(x.withLock { $0 } == y.withLock { $0 })
            let before = y.withLock { $0 }
            #expect(await asyncError(b, options:options(4), cancellation:{ y.withLock { $0 += 1 }; return true }) == new)
            #expect(y.withLock { $0 } == before)
            #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
        }
    }
    @Test func projectionBudgetsAndRootLimitKeepTheirOriginalFailures() async throws {
        let large = String(repeating:"x",count:600_000)
        let doc = try Document(source:Array("ab".utf8),nodes:[
            Node(data:.document,range:SourceRange(0,2),firstChild:1),
            Node(data:.paragraph,range:SourceRange(0,1),firstChild:2,nextSibling:3),
            Node(data:.text(large),range:SourceRange(0,1)),
            Node(data:.paragraph,range:SourceRange(1,2),firstChild:4),
            Node(data:.text(large),range:SourceRange(1,2))])
        var nodes = [Node(data:.document,range:SourceRange(0,0),firstChild:1)]
        for i in 1...100_001 { nodes.append(Node(data:.paragraph,range:SourceRange(0,0),nextSibling:i<100_001 ? i+1 : nil)) }
        let tooMany = try Document(source:[],nodes:nodes)
        for input in [doc,tooMany] {
            let a = RecommendedFacts(document:input,context:.init()), b = RecommendedFacts(document:input,context:.init())
            let expected = errorKey { try a.metrics(isCancelled:{false}) }
            #expect(expected != "success")
            #expect(await asyncError(b,options:options(4,batch:1),cancellation:{false}) == expected)
            #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
        }
    }
    @Test func cancellingTheProducerNeverPublishesPartialMetricFacts() async throws {
        let doc = MarkdownParser().parse(String(repeating:"some words in a paragraph.\n\n",count:100))
        let facts = RecommendedFacts(document:doc,context:.init()), started = Mutex(false)
        var settings = options(4,batch:1)
        settings.trace = { phase,_ in if phase == "metric-block-workers-start" { started.withLock { $0 = true } } }
        #expect(await asyncError(facts,options:settings,cancellation:{ started.withLock { $0 } }) == "cancelled")
        #expect(started.withLock { $0 })
        #expect(LintRuleOutcome.availableWorkers.withLock { $0 } == 4)
        #expect(await asyncError(facts,options:settings,cancellation:{false}) == "cancelled")
    }
    @Test func fullNativeReportsMatchWithTheStageEnabledAndDisabled() async throws {
        let doc = try NativeLintWorkload.parser().parse(NativeLintWorkload.document(minimumBytes:1_000_000))
        let input = NativeLintWorkload.snapshot(doc), config = NativeLintWorkload.configuration().configuration
        let expected = LintReportSnapshot(try LintWorkspaceAnalyzer.analyze(input,configuration:config))
        for workers in [1,2,4] {
            for enabled in [false,true] {
                var settings = LintPrototypeOptions(workers:workers);settings.metricFacts=enabled
                let result = try await LintWorkspaceAnalyzer.prototype(input,configuration:config,options:settings)
                #expect(expected.firstDifference(from:.init(result)) == nil)
            }
        }
    }
    @Test func smallInputsUseTheOriginalSynchronousPreparation() async throws {
        let doc = MarkdownParser().parse("# heading\n\nwords words.\n"), events = Mutex<[String]>([])
        let facts = RecommendedFacts(document:doc,context:.init())
        var settings = LintPrototypeOptions(workers:4)
        settings.trace = { phase,_ in events.withLock { $0.append(phase) } }
        _ = try await facts.metricsPrototype(options:settings,isCancelled:{false})
        #expect(events.withLock { $0 }.isEmpty)
    }
}
#endif
