import LoomCore
import LoomUI
import XCTest
@testable import Loom2D

final class LettersTests: XCTestCase {
    private typealias Host = PhysicsSimulationTests.Host

    final class Letters: LoomLetterDrawing {
        let frames: [CGRect]
        var isActive = true
        var poses: [LoomBodyPose]

        init(_ e: Element) {
            frames = e.style.text.indices.map { CGRect(x: 10 * CGFloat(e.style.text.distance(from: e.style.text.startIndex, to: $0)), y: 0, width: 10, height: 16) }
            poses = frames.map { _ in LoomBodyPose(dx: 0, dy: 0, cos: 1, sin: 0) }
        }

        func place(_ i: Int, _ pose: LoomBodyPose) { poses[i] = pose }
        func end() { isActive = false }
    }

    private func open(_ text: String = "jump", _ extra: String = "", trust: LoomTrust = .app) throws -> (Host, () -> Letters?) {
        let host = try Host("""
        import p2d
        state still = false
        state shown = true
        state rests = 0
        state x = 100
        on settle() { rests += 1 }
        Physics(gravity: [0, 1500], paused: still) {
            if shown { Text("\(text)").offset(x: x, y: 300).letters(\(extra)).id("title") }
        }.frame(width: 400, height: 600)
        """, trust: trust)
        var made: Letters?
        host.letters = {
            made = Letters($0)
            return made
        }
        return (host, { made })
    }

    func testNothingExistsUntilAnActionAsks() throws {
        let (host, letters) = try open()
        host.run(0.5)
        XCTAssertNil(letters())
        XCTAssertEqual(host.physics.letterBodies, 0)
        XCTAssertTrue(host.frames.isEmpty)
        XCTAssertNil(host.physics.letters(of: try XCTUnwrap(host.element(withId: "title"))))
    }

    func testAJumpBringsEveryLetterBackAndStopsTheFrames() throws {
        let (host, letters) = try open()
        let bodies = host.physics.world.bodyCount
        host.physics.perform("p2d.jump", [.string("title")])
        let set = try XCTUnwrap(letters())
        XCTAssertEqual(host.physics.letterBodies, 4)
        XCTAssertFalse(host.frames.isEmpty)
        host.run(0.15)
        XCTAssertTrue(set.poses.allSatisfy { $0.dy < -20 })
        XCTAssertGreaterThan(set.poses.filter { abs($0.sin) > 0.01 }.count, 0)
        host.run(6)
        XCTAssertFalse(set.isActive)
        XCTAssertEqual(host.physics.letterBodies, 0)
        XCTAssertEqual(host.physics.activeLetterSets, 0)
        XCTAssertLessThanOrEqual(host.physics.world.bodyCount, bodies + 1)
        XCTAssertTrue(host.frames.isEmpty)
        XCTAssertEqual(host.runtime.value(of: "rests"), .int(1))
        let last = try XCTUnwrap(set.poses.last)
        XCTAssertLessThan(abs(last.dx) + abs(last.dy) + abs(last.sin), 0.5)
    }

    func testAnEarlyCatchBringsTheLettersBackSooner() throws {
        func flight(_ extra: String) throws -> Double {
            let (host, _) = try open("jump", extra)
            host.physics.perform("p2d.jump", [.string("title"), .int(900), .int(0)])
            var seconds = 0.0
            while !host.frames.isEmpty, seconds < 10 {
                host.run(0.05)
                seconds += 0.05
            }
            return seconds
        }
        let early = try flight("catchAfter: 0.1, damping: 1, hertz: 8"), late = try flight("damping: 1, hertz: 8")
        XCTAssertLessThan(early + 0.3, late)
        XCTAssertLessThan(late, 5)
    }

    func testEveryLetterTakesAPush() throws {
        let (host, letters) = try open()
        host.physics.perform("p2d.push", [.string("title"), .int(300), .int(-300)])
        host.run(0.1)
        XCTAssertTrue(try XCTUnwrap(letters()).poses.allSatisfy { $0.dx > 15 && $0.dy < -10 && abs($0.sin) < 1e-4 })
    }

    func testTooManyLettersForTheTrustLevelStayText() throws {
        let long = String(repeating: "a", count: 201)
        let (host, letters) = try open(long, trust: .untrusted)
        host.physics.perform("p2d.jump", [.string("title")])
        XCTAssertEqual(letters()?.isActive, false)
        XCTAssertEqual(host.physics.letterBodies, 0)
        XCTAssertTrue(host.frames.isEmpty)
        let (user, shown) = try open(long, trust: .user)
        user.physics.perform("p2d.jump", [.string("title")])
        XCTAssertEqual(shown()?.isActive, true)
        XCTAssertEqual(user.physics.letterBodies, 201)
    }

    func testLettersEndWhenTheTextEndsMovesPausesOrLeaves() throws {
        for change in [{ (host: Host, set: Letters) in set.isActive = false }, { host, _ in host.set("x", .int(140)) }, { host, _ in host.set("still", .bool(true)) }, { host, _ in host.set("shown", .bool(false)) }] {
            let (host, letters) = try open()
            host.physics.perform("p2d.jump", [.string("title")])
            host.run(0.1)
            let set = try XCTUnwrap(letters())
            change(host, set)
            host.run(0.1)
            XCTAssertFalse(set.isActive)
            XCTAssertEqual(host.physics.letterBodies, 0)
            XCTAssertEqual(host.physics.activeLetterSets, 0)
            XCTAssertTrue(host.frames.isEmpty)
        }
    }
}
