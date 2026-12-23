import XCTest
import LoomCompiler
@testable import LoomCore

final class RowPatchReadsTests: XCTestCase {
    private static let source = """
    state items = []
    state suffix = "!"
    VStack {
        for it in items key it.id {
            VStack {
                Text(it.name)
                Text("\\(it.name)-\\(it.count)")
                Text(it.count > 2 ? "many" : "few")
                Text(str(it))
                Text(join(it.tags.map(t => "\\(t)\\(it.name)"), ","))
                Text(join(it.tags.filter(t => t != it.skip), ","))
                Text(str(sum(it.tags.map(t => count(t)))))
                Text("\\(it.inner.value)\\(suffix)")
                let label = "\\(it.name)/\\(it.inner.value)"
                Text(label + suffix)
                Text("fixed")
            }
        }
    }
    """

    private static func item(_ id: Int, _ changes: [String: Value] = [:]) -> [String: Value] {
        ["id": .int(id), "name": .string("row\(id)"), "count": .int(id), "tags": .list([.string("a"), .string("bb")]),
         "skip": .string("a"), "inner": .record(["value": .int(id)]), "unused": .int(0)].merging(changes) { $1 }
    }

    private func texts(_ runtime: LoomRuntime) -> [String] {
        var out: [String] = []
        runtime.root.forEachDescendant { if $0.kind == .text { out.append($0.style.text) } }
        return out
    }

    func testAPatchedRowShowsTheSameTextsAsAFreshOne() throws {
        let document = try LoomCompiler.compile(Self.source)
        var rows = (0..<3).map { Self.item($0) }
        let runtime = LoomRuntime(document: document, initialState: ["items": .list(rows.map { .record(LoomRecord($0)) })], trust: .app)
        _ = runtime.flush()
        let patches: [[String: Value]] = [
            ["name": "new"], ["count": 9], ["tags": ["x", "yyy", "z"]], ["skip": "yyy"], ["inner": ["value": 7]], ["unused": 5],
            ["name": "both", "count": 1], ["skip": "z", "unused": 6], ["name": "last"]
        ]
        for round in 0..<3 {
            for (step, fields) in patches.enumerated() {
                let row = (step + round) % rows.count
                let fields = fields.merging(["count": .int(round * 10 + step)]) { old, new in round == 0 ? old : new }
                rows[row].merge(fields) { $1 }
                runtime.applyListOps("items", [.patch(key: .int(row), fields: fields, at: row)])
                if step == 4 { runtime.set("suffix", .string("?\(round)")) }
                _ = runtime.flush()
                let state: [String: Value] = ["items": .list(rows.map { .record(LoomRecord($0)) }), "suffix": runtime.value(of: "suffix") ?? .null]
                let fresh = LoomRuntime(document: document, initialState: state, trust: .app)
                _ = fresh.flush()
                XCTAssertEqual(texts(runtime), texts(fresh), "round \(round), fields \(fields.keys.sorted())")
            }
        }
    }

    func testAPatchEvaluatesOnlyTheExpressionsThatReadItsFields() throws {
        let document = try LoomCompiler.compile("""
        state items = []
        VStack {
            for it in items key it.id {
                VStack {
                    Text(it.name)
                    Text("\\(it.name)-\\(it.count)")
                    Text(join(it.tags.map(t => "\\(t)\\(it.name)"), ","))
                    Text(join(it.tags.map(t => "\\(t)."), ","))
                }
            }
        }
        """)
        let runtime = LoomRuntime(document: document, initialState: ["items": .list([.record(LoomRecord(Self.item(0)))])], trust: .app)
        _ = runtime.flush()
        func evaluations(_ field: String, _ value: Value) -> Int {
            let before = runtime.stats.evaluations
            runtime.applyListOps("items", [.patch(key: .int(0), fields: [field: value], at: 0)])
            _ = runtime.flush()
            return runtime.stats.evaluations - before
        }
        for round in 1...3 {
            let unused = evaluations("unused", .int(round))
            XCTAssertEqual(evaluations("name", .string("n\(round)")) - unused, 3)
            XCTAssertEqual(evaluations("count", .int(100 + round)) - unused, 1)
            XCTAssertEqual(evaluations("tags", .list([.string("t\(round)")])) - unused, 2)
        }
    }
}
