#if DEBUG || os(Linux) || os(Windows)
import Foundation
import LoomGeometry
import XCTest
@testable import LoomUI

final class GPUIFlightTests: XCTestCase {
    private typealias Tracks = GPUILayerTracks

    private func track(_ target: Tracks.Target, begin: Double = 10, duration: Double = 1, group: Tracks.Timing? = nil, fillsBefore: Bool = false,
                       _ curve: Tracks.Curve) throws -> Tracks.Track {
        let timing = try XCTUnwrap(Tracks.Timing(begin: begin, duration: duration, fillsBefore: fillsBefore))
        return Tracks.Track(target: target, timing: timing, group: group, curve: curve, isAdditive: false)
    }

    private func slide(_ from: SIMD4<Double>, _ to: SIMD4<Double>) -> Tracks.Curve { .ease(.init(x1: 0.25, y1: 0.1, x2: 0.25, y2: 1), from: from, to: to) }

    private func shown(_ tracks: Tracks, at now: Double, _ paces: GPUIPaces?) -> GPUIAnimated {
        var shown = GPUIAnimated(position: CGPoint(x: 1, y: 2), bounds: CGRect(x: 0, y: 0, width: 30, height: 40), opacity: 1, cornerRadius: 0)
        XCTAssertTrue(tracks.apply(at: now, to: &shown, paces: paces))
        return shown
    }

    func testTracksThatMoveTogetherShareAPace() throws {
        let spring = try XCTUnwrap(Tracks.Spring(mass: 1, stiffness: 400, damping: 30, velocity: 0))
        let together = try XCTUnwrap(Tracks([track(.position, slide(.zero, SIMD4(100, 50, 0, 0))), track(.opacity, slide(.zero, .one))]))
        let apart = try XCTUnwrap(Tracks([track(.position, .spring(spring, from: .zero, to: SIMD4(10, 0, 0, 0))), track(.opacity, begin: 9.9, slide(.zero, .one))]))
        let paces = GPUIPaces()
        let plain = shown(together, at: 10.5, nil), paced = shown(together, at: 10.5, paces)
        XCTAssertEqual([plain.position, paced.position], [paced.position, plain.position])
        XCTAssertEqual(paces.found.count, 1)
        _ = shown(apart, at: 10.5, paces)
        XCTAssertEqual(paces.found.count, 3)
        XCTAssertFalse(paces.isRefused)
        for pace in paces.found {
            XCTAssertEqual(pace.value(at: 10.5), pace.value)
            XCTAssertNotEqual(pace.value(at: 10.6), pace.value)
        }
        XCTAssertTrue(paces.last(until: 10.85))
        XCTAssertFalse(paces.last(until: 10.95))
    }

    func testATrialMovesOnlyItsPace() throws {
        let tracks = try XCTUnwrap(Tracks([track(.position, slide(.zero, SIMD4(100, 0, 0, 0))), track(.opacity, begin: 9.5, slide(.zero, .one))]))
        let paces = GPUIPaces()
        let rest = shown(tracks, at: 10.2, paces)
        paces.trial = .one(0)
        let moved = shown(tracks, at: 10.2, paces)
        XCTAssertEqual(moved.position.x, 100 * (paces.found[0].value + paces.found[0].step), accuracy: 1e-9)
        XCTAssertEqual(moved.opacity, rest.opacity)
        paces.trial = .one(1)
        let faded = shown(tracks, at: 10.2, paces)
        XCTAssertEqual(faded.position, rest.position)
        XCTAssertEqual(faded.opacity, paces.found[1].value + paces.found[1].step, accuracy: 1e-9)
        paces.trial = .all
        let both = shown(tracks, at: 10.2, paces)
        XCTAssertEqual(both.position.x, rest.position.x + 100 * paces.found[0].step * GPUIMotion.proof, accuracy: 1e-9)
        XCTAssertFalse(paces.isRefused)
        paces.trial = .one(0)
        _ = shown(tracks, at: 10.3, paces)
        XCTAssertTrue(paces.isRefused)
    }

