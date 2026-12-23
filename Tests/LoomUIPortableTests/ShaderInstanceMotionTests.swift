import XCTest
@testable import LoomCore
@testable import LoomUI

final class ShaderInstanceMotionTests: XCTestCase {
    func testShaderInstanceParsingClampsPortableValues() throws {
        let packed = 33.0 * 65536 + 153 * 256 + 73
        let instance = try XCTUnwrap(LoomShaderInstance(.record(["x": .double(2_000_000), "args": .list([.double(packed), .double(-20_000_000), .double(0.5)])])))
        XCTAssertEqual(instance.values[0], 1_000_000)
        XCTAssertEqual(instance.values[7], Float(packed))
        XCTAssertEqual(instance.values[8], -16_777_216)
        XCTAssertEqual(instance.values[9], 0.5)
        XCTAssertNil(LoomShaderInstance(.record(["x": .double(.nan)])))
    }

    func testTrailsAreExpandedAndBoundedWithoutAHost() {
        let record = LoomRecord(["args": .list([.int(1), .int(2), .int(1), .int(0)]),
                                "trail": .record(["move": .list([.int(200), .int(0)]), "frame": .double(1.0 / 120)])])
        let one = LoomShaderInstance.list(.list([.record(record)]), limit: 100)
        XCTAssertEqual(one?.count, LoomShaderTrail.maxCopies)
        XCTAssertNil(LoomShaderInstance.list(.list(Array(repeating: .record(record), count: 6)), limit: 100))
        XCTAssertNil(LoomShaderInstance.list(.list([.record(["trail": .record([:])])]), limit: 100))
        var still = record
        still["trail"] = .record([:])
        XCTAssertEqual(LoomShaderInstance.list(.list([.record(still)]), limit: 100)?.count, 1)
    }

    func testKeyedSpringsAreReaimedWithoutJumps() {
        let curve = LoomCurve.spring(response: 0.3, bounce: 0.2)
        let motion = LoomInstanceMotion()
        let first = [LoomShaderInstance(values: [0, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0], key: "a"), LoomShaderInstance(values: [50, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0], key: "b")]
        motion.retarget(old: [], new: first, curve: curve)
        XCTAssertFalse(motion.isMoving)
        var changed = first
        changed[0].values[0] = 100
        motion.retarget(old: first, new: changed, curve: curve)
        XCTAssertTrue(motion.isMoving)
        for _ in 0..<6 { motion.step(1 / 60) }
        let middle = motion.shown[0][0]
        XCTAssertGreaterThan(middle, 5)
        XCTAssertLessThan(middle, 100)
        XCTAssertEqual(motion.shown[1][0], 50)
        let reordered = [LoomShaderInstance(values: [40, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0], key: "b"), LoomShaderInstance(values: [20, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0], key: "a")]
        motion.retarget(old: changed, new: reordered, curve: curve)
        XCTAssertEqual(motion.shown[1][0], middle)
        XCTAssertEqual(motion.shown[0][0], 50)
        for _ in 0..<240 { motion.step(1 / 60) }
        XCTAssertFalse(motion.isMoving)
        XCTAssertEqual(motion.shown[1][0], 20)
        XCTAssertEqual(motion.shown[0][0], 40)
    }

    private func moving(_ curve: LoomCurve) -> (LoomInstanceMotion, from: [Float], to: [Float]) {
        let from: [Float] = [0, 10, 24, 24, 1, 0, 1, 3, 4, 5, 6], to: [Float] = [100, -30, 24, 48, 2, 90, 0.25, 3, 8, 1, 7]
        let motion = LoomInstanceMotion(), first = [LoomShaderInstance(values: from, key: "a"), LoomShaderInstance(values: from, key: "b")]
        motion.retarget(old: [], new: first, curve: nil)
        motion.retarget(old: first, new: [LoomShaderInstance(values: from, key: "a"), LoomShaderInstance(values: to, key: "b")], curve: curve)
        return (motion, from, to)
    }

    func testEveryFieldOfASpringFollowsItsOwnGoal() {
        let (motion, from, to) = moving(LoomCurve(kind: .spring(mass: 1, stiffness: 200, damping: 12), duration: 1, delay: 0))
        var values = from, speeds = [Float](repeating: 0, count: from.count)
        for _ in 0..<9 {
            motion.step(1 / 60)
            let h = Float(1.0 / 60) / 4
            for field in values.indices {
                for _ in 0..<4 {
                    let push: Float = -200 * (values[field] - to[field]), drag: Float = 12 * speeds[field]
                    speeds[field] += (push - drag) * h
                    values[field] += speeds[field] * h
                }
            }
            XCTAssertEqual(motion.shown[0], from)
            XCTAssertEqual(motion.shown[1], values)
        }
        XCTAssertTrue(motion.isMoving)
    }

    func testATimedCurveHandsItsSpeedToASpring() {
        let curve = LoomCurve(kind: .timing("linear"), duration: 1, delay: 0)
        let (motion, from, to) = moving(curve)
        motion.step(0.25)
        let kept = motion.shown
        motion.step(0.25)
        XCTAssertEqual(kept[1], zip(from, to).map { $0 + ($1 - $0) * Float(curve.progress(at: 0.25)) })
        XCTAssertEqual(motion.shown[0], from)
        XCTAssertEqual(motion.shown[1], zip(from, to).map { $0 + ($1 - $0) * Float(curve.progress(at: 0.5)) })
        let held = motion.shown[1], speed = (held[0] - kept[1][0]) / 0.25
        let last = [LoomShaderInstance(values: from, key: "a"), LoomShaderInstance(values: to, key: "b")]
        motion.retarget(old: last, new: [last[0], LoomShaderInstance(values: from, key: "b")], curve: LoomCurve(kind: .spring(mass: 1, stiffness: 1, damping: 0), duration: 1, delay: 0))
        motion.step(1.0 / 240)
        let h = Float(1.0 / 240), next = speed + -1 * (held[0] - from[0]) * h
        XCTAssertEqual(motion.shown[1][0], held[0] + next * h, accuracy: 1e-3)
        XCTAssertGreaterThan(motion.shown[1][0], held[0])
    }
}
