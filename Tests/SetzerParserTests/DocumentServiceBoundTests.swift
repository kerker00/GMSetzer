import GMSetzer
import Testing

struct DocumentServiceBoundTests {
    @Test func coverageCertifiesOnlyCompletedRequestsAndStopsRemainExplicit() throws {
        let services = DocumentServices(MarkdownParser().parse("# A\n\nbody\n"))
        let complete = services.sections()
        #expect(complete.coverage.requested?.ranges == services.wholeSource.ranges)
        #expect(complete.coverage.completed?.ranges == services.wholeSource.ranges)
        let limited = services.sections(control: .init(maximumVisitedNodes: 1))
        #expect(limited.status == .limited)
        #expect(limited.coverage.completed == nil)
        #expect(limited.progress.visitedNodes == 1)
        let stopped = services.walk { _ in .stop }
        #expect(stopped.status == .stopped)
        #expect(stopped.coverage.requested?.ranges == services.wholeSource.ranges)
        #expect(stopped.coverage.completed == nil)
        let other = DocumentServices(MarkdownParser().parse("# A\n\nbody\n"))
        let foreign = other.bytes(in: services.wholeSource)
        #expect(foreign.status == .invalidSelection)
        #expect(foreign.coverage.requested == nil && foreign.coverage.completed == nil)
        #expect(services.walk { _ in .init(rawValue: "unknown") }.status == .unsupported)
    }

    @Test func zeroLengthProvenanceSegmentsStillConsumeBoundedWork() throws {
        let empty = SourceRange(0, 0)
        let document = try Document(source: [120], nodes: [
            Node(data: .document, range: SourceRange(0, 1), firstChild: 1),
            Node(data: .paragraph, range: SourceRange(0, 1), firstChild: 2),
            Node(data: .text("x"), range: SourceRange(0, 1), sourceSegments: Array(repeating: empty, count: 1000))
        ])
        let result = DocumentServices(document).text(control: .init(maximumWork: 12))
        #expect(result.status == .limited)
        #expect(result.progress.work <= 12)
        #expect(result.value == nil)
    }

    @Test func allReadOperationsHonorCancellationAndEntryLimits() {
        let services = DocumentServices(MarkdownParser(profile: .gfm).parse("# H\n\n[x](y) ![a](b)\n\n- [x] t\n\n| a |\n| - |\n| b |\n"))
        let cancelled = DocumentServiceControl(isCancelled: { true })
        let limited = DocumentServiceControl(maximumEntries: 0)
        #expect(services.blocks(control: cancelled).status == .cancelled)
        #expect(services.links(control: cancelled).status == .cancelled)
        #expect(services.images(control: cancelled).status == .cancelled)
        #expect(services.tasks(control: cancelled).status == .cancelled)
        #expect(services.tables(control: cancelled).status == .cancelled)
        #expect(services.blocks(control: limited).status == .limited)
        #expect(services.links(control: limited).status == .limited)
        #expect(services.images(control: limited).status == .limited)
        #expect(services.tasks(control: limited).status == .limited)
        #expect(services.tables(control: limited).status == .limited)
    }
}
