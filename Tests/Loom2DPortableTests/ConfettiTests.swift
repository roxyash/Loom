import LoomCore
import LoomUI
import XCTest
@testable import Loom2D

final class ConfettiTests: XCTestCase {
    private typealias Host = PhysicsSimulationTests.Host

    private static let empty = """
    import p2d
    state rests = 0
    on settle() { rests += 1 }
    Physics(gravity: [0, 1500]) {}.frame(width: 400, height: 600).id("sky")
    """

    private func pieces(_ host: Host, in id: String = "sky") throws -> [LoomConfettiPiece] {
        var found: [LoomConfettiPiece] = []
        let root = host.runtime.root
        host.physics.confetti(in: try XCTUnwrap(root?.style.id == id ? root : host.element(withId: id))) { found.append($0) }
        return found
    }

    func testTheTrustLevelLimitsThePieces() throws {
        for (trust, limit) in [(LoomTrust.untrusted, 300), (.user, 2000), (.app, 6000)] {
            let host = try Host(Self.empty, trust: trust)
            host.physics.perform("p2d.confetti", [.int(limit - 100)])
            XCTAssertEqual(host.physics.stats.particles, limit - 100)
            host.physics.perform("p2d.burst", [.int(200), .int(300), .int(9000)])
            XCTAssertEqual(host.physics.stats.particles, limit)
        }
    }

    func testTheDefaultsAndArgumentsThatAreNotNumbers() throws {
        let host = try Host(Self.empty)
        host.physics.perform("p2d.burst", [.int(200)])
        host.physics.perform("p2d.burst", [.double(.nan), .int(10)])
        XCTAssertEqual(host.physics.stats.particles, 0)
        XCTAssertTrue(host.frames.isEmpty)
        host.physics.perform("p2d.burst", [.int(200), .int(300)])
        XCTAssertEqual(host.physics.stats.particles, 80)
        host.physics.perform("p2d.confetti", [])
        XCTAssertEqual(host.physics.stats.particles, 230)
        host.physics.perform("p2d.burst", [.int(200), .int(300), .int(-5)])
        XCTAssertEqual(host.physics.stats.particles, 231)
    }

    func testPiecesFlyAndNoFrameIsAskedForWhenTheLastIsGone() throws {
        let host = try Host(Self.empty)
        XCTAssertTrue(host.frames.isEmpty)
        host.physics.perform("p2d.burst", [.int(200), .int(300), .int(40)])
        XCTAssertFalse(host.frames.isEmpty)
        XCTAssertEqual(try pieces(host).count, 0)
        host.run(0.1)
        let early = try pieces(host)
        XCTAssertEqual(early.count, 40)
        XCTAssertTrue(early.allSatisfy { $0.center.y < 300 && $0.opacity == 1 })
        host.run(2.2)
        XCTAssertEqual(try pieces(host).count, 40)
        XCTAssertEqual(host.runtime.value(of: "rests"), .int(0))
        host.run(2)
        XCTAssertEqual(try pieces(host).count, 0)
        XCTAssertEqual(host.physics.stats.particles, 0)
        XCTAssertTrue(host.frames.isEmpty)
        XCTAssertEqual(host.runtime.value(of: "rests"), .int(1))
    }

    func testPiecesStayAboveTheBottomEdgeOnlyWithBounds() throws {
        func lowest(_ bounds: Bool) throws -> CGFloat {
            let host = try Host("import p2d\nPhysics(bounds: \(bounds)) {}.frame(width: 400, height: 600).id(\"sky\")")
            host.physics.perform("p2d.burst", [.int(200), .int(500), .int(60)])
            host.run(2)
            return try pieces(host).map(\.center.y).max() ?? .nan
        }
        XCTAssertLessThan(try lowest(true), 600)
        XCTAssertGreaterThan(try lowest(false), 700)
    }

    func testAtMostEightColorsComeFromTheThemeOrHex() throws {
        let host = try Host(Self.empty)
        host.colors = [.token("accent"): 0x112233, try XCTUnwrap(ColorRef(.string("#8e8e93"))): 0x8E8E93]
        let names = Value.list([.string("accent"), .string("#8e8e93"), .string("nothing")])
        XCTAssertEqual(host.physics.pieceColors(names), [0x112233, 0x8E8E93])
        XCTAssertEqual(host.physics.pieceColors(.list(Array(repeating: .string("accent"), count: 12))).count, 8)
        host.physics.perform("p2d.burst", [.int(200), .int(300), .int(200), .int(600), names])
        host.run(0.1)
        XCTAssertEqual(Set(try pieces(host).map(\.color)), [0x112233, 0x8E8E93])
    }

