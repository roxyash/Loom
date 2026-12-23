import LoomCore
import XCTest
@testable import LoomCompiler

final class CompilerScopeTests: XCTestCase {
    private func describe(_ reference: Scope.Reference?) -> String {
        switch reference {
        case let .local(index): return "local \(index)"
        case let .parameter(.literal(value), _): return "parameter \(value.text)"
        case .parameter: return "parameter"
        case nil: return "none"
        }
    }

    func testNearestBindingOfEveryNameIsFound() {
        let names = (0..<300).map { "name\($0)" } + ["", "x", "y", "é", "імʼя", "名前", "$arguments", "@index"]
        let outer = Scope(parent: nil), middle = Scope(parent: outer), inner = Scope(parent: middle)
        var expected: [String: String] = [:]
        for (index, name) in names.enumerated() {
            if index % 2 == 0 {
                outer.locals[name] = Int32(index)
                expected[name] = "local \(index)"
            }
            if index % 3 == 0 {
                middle.params[name] = (.literal(.int(index)), outer)
                expected[name] = "parameter \(index)"
            }
            if index % 5 == 0 {
                inner.locals[name] = Int32(1000 + index)
                expected[name] = "local \(1000 + index)"
            }
        }
        for name in names {
            XCTAssertEqual(describe(inner.lookupReference(name)), expected[name] ?? "none", name)
            XCTAssertEqual(inner.lookupParam(name) != nil, expected[name]?.hasPrefix("parameter") == true, name)
        }
        for name in ["name300", "z", "ê"] { XCTAssertNil(inner.lookupReference(name), name) }
    }

    func testNamesOfEqualLettersAreOneName() {
        let scope = Scope(parent: nil)
        scope.locals["caf\u{e9}"] = 4
        scope.params["e\u{301}t\u{e9}"] = (.literal(.int(7)), scope)
        let inner = Scope(parent: scope)
        XCTAssertEqual(describe(inner.lookupReference("cafe\u{301}")), "local 4")
        XCTAssertEqual(describe(inner.lookupReference("\u{e9}te\u{301}")), "parameter 7")
        XCTAssertNil(inner.lookupReference("cafe"))
    }

    func testReboundNamesFollowTheLastBinding() {
        let scope = Scope(parent: nil)
        scope.bindLocal("title")
        XCTAssertEqual(describe(scope.lookupReference("title")), "local 0")
        scope.bindConstant("title", .int(9))
        XCTAssertEqual(describe(scope.lookupReference("title")), "parameter 9")
        scope.bindLocal("title")
        XCTAssertEqual(describe(scope.lookupReference("title")), "local 1")
        XCTAssertNil(scope.lookupParam("title"))
    }

    func testNearestDeclarationDecidesWhatMayChange() {
        let outer = Scope(parent: nil), inner = Scope(parent: outer)
        outer.bindLocal("total", mutable: true)
        outer.bindLocal("limit", isLet: true)
        XCTAssertEqual(inner.lookupMutable("total"), 0)
        XCTAssertNil(inner.lookupMutable("limit"))
        XCTAssertTrue(inner.declaresLet("limit"))
        XCTAssertFalse(inner.declaresLet("total"))
        inner.params["total"] = (.literal(.int(1)), outer)
        inner.bindLocal("limit", mutable: true)
        XCTAssertNil(inner.lookupMutable("total"))
        XCTAssertEqual(inner.lookupMutable("limit"), 2)
        XCTAssertFalse(inner.declaresLet("limit"))
        XCTAssertTrue(inner.declaresOwn("total"))
        XCTAssertFalse(inner.declaresOwn("other"))
    }

    func testOnlyLocalsOfTheCallerAreVisible() {
        let caller = Scope(parent: nil)
        caller.locals["row"] = 3
        caller.params["title"] = (.literal(.int(1)), caller)
        let component = Scope(parent: nil)
        component.caller = Scope(parent: caller)
        let body = Scope(parent: Scope(parent: component))
        XCTAssertEqual(describe(body.lookupReference("row")), "local 3")
        XCTAssertNil(body.lookupReference("title"))
        XCTAssertNil(body.lookupParam("row"))
        component.params["row"] = (.literal(.int(5)), component)
        XCTAssertEqual(describe(body.lookupReference("row")), "parameter 5")
    }
}
