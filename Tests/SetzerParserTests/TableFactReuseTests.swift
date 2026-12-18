import GMSetzer
import Testing
@testable import SetzerAnalysis

struct TableFactReuseTests {
    @Test func tablesPastCacheAdmissionKeepExactRowsAndOffsets() throws {
        let block = "| h |\n| - |\n| b |\n\n"
        let source = String(repeating: block, count: 4100)
        let facts = RecommendedFacts(document: lintParser().parse(source), context: .init())
        let tables = facts.nodes(.table)
        #expect(tables.count == 4100)
        for table in tables { #expect(facts.tableLines(table).count == 3) }
        let last = try #require(tables.last)
        let rows = facts.tableLines(last), offset = 4099 * block.utf8.count
        #expect(rows.map(\.start) == [offset, offset + 6, offset + 12])
        #expect(rows.map(\.pipes) == [[offset, offset + 4], [offset + 6, offset + 10], [offset + 12, offset + 16]])
        #expect(rows.map(\.cells) == [1, 1, 1])
        #expect(rows[1].node == nil)
        let other = RecommendedFacts(document: lintParser().parse(block), context: .init())
        let otherTable = try #require(other.nodes(.table).first)
        #expect(other.tableLines(otherTable).map(\.start) == [0, 6, 12])
        #expect(facts.tableLines(last).map(\.start) == [offset, offset + 6, offset + 12])
    }
}