    func testASeedThrowsTheSamePieces() throws {
        for (action, colors, round) in [("p2d.burst", [0x007AFF, 0xFF9500, 0x5AC8FA, 0xFF3B30, 0x007AFF, 0xFF2D55], [4, 5]), ("p2d.confetti", [0x5AC8FA, 0xFF2D55, 0xFF3B30, 0xFF2D55, 0xFF2D55, 0x34C759], [2, 4])] as [(String, [UInt32], [Int])] {
            let host = try Host("import p2d\nPhysics(seed: 7) {}.frame(width: 400, height: 600).id(\"sky\")")
            host.physics.perform(action, action == "p2d.burst" ? [.int(200), .int(300), .int(6)] : [.int(6)])
            host.run(1.0 / 60)
            let thrown = try pieces(host)
            XCTAssertEqual(thrown.map(\.color), colors)
            XCTAssertEqual(thrown.indices.filter { thrown[$0].isRound }, round)
        }
    }

    func testAContainerIsNamedByItsId() throws {
        let host = try Host("""
        import p2d
        VStack(spacing: 0) {
            Physics {}.frame(width: 400, height: 300).id("top")
            Physics {}.frame(width: 400, height: 300).id("low")
        }
        """)
        host.physics.perform("p2d.burst", [.int(200), .int(100), .int(20), .int(600), .null, .string("low")])
        host.physics.perform("p2d.confetti", [.int(30), .string("low")])
        host.physics.perform("p2d.confetti", [.int(10)])
        let counts = host.physics.worlds.map { ($0.container?.style.id ?? "", $0.stats.particles) }
        XCTAssertEqual(Dictionary(uniqueKeysWithValues: counts), ["low": 50, "top": 10])
    }

    func testAPausedContainerHoldsItsPiecesWithoutFrames() throws {
        let host = try Host("""
        import p2d
        state still = false
        Physics(paused: still) {}.frame(width: 400, height: 600).id("sky")
        """)
        host.physics.perform("p2d.burst", [.int(200), .int(300), .int(40)])
        host.run(0.2)
        host.set("still", .bool(true))
        let held = try pieces(host).map(\.center)
        XCTAssertEqual(held.count, 40)
        XCTAssertTrue(host.frames.isEmpty)
        host.set("still", .bool(false))
        host.run(0.1)
        XCTAssertNotEqual(try pieces(host).map(\.center), held)
    }

    func testAContainerThatLeavesTakesItsPiecesAlong() throws {
        let host = try Host("""
        import p2d
        state shown = true
        ZStack {
            if shown { Physics {}.frame(width: 400, height: 600).id("sky") }
        }.frame(width: 400, height: 600)
        """)
        host.physics.perform("p2d.burst", [.int(200), .int(300), .int(40)])
        host.run(0.2)
        let left = try XCTUnwrap(host.element(withId: "sky"))
        host.set("shown", .bool(false))
        XCTAssertEqual(host.physics.stats.particles, 0)
        host.physics.perform("p2d.burst", [.int(200), .int(300), .int(40)])
        XCTAssertTrue(host.physics.container === left)
        XCTAssertEqual(host.physics.stats.particles, 0)
        XCTAssertTrue(host.frames.isEmpty)
        host.set("shown", .bool(true))
        XCTAssertEqual(try pieces(host).count, 0)
        XCTAssertTrue(host.frames.isEmpty)
    }

    func testAContainerThatTakesThePlaceOfAnotherStartsWithoutPieces() throws {
        let host = try Host("""
        import p2d
        state first = true
        ZStack {
            if first { Physics {}.frame(width: 400, height: 600).id("one") } else { Physics {}.frame(width: 400, height: 600).id("two") }
        }.frame(width: 400, height: 600)
        """)
        host.physics.perform("p2d.burst", [.int(200), .int(300), .int(40)])
        host.run(0.2)
        XCTAssertEqual(try pieces(host, in: "one").count, 40)
        host.set("first", .bool(false))
        XCTAssertEqual(try pieces(host, in: "two").count, 0)
        XCTAssertEqual(host.physics.stats.particles, 0)
        host.run(0.1)
        XCTAssertTrue(host.frames.isEmpty)
    }

    func testWorldsShareTheBudgetOfAPlugin() throws {
        var budget = LoomEffectBudget.plugin
        budget.containers = 2
        let host = try Host("""
        import p2d
        VStack(spacing: 0) {
            Physics {}.frame(width: 400, height: 300).id("top")
            Physics {}.frame(width: 400, height: 300).id("low")
        }
        """, budget: budget)
        let limit = budget.particles
        host.physics.perform("p2d.confetti", [.int(20), .string("low")])
        host.physics.perform("p2d.confetti", [.int(limit), .string("top")])
        XCTAssertEqual(host.physics.worlds.reduce(0) { $0 + $1.stats.particles }, limit)
    }
}
