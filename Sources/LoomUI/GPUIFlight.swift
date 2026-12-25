#if (DEBUG || LOOM_BENCH) && os(macOS)
import Foundation

final class GPUIFlight {
    struct Words {
        var values: ContiguousArray<Double>
        var exact: ContiguousArray<Bool>
    }

    struct Patch {
        var word: Int
        var base: Double
        var steps: [Double]
    }

    struct Motion {
        var paces: Int
        var patches: [Patch]
    }

    private struct Pace {
        let state: GPUILayerState
        let track: GPUILayerTracks.Track
        let axis: Int?
        let value: Double
    }

    enum Mode { case off, collect, nudge(Int, Double), nudgeAll(Double) }

    static let enabled = ProcessInfo.processInfo.environment["LOOM_FLIGHT"] != nil
    static let isLogged = ProcessInfo.processInfo.environment["LOOM_FLIGHT_LOG"] != nil
    static var mode = Mode.off
    static var isForeign = false
    static weak var reading: GPUILayerState?
    private static var paces: [Pace] = []

    static func collect() {
        paces.removeAll(keepingCapacity: true)
        isForeign = false
        mode = .collect
    }

    private static func shift(_ value: Double, of track: GPUILayerTracks.Track, axis: Int?) -> Double {
        let index = paces.firstIndex {
            $0.value == value && $0.axis == axis && $0.track.timing.begin == track.timing.begin && $0.track.timing.duration == track.timing.duration
        }
        switch mode {
        case .off: return value
        case .collect:
            if index == nil, let reading { paces.append(Pace(state: reading, track: track, axis: axis, value: value)) }
            return value
        case let .nudge(chosen, step): return index == chosen ? value + step : value
        case let .nudgeAll(step): return index == nil ? value : value + step
        }
    }

    static func part(_ part: Double, of track: GPUILayerTracks.Track) -> Double {
        if case .off = mode { return part }
        return shift(part, of: track, axis: nil)
    }

    static func value(_ value: SIMD4<Double>, of track: GPUILayerTracks.Track, among values: [SIMD4<Double>]) -> SIMD4<Double> {
        if case .off = mode { return value }
        var moved = value
        for axis in 0 ..< 4 where values.contains(where: { $0[axis] != values[0][axis] }) {
            moved[axis] = shift(value[axis], of: track, axis: axis)
        }
        return moved
    }

    static func learned(from rest: Words, _ walk: (Mode) -> Words) -> GPUIFlight? {
        defer { mode = .off }
        let paces = paces, count = rest.values.count
        guard !isForeign, !paces.isEmpty, paces.count <= 6 else { return failed("paces \(paces.count) foreign \(isForeign)") }
        var moved: [Words] = []
        for index in paces.indices {
            let next = walk(.nudge(index, 1))
            guard next.values.count == count, next.exact == rest.exact else { return failed("shape") }
            moved.append(next)
        }
        let proof = walk(.nudgeAll(0.37))
        guard proof.values.count == count, proof.exact == rest.exact else { return failed("proof shape") }
        var patches: [Patch] = []
        for word in 0 ..< count {
            let base = rest.values[word]
            if rest.exact[word] {
                for next in moved where next.values[word] != base { return failed("word \(word)") }
                continue
            }
            var steps = [Double](repeating: 0, count: paces.count), known = base, start = base, moves = false
            for index in paces.indices {
                let step = moved[index].values[word] - base
                guard abs(step) > 1e-9 else { continue }
                steps[index] = step
                moves = true
                known += step * 0.37
                start -= step * paces[index].value
            }
            guard abs(known - proof.values[word]) <= 2e-6 * max(1, abs(known)) else { return failed("bent word \(word) \(known) \(proof.values[word])") }
            if moves { patches.append(Patch(word: word, base: start, steps: steps)) }
        }
        return GPUIFlight(paces, Motion(paces: paces.count, patches: patches), rest)
    }

    private static func failed(_ reason: String) -> GPUIFlight? {
        if isLogged { FileHandle.standardError.write(Data("flight failed: \(reason)\n".utf8)) }
        return nil
    }

    private let paces: [Pace]
    private let motion: Motion
    private let rest: Words
    private var isSent = false
    static let isChecked = ProcessInfo.processInfo.environment["LOOM_FLIGHT_CHECK"] != nil
    private static var checked = (frames: 0, words: 0, unequal: 0, wrongShape: 0, largest: 0.0)

    func check(_ fresh: Words, at values: [Double]) {
        Self.checked.frames += 1
        defer { FileHandle.standardError.write(Data("flight check \(Self.checked)\n".utf8)) }
        guard fresh.exact == rest.exact else { return Self.checked.wrongShape += 1 }
        var known = rest.values
        for patch in motion.patches { known[patch.word] = zip(patch.steps, values).reduce(patch.base) { $0 + $1.0 * $1.1 } }
        Self.checked.words += known.count
        for word in known.indices where fresh.exact[word] ? known[word] != fresh.values[word] : Float(known[word]) != Float(fresh.values[word]) {
            Self.checked.unequal += 1
            Self.checked.largest = max(Self.checked.largest, abs(known[word] - fresh.values[word]))
        }
    }

    private init(_ paces: [Pace], _ motion: Motion, _ rest: Words) {
        self.rest = rest
        self.paces = paces
        self.motion = motion
        if Self.isLogged { FileHandle.standardError.write(Data("flight: paces \(paces.count) patches \(motion.patches.count)\n".utf8)) }
    }

    func values(at now: Double, in mirror: GPUIMirror) -> [Double]? {
        var values: [Double] = []
        for pace in paces {
            guard let value = pace.track.pace(at: pace.state.time(in: mirror, at: now), axis: pace.axis) else { return nil }
            values.append(value)
        }
        return values
    }

    func takeMotion() -> Motion? {
        defer { isSent = true }
        return isSent ? nil : motion
    }
}
#endif
