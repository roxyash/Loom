import CLoomHost
import Foundation
import LoomCore

@_silgen_name("loom_flight_pace")
private func loom_flight_pace(_ samples: UnsafePointer<Double>?, _ size: Int)
@_silgen_name("loom_flight_enter")
private func loom_flight_enter(_ numbers: UnsafePointer<Double>?, _ size: Int, _ count: UInt32) -> UInt32
@_silgen_name("loom_flight_await")
private func loom_flight_await(_ id: UInt32, _ wish: UInt32, _ later: UInt32, _ placed: Bool, _ numbers: UnsafePointer<Float>?, _ size: Int, _ tint: UInt32, _ count: UInt32)
@_silgen_name("loom_flight_ask")
private func loom_flight_ask(_ ask: @convention(c) (UInt32) -> UInt32)
@_silgen_name("loom_flight_leave")
private func loom_flight_leave(_ count: UInt32)
@_silgen_name("loom_flight_count")
private func loom_flight_count() -> UInt32
@_silgen_name("loom_flight_fate")
private func loom_flight_fate(_ owner: UInt32) -> UInt32
@_silgen_name("loom_flight_asks")
private func loom_flight_asks()
@_silgen_name("loom_flight_fade")
private func loom_flight_fade(_ item: UInt32)
@_silgen_name("loom_flight_until")
private func loom_flight_until(_ time: Double)
@_silgen_name("loom_flight_hold")
private func loom_flight_hold(_ why: UInt32)
@_silgen_name("loom_flight_refuse")
private func loom_flight_refuse(_ why: UInt32)
@_silgen_name("loom_flight_shift")
private func loom_flight_shift(_ owner: UInt32, _ by: Double)
@_silgen_name("loom_flight_postpone")
private func loom_flight_postpone(_ count: UInt32)
@_silgen_name("loom_flight_late")
private func loom_flight_late(_ paint: @convention(c) (UInt32) -> Void)
@_silgen_name("loom_flight_reach")
private func loom_flight_reach(_ up: Double, _ down: Double)
@_silgen_name("loom_flight_slide")
private func loom_flight_slide(_ owner: UInt32, _ by: Double, _ knob: UInt32, _ knobBy: Double, _ at: Double)
@_silgen_name("loom_flight_slid")
private func loom_flight_slid() -> UInt32
@_silgen_name("loom_flight_close")
private func loom_flight_close(_ progress: @convention(c) (Double, UnsafeMutablePointer<Double>?, UInt32) -> Bool)

final class Places {
    static let isOn = ProcessInfo.processInfo.environment["LOOM_FLIGHT"] == "5"
    private static let isLate = ProcessInfo.processInfo.environment["LOOM_FLIGHT_LATE"] != nil
    private static let samples = isLate ? 1 : 11
    private static var paints: ((Int) -> Void)?
    var paints: ((Int) -> Void)?
    private var postponed: [UInt32] = []
    private var resumed: UInt32?
    private static let isEarly = ProcessInfo.processInfo.environment["LOOM_FLIGHT_EARLY"] != nil
    private static let isLazy = ProcessInfo.processInfo.environment["LOOM_FLIGHT_LAZY"] != nil
    private static var callers: Set<Int> = []
    private static let splices = ProcessInfo.processInfo.environment["LOOM_FLIGHT_SPLICE"] != nil
    private static var paces: [Pace] = []
    private static var wishes: [(name: String, size: CGSize, look: Look?)] = []
    private var later: (look: Look, size: CGSize)?
    private static var host: ((String, CGSize) -> HostPicture?)?
    var sends: (String) -> Bool = { _ in false }
    private static var fades: [(starts: Double, ends: Double, ink: (Double) -> Ink)] = []
    private static let slides = ProcessInfo.processInfo.environment["LOOM_FLIGHT_WHEEL"] != nil
    private static var ticks: ((Double) -> Void)?
    private struct Slope {
        let element: Element
        let owner: UInt32
        let canvas: Canvas
        let first: CGPoint
        var offset: CGPoint
        var knob: Knob?
        var pins: [Pin] = []
        var list: (() -> [PinnedRow])?
    }
    private struct Pin {
        let owner: UInt32
        let row: Element
        let scale: Double
        var dy: CGFloat
    }
    private struct Knob {
        let owner: UInt32
        let canvas: Canvas
        let fade: Int
        let ink: (Double, Double) -> Ink
        var rect: CGRect
    }
    private var slopes: [ObjectIdentifier: Slope] = [:]
    var scroll: ObjectIdentifier?
    private var turns: [(element: Element, offset: CGPoint)] = []
    private var heading: (element: ObjectIdentifier, up: Double, down: Double, turn: Int)?
    private var time = 0.0
    private var isInside: [Bool] = []
    private var isPending = false
    private var entered: UInt32 = 0
    private var open: [UInt32] = []
    private var early: [(owner: UInt32, look: Look, size: CGSize)] = []
    private var flying: [(owner: UInt32, element: Element)] = []
    private var unseen: [(owner: UInt32, look: Look)] = []

