import LoomCore
import XCTest

final class SymbolFileTests: XCTestCase {
    func testSourcePathsAreShortenedByTheFirstMatchingFolder() {
        let files: [String?] = ["/app/ui/chat.loom", "/app/ui/chat.loom", nil, "/app/kit/row.loom", "/app/ui/chat.loom", "/other/a.loom", "/other/a.loom", "/app/ui/sub/b.loom", "/app/uikit/c.loom", nil]
        let expected = ["chat.loom", "chat.loom", "root.loom", "kit/row.loom", "chat.loom", "/other/a.loom", "/other/a.loom", "sub/b.loom", "uikit/c.loom", "root.loom"]
        let symbols = LoomDebugSymbols()
        for (index, file) in files.enumerated() {
            let site = LoomSourceSite(file: file, line: index, column: 2)
            symbols.exprs[Int32(index)] = LoomSymbol(name: "f\(index)", kind: .function, site: site)
            symbols.calls.append(LoomSymbol(name: "c\(index)", kind: .component, site: site, parent: Int32(index) - 1))
            symbols.nodeSites[Int32(index)] = site
        }
        symbols.exprs[99] = LoomSymbol(name: "bare", kind: .lambda, site: nil)
        symbols.assignRootFile("root.loom", directories: ["/app/ui", "/app/"])
        for (index, file) in expected.enumerated() {
            let site = LoomSourceSite(file: file, line: index, column: 2)
            XCTAssertEqual(symbols.exprs[Int32(index)], LoomSymbol(name: "f\(index)", kind: .function, site: site))
            XCTAssertEqual(symbols.calls[index], LoomSymbol(name: "c\(index)", kind: .component, site: site, parent: Int32(index) - 1))
            XCTAssertEqual(symbols.nodeSites[Int32(index)], site)
        }
        XCTAssertEqual(symbols.exprs[99], LoomSymbol(name: "bare", kind: .lambda, site: nil))
        XCTAssertEqual(symbols.exprs.count, files.count + 1)
    }
}