    func testKeyframesPaceTheAxesThatMove() throws {
        let times = [0, 0.5, 1], values = [SIMD4<Double>(5, 0, 0, 0), SIMD4(5, 300, 0, 0), SIMD4(5, 400, 0, 0)]
        let glide = try XCTUnwrap(Tracks([track(.position, .keys(.init(), times: times, values: values, eases: [], isDiscrete: false))]))
        let paces = GPUIPaces()
        XCTAssertEqual(shown(glide, at: 10.25, paces).position, CGPoint(x: 5, y: 150))
        XCTAssertEqual(paces.found.map(\.axis), [1])
        XCTAssertEqual(paces.found[0].value, 150)
        XCTAssertEqual(paces.found[0].step, 125)
        XCTAssertEqual(paces.found[0].value(at: 10.75), 350)
        XCTAssertNil(paces.found[0].value(at: 11.5))
    }

    func testTurnsWaitingTracksAndTooManyPacesAreRefused() throws {
        func refuses(_ all: [Tracks.Track], at now: Double) throws -> Bool {
            let paces = GPUIPaces()
            _ = shown(try XCTUnwrap(Tracks(all)), at: now, paces)
            return paces.isRefused
        }
        XCTAssertTrue(try refuses([track(.rotation, slide(.zero, .one))], at: 10.5))
        XCTAssertTrue(try refuses([track(.opacity, slide(.zero, .one))], at: 9.5))
        XCTAssertFalse(try refuses([track(.opacity, fillsBefore: true, slide(.zero, .one))], at: 9.5))
        XCTAssertTrue(try refuses([track(.background, slide(.zero, .one))], at: 10.5))
        let many = try (0 ... GPUIPaces.limit).map { try track(.positionX, begin: 10 - Double($0) / 100, slide(.zero, .one)) }
        XCTAssertFalse(try refuses(Array(many.dropLast()), at: 10.5))
        XCTAssertTrue(try refuses(many, at: 10.5))
    }

    private typealias Words = ContiguousArray<GPUIWideWord>

    private func words(_ x: Double, _ y: Double, bend: Double = 0, tag: UInt32 = 7) -> Words {
        [.exact(tag), .scalar(3), .scalar(10 + 40 * x - 5 * y), .scalar(2 * y), .scalar(bend * x * y)]
    }

    private func motion(bend: Double = 0, tag: UInt32 = 7, proof: Words? = nil) -> GPUIMotion? {
        let x = 0.25, y = 0.5, dx = 0.375, dy = -0.25
        return GPUIMotion(words(x, y, bend: bend), trials: [words(x + dx, y, bend: bend), words(x, y + dy, bend: bend, tag: tag)],
                          proof: proof ?? words(x + dx * GPUIMotion.proof, y + dy * GPUIMotion.proof, bend: bend), paces: [(x, dx), (y, dy)])
    }

    func testAMotionNamesTheNumbersThatFollowThePaces() throws {
        let motion = try XCTUnwrap(motion())
        XCTAssertEqual(motion.paces, 2)
        XCTAssertEqual(motion.words, [2, 3])
        for (known, expected) in zip(motion.bases, [10.0, 0]) { XCTAssertEqual(known, expected, accuracy: 1e-12) }
        for (known, expected) in zip(motion.steps, [40.0, -5, 0, 2]) { XCTAssertEqual(known, expected, accuracy: 1e-12) }
    }

    func testWhatDoesNotFollowThePacesEvenlyIsRefused() {
        XCTAssertNil(motion(bend: 1))
        XCTAssertNil(motion(tag: 8))
        XCTAssertNil(motion(proof: []))
        XCTAssertNil(motion(proof: words(0, 0)))
    }

    func testAFlightEndsWithItsFirstPace() throws {
        let tracks = try XCTUnwrap(Tracks([track(.position, slide(.zero, SIMD4(100, 0, 0, 0))), track(.opacity, begin: 9.5, slide(.zero, .one))]))
        let paces = GPUIPaces()
        _ = shown(tracks, at: 10.2, paces)
        let motion = try XCTUnwrap(motion())
        let flight = GPUIFlight(paces.found, motion)
        XCTAssertEqual(flight.values(at: 10.2), paces.found.map(\.value))
        XCTAssertNotNil(flight.values(at: 10.49))
        XCTAssertNil(flight.values(at: 10.51))
        XCTAssertEqual(flight.takeMotion(), motion)
        XCTAssertNil(flight.takeMotion())
    }
}
#endif