    var isAhead: Bool { isInside.last == false }

    private static func came(_ owner: UInt32) -> Bool { loom_flight_fate(owner) & 1 != 0 }

    static func isUnseen(_ look: Look) -> Bool { look.ahead.map { $0 == .max || !came($0) } ?? false }

    func start(at time: Double, _ animations: Animations) {
        self.time = time
        let slid = Int(loom_flight_slid())
        if slid > 0, slid <= turns.count { animations.showed(turns[slid - 1].element, at: turns[slid - 1].offset) }
        if let heading, heading.turn <= slid { self.heading = nil }
        postponed.removeAll(keepingCapacity: true)
        turns.removeAll(keepingCapacity: true)
        slopes.removeAll(keepingCapacity: true)
        scroll = nil
        for tile in early where Self.came(tile.owner) { tile.look.asked = tile.size }
        for one in flying where loom_flight_fate(one.owner) & 2 != 0 { animations.land(one.element) }
        for one in unseen { one.look.ahead = Self.came(one.owner) ? nil : .max }
        early.removeAll(keepingCapacity: true)
        flying.removeAll(keepingCapacity: true)
        unseen.removeAll(keepingCapacity: true)
        (isInside, isPending, entered, open) = ([], false, 0, [])
        Self.paces.removeAll(keepingCapacity: true)
        Self.wishes.removeAll(keepingCapacity: true)
        Self.fades.removeAll(keepingCapacity: true)
    }

    private func index(_ pace: Pace) -> Double {
        let known = Self.isLazy ? Self.paces.lastIndex { $0 === pace || $0.start == pace.start && $0.curve == pace.curve } : Self.paces.firstIndex { $0 === pace }
        if let known { return Double(known) }
        let later: [Double] = (0..<Self.samples).map { pace.curve.progress(at: time + Double($0) / 30 - pace.start) }
        later.withUnsafeBufferPointer { loom_flight_pace($0.baseAddress, $0.count) }
        Self.paces.append(pace)
        return Double(Self.paces.count - 1)
    }

    var movesScrolls: Bool { Self.slides }

    var splicesPhotos: Bool { Self.splices }

    var count: UInt32 { loom_flight_count() }

    var paintsLate: Bool { Self.isLate }

    func postpone() {
        guard let owner = open.last else { return }
        postponed.append(owner)
        loom_flight_postpone(loom_flight_count())
    }

    func resume(_ index: Int, _ draw: () -> Void) {
        resumed = postponed[index]
        draw()
        resumed = nil
    }

    var hasSlid: Bool { !turns.isEmpty && loom_flight_slid() > 0 }

    func follows(_ clock: Clock) {
        if Self.slides { Self.ticks = { [weak clock] in clock?.advance(to: $0) } }
    }

