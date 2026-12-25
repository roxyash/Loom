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
        var step: Double { axis == nil ? (1 - value) / 2 : 16 }
    }

    enum Mode { case off, free, collect, nudge(Int), nudgeAll }

    static var isFree: Bool {
        if case .off = mode { return false }
        return true
    }

    static let enabled = ProcessInfo.processInfo.environment["LOOM_FLIGHT"] != nil
    final class Nowhere: GPUIDisplaySink {
        func begin(sequence: UInt64, time: Double) {}
        func register(_ image: GPUIImageUpload) {}
        func register(path: GPUIResource, commands: [GPUIPathCommand]) {}
        func draw(_ item: GPUIItem) {}
        func release(image: GPUIResource) {}
        func release(path: GPUIResource) {}
        func end() {}
    }

    static let comparesCarry = ProcessInfo.processInfo.environment["LOOM_CARRY_CHECK"] != nil
    static var fixedNow: Double?
    private static var compared = (frames: 0, words: 0, wrongShape: 0, otherExact: 0, unequal: 0, over: 0, largest: 0.0)

    static func compare(_ own: Words, with other: Words) {
        compared.frames += 1
        defer { FileHandle.standardError.write(Data("carry check \(compared)\n".utf8)) }
        guard own.exact == other.exact else { return compared.wrongShape += 1 }
        compared.words += own.values.count
        for word in own.values.indices {
            if own.exact[word] {
                if own.values[word] != other.values[word] { compared.otherExact += 1 }
                continue
            }
            let gap = abs(own.values[word] - other.values[word])
            if Float(own.values[word]) != Float(other.values[word]) { compared.unequal += 1 }
            if gap > 1e-6 { compared.over += 1 }
            compared.largest = max(compared.largest, gap)
        }
    }

    static func flattened(_ items: [GPUIItem]) -> [GPUIItem] {
        var flat: [GPUIItem] = [], stack: [CGPoint?] = [], shift = CGPoint.zero, turned = 0
        for item in items {
            var item = item
            switch item {
            case var .pushTransform(transform):
                let isShift = transform.a == 1 && transform.b == 0 && transform.c == 0 && transform.d == 1 && turned == 0
                stack.append(isShift ? CGPoint(x: transform.tx, y: transform.ty) : nil)
                if isShift {
                    shift.x += transform.tx
                    shift.y += transform.ty
                    continue
                }
                if turned == 0 {
                    transform.tx += shift.x
                    transform.ty += shift.y
                    item = .pushTransform(transform)
                }
                turned += 1
            case .popTransform:
                if let own = stack.removeLast() {
                    shift.x -= own.x
                    shift.y -= own.y
                    continue
                }
                turned -= 1
            case var .quad(quad) where turned == 0:
                quad.rect = quad.rect.offsetBy(dx: shift.x, dy: shift.y)
                item = .quad(quad)
            case var .image(image) where turned == 0:
                image.rect = image.rect.offsetBy(dx: shift.x, dy: shift.y)
                item = .image(image)
            case var .text(run) where turned == 0:
                run.rect = run.rect.offsetBy(dx: shift.x, dy: shift.y)
                item = .text(run)
            case var .gradient(gradient) where turned == 0:
                gradient.rect = gradient.rect.offsetBy(dx: shift.x, dy: shift.y)
                item = .gradient(gradient)
            case var .backdrop(backdrop) where turned == 0:
                backdrop.rect = backdrop.rect.offsetBy(dx: shift.x, dy: shift.y)
                item = .backdrop(backdrop)
            case let .pushClip(rect, radii) where turned == 0:
                item = .pushClip(rect.offsetBy(dx: shift.x, dy: shift.y), radii)
            default: break
            }
            flat.append(item)
        }
        return flat
    }

    static var carries = ProcessInfo.processInfo.environment["LOOM_CARRY"] != nil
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
        case .off, .free: return value
        case .collect:
            if index == nil, let reading { paces.append(Pace(state: reading, track: track, axis: axis, value: value)) }
            return value
        case let .nudge(chosen): return index == chosen ? value + paces[chosen].step : value
        case .nudgeAll: return index.map { value + paces[$0].step * 0.6 } ?? value
        }
    }

    static func part(_ part: Double, of track: GPUILayerTracks.Track, moves: Bool) -> Double {
        if case .off = mode { return part }
        guard moves else { return part }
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
        guard !isForeign, !paces.isEmpty, paces.count <= 6, paces.allSatisfy({ abs($0.step) > 0.01 }) else { return failed("paces \(paces.count) foreign \(isForeign)") }
        var moved: [Words] = []
        for index in paces.indices {
            let next = walk(.nudge(index))
            guard next.values.count == count, next.exact == rest.exact else { return failed("shape") }
            moved.append(next)
        }
        let proof = walk(.nudgeAll)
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
                let change = moved[index].values[word] - base, step = change / paces[index].step
                guard abs(change) > 1e-9 else { continue }
                steps[index] = step
                moves = true
                known += change * 0.6
                start -= step * paces[index].value
            }
            guard abs(known - proof.values[word]) <= 1.0 / 4096 else { return failed("bent word \(word) \(known) \(proof.values[word])") }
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
