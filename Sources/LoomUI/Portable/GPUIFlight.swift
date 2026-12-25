#if DEBUG || LOOM_BENCH || LOOM_PORTABLE
import Foundation

struct GPUIClock {
    var host = 0.0
    var local = 0.0
    var rate = 1.0

    func time(at now: Double) -> Double { GPUIMirrorStatePolicy.clockValue(local: local, host: host, rate: rate, now: now) }
}

struct GPUIPace {
    let track: GPUILayerTracks.Track
    let axis: Int?
    let clock: GPUIClock
    let value: Double
    let step: Double

    func value(at now: Double) -> Double? { track.pace(at: clock.time(at: now), axis: axis) }
}

final class GPUIPaces {
    enum Trial: Equatable { case rest, one(Int), all }

    static let limit = 6
    private(set) var found: [GPUIPace] = []
    private(set) var isRefused = false
    var trial = Trial.rest
    var clock = GPUIClock()

    func refuse() { isRefused = true }

    func last(until time: Double) -> Bool { found.allSatisfy { $0.value(at: time) != nil } }

    func moved(_ value: Double, between ends: [Double], by track: GPUILayerTracks.Track, axis: Int? = nil) -> Double {
        guard let index = found.firstIndex(where: { $0.value == value && $0.axis == axis && $0.track.keepsPace(with: track) }) else {
            guard trial == .rest, found.count < Self.limit, let end = ends.max(by: { abs($0 - value) < abs($1 - value) }) else {
                refuse()
                return value
            }
            found.append(GPUIPace(track: track, axis: axis, clock: clock, value: value, step: (end - value) / 2))
            return value
        }
        switch trial {
        case .rest: return value
        case let .one(chosen): return index == chosen ? value + found[index].step : value
        case .all: return value + found[index].step * GPUIMotion.proof
        }
    }
}

enum GPUIWideWord: Equatable {
    case exact(UInt32)
    case scalar(Double)
}

struct GPUIMotion: Equatable {
    static let proof = 0.6
    private static let tolerance = 1.0 / 4096

    let paces: Int
    private(set) var words: [Int] = []
    private(set) var bases: [Double] = []
    private(set) var steps: [Double] = []

    init?(_ rest: ContiguousArray<GPUIWideWord>, trials: [ContiguousArray<GPUIWideWord>], proof: ContiguousArray<GPUIWideWord>,
          paces: [(value: Double, step: Double)]) {
        self.paces = paces.count
        guard trials.count == paces.count, proof.count == rest.count, trials.allSatisfy({ $0.count == rest.count }) else { return nil }
        for index in rest.indices {
            guard case let .scalar(value) = rest[index] else {
                guard proof[index] == rest[index], trials.allSatisfy({ $0[index] == rest[index] }) else { return nil }
                continue
            }
            guard case let .scalar(proven) = proof[index] else { return nil }
            let first = steps.count
            var base = value, expected = value
            for (trial, pace) in zip(trials, paces) {
                guard case let .scalar(moved) = trial[index] else { return nil }
                let change = abs(moved - value) > 1e-9 ? moved - value : 0, step = change / pace.step
                steps.append(step)
                base -= step * pace.value
                expected += change * Self.proof
            }
            guard abs(expected - proven) <= Self.tolerance else { return nil }
            if steps[first...].allSatisfy({ $0 == 0 }) {
                steps.removeSubrange(first...)
            } else {
                words.append(index)
                bases.append(base)
            }
        }
    }
}

final class GPUIFlight {
    private let paces: [GPUIPace]
    private var motion: GPUIMotion?

    init(_ paces: [GPUIPace], _ motion: GPUIMotion) {
        self.paces = paces
        self.motion = motion
    }

    func values(at now: Double) -> [Double]? {
        var values: [Double] = []
        values.reserveCapacity(paces.count)
        for pace in paces {
            guard let value = pace.value(at: now) else { return nil }
            values.append(value)
        }
        return values
    }

    func takeMotion() -> GPUIMotion? {
        defer { motion = nil }
        return motion
    }
}
#endif