    func slides(_ e: Element, at: Double) -> Bool {
        let id = ObjectIdentifier(e), length = Double(e.frame.height), limit = length / 2 - 60
        guard Self.slides, let slope = slopes[id], slope.element === e else { return refuse("1") }
        if !Self.isLate { heading = (id, e.scrollOffset.y < slope.offset.y ? limit : 0, e.scrollOffset.y > slope.offset.y ? limit : 0, .max) }
        guard abs(Double(e.scrollOffset.y - slope.first.y)) <= limit else { return refuse("4") }
        guard var knob = slope.knob else { return refuse("2") }
        guard let rect = Painter.scrollIndicator(e), rect.minX == knob.rect.minX, rect.size == knob.rect.size, e.scrollOffset.x == slope.offset.x else { return refuse("3") }
        let pins = slope.list?() ?? []
        guard pins.count == slope.pins.count, zip(pins, slope.pins).allSatisfy({ $0.row === $1.row }) else { return refuse("P") }
        for (index, pin) in pins.enumerated() where pin.dy != slope.pins[index].dy {
            loom_flight_shift(slope.pins[index].owner, Double(pin.dy - slope.pins[index].dy) * slope.pins[index].scale)
            slopes[id]?.pins[index].dy = pin.dy
        }
        func top(_ offset: CGPoint) -> Double { slope.canvas.scrolled(offset, slid: .zero).ty }
        func top(_ rect: CGRect) -> Double { Double(knob.canvas.t.apply(rect.origin).y) }
        loom_flight_slide(slope.owner, top(e.scrollOffset) - top(slope.offset), knob.owner, top(rect) - top(knob.rect), at)
        let ink = knob.ink
        Self.fades[knob.fade] = (at + 0.9, at + 1.2, { ink(at, $0) })
        knob.rect = rect
        slopes[id]?.offset = e.scrollOffset
        slopes[id]?.knob = knob
        turns.append((e, e.scrollOffset))
        heading?.turn = turns.count
        return true
    }

    func pins(_ pin: PinnedRow, _ c: Canvas) {
        if let scroll { slopes[scroll]?.pins.append(Pin(owner: entered, row: pin.row, scale: c.t.magnitude, dy: pin.dy)) }
        _ = enter(c.t, .zero, .zero, nil, lasts: true)
    }

    func pinned(in list: Element, _ pins: @escaping () -> [PinnedRow]) {
        guard let scroll else { return }
        slopes[scroll]?.list = pins
    }

    func bar(_ e: Element, _ c: Canvas, _ rect: CGRect, at: Double, _ ink: @escaping (Double, Double) -> Ink, _ draw: () -> Void) {
        let owner = entered, fade = Self.fades.count
        _ = enter(Affine.translation(rect.minX.native, rect.minY.native).then(c.t), CGRect(origin: .zero, size: rect.size), rect, nil, lasts: true)
        fades(from: at + 0.9, to: at + 1.2, { ink(at, $0) }, draw)
        leave()
        if Self.fades.count > fade { slopes[ObjectIdentifier(e)]?.knob = Knob(owner: owner, canvas: c, fade: fade, ink: ink, rect: rect) }
    }

    func enter(_ e: Element, _ outer: Canvas, _ inner: Affine, slid: (from: CGPoint, to: CGPoint, pace: Pace)?) {
        let id = ObjectIdentifier(e)
        if let heading, heading.element == id {
            loom_flight_reach(heading.up, heading.down)
            self.heading = nil
        }
        scroll = id
        slopes[id] = slopes[id] == nil ? Slope(element: e, owner: entered, canvas: outer, first: e.scrollOffset, offset: e.scrollOffset) : nil
        enter(inner, slid: slid)
    }

    func enter(_ inner: Affine, slid: (from: CGPoint, to: CGPoint, pace: Pace)?) {
        func turned(_ point: CGPoint) -> CGPoint { CGPoint(x: -point.x, y: -point.y) }
        _ = enter(inner, .zero, .zero, (center: slid.map { (from: turned($0.from), to: turned($0.to), pace: $0.pace) }, size: nil), lasts: true)
    }

