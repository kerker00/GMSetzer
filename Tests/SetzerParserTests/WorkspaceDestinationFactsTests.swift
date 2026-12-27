import GMSetzer
import Testing

struct WorkspaceDestinationFactsTests {
    @Test func nativeRootRelativeAndDecodedFacts() throws {
        let source = try #require(LintDocumentKey(path: "docs/a.md"))
        let sibling = try LintWorkspaceDestination("../b%20c.md?view=1#h%C3%A4", from: source)
        #expect(sibling.target?.rawValue == "b c.md")
        #expect(sibling.fragment == "hä")
        #expect(try LintWorkspaceDestination("/README.md#", from: source).target?.rawValue == "README.md")
        #expect(try LintWorkspaceDestination("#", from: source).fragment == "")
        #expect(try LintWorkspaceDestination("#here", from: source).target == source)
        #expect(try LintWorkspaceDestination("b.md", from: source).fragment == nil)
        #expect(try LintWorkspaceDestination("b.md", from: source).target?.rawValue == "docs/b.md")
    }
    @Test func externalAndUnsupportedRemainDistinct() throws {
        let source = try #require(LintDocumentKey(path: "a.md"))
        for destination in ["https://example.invalid/a#b", "//example.invalid/a", "mailto:a@example.invalid"] {
            #expect(try LintWorkspaceDestination(destination, from: source).target == nil)
        }
        for destination in ["../escape.md", "x%2Fy.md", "x%5Cy.md", "x%GG.md", "x%00.md", "x%FF.md", "x\\y.md", String(repeating: "a", count: 4097)] {
            #expect(throws: LintWorkspaceDestinationError.self) { try LintWorkspaceDestination(destination, from: source) }
        }
        let exact = try LintWorkspaceDestination(String(repeating: "a", count: 4096), from: source)
        #expect(exact.target?.rawValue.utf8.count == 4096)
    }
}
