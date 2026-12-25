import CLoomHost
import Foundation
import LoomCore

@_silgen_name("loom_flight_pace")
private func loom_flight_pace(_ samples: UnsafePointer<Double>?, _ size: Int)
@_silgen_name("loom_flight_enter")
private func loom_flight_enter(_ numbers: UnsafePointer<Double>?, _ size: Int, _ count: UInt32) -> UInt32
@_silgen_name("loom_flight_await")
private func loom_flight_await(_ id: UInt32, _ wish: UInt32, _ numbers: UnsafePointer<Float>?, _ size: Int, _ tint: UInt32, _ count: UInt32)
@_silgen_name("loom_flight_ask")
private func loom_flight_ask(_ ask: @convention(c) (UInt32) -> UInt32)
@_silgen_name("loom_flight_leave")
private func loom_flight_leave(_ count: UInt32)
@_silgen_name("loom_flight_count")
private func loom_flight_count() -> UInt32
@_silgen_name("loom_flight_came")
private func loom_flight_came(_ owner: UInt32) -> Bool
@_silgen_name("loom_flight_until")
private func loom_flight_until(_ time: Double)
@_silgen_name("loom_flight_hold")
private func loom_flight_hold(_ why: UInt32)
@_silgen_name("loom_flight_close")
private func loom_flight_close(_ progress: @convention(c) (Double, UnsafeMutablePointer<Double>?, UInt32) -> Bool)

final class Places {
    static let isOn = ProcessInfo.processInfo.environment["LOOM_FLIGHT"] == "5"
    private static let samples = 11
    private static let isEarly = ProcessInfo.processInfo.environment["LOOM_FLIGHT_EARLY"] != nil
    private static var callers: Set<Int> = []
    private static let splices = ProcessInfo.processInfo.environment["LOOM_FLIGHT_SPLICE"] != nil
    private static var paces: [Pace] = []
    private static var wishes: [(name: String, size: CGSize)] = []
    private static var host: ((String, CGSize) -> HostPicture?)?
    var sends: (String) -> Bool = { _ in false }
    private var time = 0.0
    private var isInside: [Bool] = []
    private var isPending = false
    private var entered: UInt32 = 0
    private var open: [UInt32] = []
    private var early: [(owner: UInt32, look: Look, size: CGSize)] = []

    var isAhead: Bool { isInside.last == false }

    func start(at time: Double) {
        self.time = time
        for tile in early where loom_flight_came(tile.owner) { tile.look.asked = tile.size }
        early.removeAll(keepingCapacity: true)
        (isInside, isPending, entered, open) = ([], false, 0, [])
        Self.paces.removeAll(keepingCapacity: true)
        Self.wishes.removeAll(keepingCapacity: true)
    }

    private func index(_ pace: Pace) -> Double {
        if let known = Self.paces.firstIndex(where: { $0 === pace }) { return Double(known) }
        let later: [Double] = (0..<Self.samples).map { pace.curve.progress(at: time + Double($0) / 30 - pace.start) }
        later.withUnsafeBufferPointer { loom_flight_pace($0.baseAddress, $0.count) }
        Self.paces.append(pace)
        return Double(Self.paces.count - 1)
    }

    func enter(_ inner: Affine, slid: (from: CGPoint, to: CGPoint, pace: Pace)?) {
        func turned(_ point: CGPoint) -> CGPoint { CGPoint(x: -point.x, y: -point.y) }
        _ = enter(inner, .zero, .zero, (center: slid.map { (from: turned($0.from), to: turned($0.to), pace: $0.pace) }, size: nil))
    }

    func enter(_ t: Affine, _ bounds: CGRect, _ frame: CGRect, _ legs: Animations.Legs?, within margin: Double? = nil, cuts: Bool = false, snaps: Bool = false, style: Int = 0) -> Bool {
        let at = t.apply(CGPoint.zero)
        let flags: Int = (cuts ? 1 : 0) + (snaps ? 2 : 0) + style * 4
        var numbers: [Double] = [Double(at.x), Double(at.y), Double(frame.midX), Double(frame.midY), Double(frame.midX), Double(frame.midY), -1,
                       Double(bounds.width), Double(bounds.height), Double(bounds.width), Double(bounds.height), -1,
                       margin ?? -1, Double(flags), Double(Self.samples)]
        if let center = legs?.center {
            (numbers[2], numbers[3], numbers[4], numbers[5], numbers[6]) = (Double(center.from.x), Double(center.from.y), Double(center.to.x), Double(center.to.y), index(center.pace))
        }
        if let size = legs?.size {
            (numbers[7], numbers[8], numbers[9], numbers[10], numbers[11]) = (Double(size.from.width), Double(size.from.height), Double(size.to.width), Double(size.to.height), index(size.pace))
        }
        let answer = numbers.withUnsafeBufferPointer { loom_flight_enter($0.baseAddress, $0.count, loom_flight_count()) }
        isInside.append(answer & 2 != 0)
        open.append(entered)
        entered += 1
        isPending = margin != nil
        return answer & 1 != 0
    }

    func take() -> Bool {
        defer { isPending = false }
        return isPending
    }

    func leave() {
        isInside.removeLast()
        open.removeLast()
        isPending = false
        loom_flight_leave(loom_flight_count())
    }

    func expects(_ id: UInt32, _ c: Canvas, _ rect: CGRect, _ radii: Radii, fills: Bool, tint: Ink?, wish: UInt32 = 0) {
        let (r, round) = c.shaped(rect, radii)
        guard r.width > 0, r.height > 0 else { return }
        let numbers = [r.left, r.top, r.width, r.height, round.tl, round.tr, round.br, round.bl, c.alpha, max(1, 1 / c.t.magnitude), fills ? 1 : 0].map { Float($0) }
        numbers.withUnsafeBufferPointer { loom_flight_await(id, wish, $0.baseAddress, $0.count, tint?.packed ?? 0, loom_flight_count()) }
    }

    func postpones(_ name: String, _ size: CGSize, from host: ((String, CGSize) -> HostPicture?)?, _ c: Canvas, _ rect: CGRect, _ radii: Radii, fills: Bool, tint: Ink?) -> Bool {
        guard Self.splices, isAhead, fills, sends(name) else { return false }
        Self.host = host
        Self.wishes.append((name, size))
        expects(0, c, rect, radii, fills: fills, tint: tint, wish: UInt32(Self.wishes.count))
        return true
    }

    func asksEarly(_ look: Look, _ size: CGSize) {
        if Self.isEarly { return look.asked = size }
        if let owner = open.last { early.append((owner, look, size)) }
    }

    func wake(in seconds: Double, line: Int) {
        if Self.callers.insert(line).inserted { FileHandle.standardError.write(Data("wake \(line) \(seconds)\n".utf8)) }
        if seconds > 0.02 { loom_flight_until(time + seconds) } else { hold("o") }
    }

    func hold(_ why: Unicode.Scalar) { loom_flight_hold(why.value) }

    func finish() {
        loom_flight_ask { wish in
            let wanted = Places.wishes[Int(wish) - 1]
            return Places.host?(wanted.name, wanted.size)?.id ?? 0
        }
        loom_flight_close { time, out, count in
            guard let out, Int(count) <= Places.paces.count else { return false }
            for index in 0..<Int(count) { out[index] = Places.paces[index].progress(at: time) }
            return Places.paces.contains { !$0.isOver(at: time) }
        }
    }
}