    func enter(_ t: Affine, _ bounds: CGRect, _ frame: CGRect, _ legs: Animations.Legs?, of element: Element? = nil, within margin: Double? = nil, cuts: Bool = false, snaps: Bool = false, lasts: Bool = false, style: Int = 0) -> Bool {
        if let owner = resumed {
            resumed = nil
            isInside.append(false)
            open.append(owner)
            isPending = margin != nil
            return true
        }
        let at = t.apply(CGPoint.zero)
        let flags: Int = (cuts ? 1 : 0) + (snaps ? 2 : 0) + (lasts ? 4 : 0) + style * 8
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
        if let element, legs != nil { flying.append((entered, element)) }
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

    func expects(_ id: UInt32, _ c: Canvas, _ rect: CGRect, _ radii: Radii, fills: Bool, tint: Ink?, wish: UInt32 = 0, later: UInt32 = 0, placed: Bool = false) {
        let (r, round) = c.shaped(rect, radii)
        guard r.width > 0, r.height > 0 else { return }
        let numbers = [r.left, r.top, r.width, r.height, round.tl, round.tr, round.br, round.bl, c.alpha, max(1, 1 / c.t.magnitude), fills ? 1 : 0].map { Float($0) }
        numbers.withUnsafeBufferPointer { loom_flight_await(id, wish, later, placed, $0.baseAddress, $0.count, tint?.packed ?? 0, loom_flight_count() - (placed ? 1 : 0)) }
    }

    func postpones(_ name: String, _ size: CGSize, from host: ((String, CGSize) -> HostPicture?)?, _ c: Canvas, _ rect: CGRect, _ radii: Radii, fills: Bool, tint: Ink?) -> Bool {
        guard Self.splices, isAhead, fills, sends(name) else { return false }
        Self.host = host
        Self.wishes.append((name, size, nil))
        let wish = UInt32(Self.wishes.count)
        expects(0, c, rect, radii, fills: fills, tint: tint, wish: wish, later: grown(name))
        return true
    }

    private func grown(_ name: String) -> UInt32 {
        guard let later else { return 0 }
        self.later = nil
        Self.wishes.append((name, later.size, later.look))
        return UInt32(Self.wishes.count)
    }

    func swaps(_ id: UInt32, _ name: String, from host: ((String, CGSize) -> HostPicture?)?, _ c: Canvas, _ rect: CGRect, _ radii: Radii, fills: Bool, tint: Ink?, placed: Bool) {
        let isOurs = Self.splices && fills && sends(name)
        if isOurs { Self.host = host }
        let later = isOurs ? grown(name) : 0
        if !placed || later > 0 { expects(placed ? 0 : id, c, rect, radii, fills: fills, tint: tint, later: later, placed: placed) }
    }

    func asking(_ look: Look, settling size: CGSize?, _ draw: () -> Void) {
        later = size.map { (look, $0) }
        draw()
        if later != nil { asksAgain() }
        later = nil
    }

    func asksEarly(_ look: Look, _ size: CGSize) {
        if Self.isEarly { return look.asked = size }
        if let owner = open.last { early.append((owner, look, size)) }
    }

    func fades(from starts: Double, to ends: Double, _ ink: @escaping (Double) -> Ink, _ draw: () -> Void) {
        let item = loom_flight_count()
        draw()
        guard loom_flight_count() == item + 1 else { return hold("o") }
        Self.fades.append((starts, ends, ink))
        loom_flight_fade(item)
    }

    func asksAgain() { loom_flight_asks() }

    func hides(_ look: Look) {
        guard isAhead, let owner = open.last else { return look.ahead = nil }
        look.ahead = owner
        unseen.append((owner, look))
    }

    func wake(in seconds: Double, line: Int) {
        if Self.callers.insert(line).inserted { FileHandle.standardError.write(Data("wake \(line) \(seconds)\n".utf8)) }
        if seconds > 0.02 { loom_flight_until(time + seconds) } else { hold("o") }
    }

    func hold(_ why: Unicode.Scalar) { loom_flight_hold(why.value) }

    func refuse(_ why: Unicode.Scalar) -> Bool {
        loom_flight_refuse(why.value)
        return false
    }

    func finish() {
        if Self.isLate {
            Self.paints = paints
            loom_flight_late { Places.paints?(Int($0)) }
        }
        loom_flight_ask { wish in
            let wanted = Places.wishes[Int(wish) - 1]
            wanted.look?.asked = wanted.size
            return Places.host?(wanted.name, wanted.size)?.id ?? 0
        }
        loom_flight_close { time, out, count in
            Places.ticks?(time)
            guard let out, Int(count) == Places.paces.count + Places.fades.count else { return false }
            for index in Places.paces.indices { out[index] = Places.paces[index].progress(at: time) }
            for (index, fade) in Places.fades.enumerated() { out[Places.paces.count + index] = Double(fade.ink(time).packed) }
            return Places.paces.contains { !$0.isOver(at: time) } || Places.fades.contains { ($0.starts..<$0.ends).contains(time) }
        }
    }
}
