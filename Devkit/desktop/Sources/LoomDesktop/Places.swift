import CLoomHost
import Foundation
import LoomCore

@_silgen_name("loom_flight_pace")
private func loom_flight_pace(_ progress: Double)
@_silgen_name("loom_flight_enter")
private func loom_flight_enter(_ x: Double, _ y: Double, _ across: Double, _ down: Double, _ wide: Double, _ high: Double, _ margin: Double, _ flags: UInt32) -> UInt32
@_silgen_name("loom_flight_fly")
private func loom_flight_fly(_ owner: UInt32, _ across: Double, _ down: Double, _ toAcross: Double, _ toDown: Double, _ center: UInt32, _ wide: Double, _ high: Double, _ toWide: Double, _ toHigh: Double, _ size: UInt32)
@_silgen_name("loom_flight_open")
private func loom_flight_open(_ build: @convention(c) () -> Void)
@_silgen_name("loom_flight_ready")
private func loom_flight_ready()
@_silgen_name("loom_flight_await")
private func loom_flight_await(_ id: UInt32, _ wish: UInt32, _ later: UInt32, _ placed: Bool, _ x: Float, _ y: Float, _ w: Float, _ h: Float, _ a: Float, _ b: Float, _ c: Float, _ d: Float, _ opacity: Float, _ grows: Float,
                               _ fills: Bool, _ tint: UInt32, _ count: UInt32)
@_silgen_name("loom_flight_ask")
private func loom_flight_ask(_ ask: @convention(c) (UInt32) -> UInt32)
@_silgen_name("loom_flight_leave")
private func loom_flight_leave()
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
private func loom_flight_postpone()
@_silgen_name("loom_flight_late")
private func loom_flight_late(_ paint: @convention(c) (UInt32, UInt32) -> Void)
@_silgen_name("loom_flight_owners")
private func loom_flight_owners() -> UInt32
@_silgen_name("loom_flight_view")
private func loom_flight_view(_ sides: UnsafeMutablePointer<Double>?, _ size: Int)
@_silgen_name("loom_flight_begin")
private func loom_flight_begin()
@_silgen_name("loom_flight_end")
private func loom_flight_end(_ rests: Bool)
@_silgen_name("loom_flight_again")
private func loom_flight_again(_ paint: @convention(c) (UInt32, Double) -> Bool)
@_silgen_name("loom_flight_slide")
private func loom_flight_slide(_ owner: UInt32, _ by: Double, _ knob: UInt32, _ knobBy: Double, _ at: Double)
@_silgen_name("loom_flight_slid")
private func loom_flight_slid() -> UInt32
@_silgen_name("loom_flight_close")
private func loom_flight_close(_ progress: @convention(c) (Double, UnsafeMutablePointer<Double>?, UInt32) -> Bool)

final class Places {
    static let isOn = ProcessInfo.processInfo.environment["LOOM_FLIGHT"] == "5"
    private static var paints: ((Int, UInt32) -> Void)?
    var paints: ((Int, UInt32) -> Void)?
    static let keepsRows = isOn && ProcessInfo.processInfo.environment["LOOM_FLIGHT_ROWS"] != nil
    private var sides = [0.0, 0.0, 0.0, 0.0]
    private var resumed: UInt32?
    private var isResuming = false
    static let repaints = ProcessInfo.processInfo.environment["LOOM_FLIGHT_PARTS"] != nil
    private(set) static var isRepainting = false
    private static var paintsAgain: ((Int, Double) -> Bool)?
    var paintsAgain: ((Int, Double) -> Bool)?
    private var isRestless = false
    private var now = 0.0
    private static var callers: Set<Int> = []
    private static let splices = ProcessInfo.processInfo.environment["LOOM_FLIGHT_SPLICE"] != nil
    private static var paces: [Pace] = []
    private static var rounds = 0
    private var round = 0
    private let repaints = Places.repaints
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
    private var time = 0.0
    private struct Open {
        let owner: UInt32
        let isInside: Bool
        let view: Area
        var isPending: Bool
    }
    struct Slide {
        let from: CGPoint
        let to: CGPoint
        let pace: Pace
    }
    private struct Flight {
        let owner: UInt32
        let element: Element
        let slide: Slide?
    }
    private var open: [Open] = []
    private var ground = (isInside: true, view: Area.nowhere)
    private var animations: Animations?
    private static var builds: (() -> Void)?
    private var entered: UInt32 { loom_flight_owners() }
    private var early: [(owner: UInt32, look: Look, size: CGSize)] = []
    private var flying: [Flight] = []
    private var unseen: [(owner: UInt32, look: Look)] = []

    var isAhead: Bool { open.last?.isInside == false }

    private static func came(_ owner: UInt32) -> Bool { loom_flight_fate(owner) & 1 != 0 }

    static func isUnseen(_ look: Look) -> Bool { look.ahead.map { $0 == .max || !came($0) } ?? false }

    func start(at time: Double, _ animations: Animations, _ view: Area) {
        (self.time, now, isRestless, ground, self.animations) = (time, time, false, (true, view), animations)
        let slid = Int(loom_flight_slid())
        if slid > 0, slid <= turns.count { animations.showed(turns[slid - 1].element, at: turns[slid - 1].offset) }
        turns.removeAll(keepingCapacity: true)
        slopes.removeAll(keepingCapacity: true)
        scroll = nil
        for tile in early where Self.came(tile.owner) { tile.look.asked = tile.size }
        for one in flying where one.slide == nil && loom_flight_fate(one.owner) & 2 != 0 { animations.land(one.element) }
        for one in unseen { one.look.ahead = Self.came(one.owner) ? nil : .max }
        early.removeAll(keepingCapacity: true)
        flying.removeAll(keepingCapacity: true)
        unseen.removeAll(keepingCapacity: true)
        open.removeAll(keepingCapacity: true)
        Self.paces.removeAll(keepingCapacity: true)
        Self.rounds += 1
        round = Self.rounds
        Self.wishes.removeAll(keepingCapacity: true)
        Self.fades.removeAll(keepingCapacity: true)
    }

    func number(_ pace: Pace) -> UInt32 {
        if pace.entry.round != round { pace.entry = (round, UInt32(index(pace)) + 1) }
        return pace.entry.number
    }

    private func index(_ pace: Pace) -> Int {
        if let known = Self.paces.lastIndex(where: { $0 === pace || $0.start == pace.start && $0.curve == pace.curve }) { return known }
        loom_flight_pace(pace.curve.progress(at: time - pace.start))
        Self.paces.append(pace)
        return Self.paces.count - 1
    }

    var movesScrolls: Bool { Self.slides }

    var splicesPhotos: Bool { Self.splices }

    var count: UInt32 { loom_flight_count() }

    var view: Area { open.last?.view ?? ground.view }

    private var kept: Area {
        sides.withUnsafeMutableBufferPointer { loom_flight_view($0.baseAddress, $0.count) }
        return Area(left: sides[0], top: sides[1], right: sides[2], bottom: sides[3])
    }

    private func build() {
        for one in flying { fly(one) }
    }

    private func fly(_ one: Flight) {
        if let slide = one.slide {
            loom_flight_fly(one.owner, -slide.from.x.native, -slide.from.y.native, -slide.to.x.native, -slide.to.y.native, number(slide.pace), 0, 0, 0, 0, 0)
        } else if let course = animations?.course(one.element, number) {
            let center = course.center ?? (.zero, .zero, 0), size = course.size ?? (.zero, .zero, 0)
            loom_flight_fly(one.owner, center.from.x.native, center.from.y.native, center.to.x.native, center.to.y.native, center.pace, size.from.width.native, size.from.height.native, size.to.width.native, size.to.height.native, size.pace)
        }
    }

    var notes: Int { early.count + flying.count + unseen.count }

    func postpone() -> Bool {
        guard !open.isEmpty else { return false }
        loom_flight_postpone()
        return true
    }

    func resume(_ owner: UInt32, isRow: Bool, _ draw: () -> Void) {
        (isResuming, ground) = (true, (false, kept))
        if isRow {
            open.append(Open(owner: owner, isInside: false, view: ground.view, isPending: false))
            draw()
            leave()
        } else {
            resumed = owner
            draw()
            resumed = nil
        }
        isResuming = false
        if isRestless { hold("o") }
        isRestless = false
    }

    func begins() -> Bool {
        loom_flight_begin()
        defer { isRestless = false }
        return isRestless
    }

    func ends(_ outer: Bool) -> Bool {
        let registers = isRestless && !Self.isRepainting && !isResuming
        loom_flight_end(registers)
        isRestless = outer || isRestless && !registers
        return registers
    }

    func moves(_ isMoving: Bool) { isRestless = isRestless || isMoving }

    func culls() -> Bool {
        defer { isRestless = false }
        return !isRestless
    }

    func repaint(at now: Double, _ draw: () -> Void) -> Bool {
        (Self.isRepainting, self.now, isRestless, ground) = (true, now, false, (true, kept))
        draw()
        defer { (Self.isRepainting, isRestless) = (false, false) }
        return isRestless
    }

    var hasSlid: Bool { !turns.isEmpty && loom_flight_slid() > 0 }

    func follows(_ clock: Clock) {
        if Self.slides { Self.ticks = { [weak clock] in clock?.advance(to: $0) } }
    }

    func slides(_ e: Element, at: Double) -> Bool {
        let id = ObjectIdentifier(e), length = Double(e.frame.height), limit = length / 2 - 60
        guard Self.slides, let slope = slopes[id], slope.element === e else { return refuse("1") }
        guard abs(Double(e.scrollOffset.y - slope.first.y)) <= limit else { return refuse("4") }
        guard var knob = slope.knob else { return refuse("2") }
        guard let rect = Painter.scrollIndicator(e), rect.minX == knob.rect.minX, rect.size == knob.rect.size, e.scrollOffset.x == slope.offset.x else { return refuse("3") }
        let pins = slope.list?() ?? []
        guard pins.count == slope.pins.count, zip(pins, slope.pins).allSatisfy({ $0.row === $1.row }) else { return refuse("P") }
        loom_flight_ready()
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
        return true
    }

    func pins(_ pin: PinnedRow, _ c: Canvas) {
        if let scroll { slopes[scroll]?.pins.append(Pin(owner: entered, row: pin.row, scale: c.t.magnitude, dy: pin.dy)) }
        _ = enter(c.t, .zero, .zero, lasts: true)
    }

    func pinned(in list: Element, _ pins: @escaping () -> [PinnedRow]) {
        guard let scroll else { return }
        slopes[scroll]?.list = pins
    }

    func bar(_ e: Element, _ c: Canvas, _ rect: CGRect, at: Double, _ ink: @escaping (Double, Double) -> Ink, _ draw: () -> Void) {
        let owner = entered, fade = Self.fades.count
        _ = enter(Affine.translation(rect.minX.native, rect.minY.native).then(c.t), CGRect(origin: .zero, size: rect.size), rect, lasts: true)
        fades(from: at + 0.9, to: at + 1.2, { ink(at, $0) }, draw)
        leave()
        if Self.fades.count > fade { slopes[ObjectIdentifier(e)]?.knob = Knob(owner: owner, canvas: c, fade: fade, ink: ink, rect: rect) }
    }

    func enter(_ e: Element, _ outer: Canvas, _ inner: Affine, slid: (from: CGPoint, to: CGPoint, pace: Pace)?) {
        let id = ObjectIdentifier(e)
        scroll = id
        slopes[id] = slopes[id] == nil ? Slope(element: e, owner: entered, canvas: outer, first: e.scrollOffset, offset: e.scrollOffset) : nil
        _ = enter(inner, .zero, .zero, of: slid == nil ? nil : e, slide: slid.map { Slide(from: $0.from, to: $0.to, pace: $0.pace) }, lasts: true)
    }

    func enter(_ t: Affine, _ bounds: CGRect, _ frame: CGRect, of element: Element? = nil, slide: Slide? = nil, within margin: Double? = nil, cuts: Bool = false, snaps: Bool = false, lasts: Bool = false, style: Int = 0) -> Bool {
        if let owner = resumed {
            resumed = nil
            open.append(Open(owner: owner, isInside: false, view: ground.view, isPending: margin != nil))
            return true
        }
        var flies = element, style = style
        if repaints, style != 0 || Self.isRepainting {
            moves(style != 0)
            (flies, style) = (nil, 0)
        }
        let last = open.last, outer = last?.view ?? ground.view, area = margin != nil || cuts ? t.area(bounds) : outer
        let isInside = (last?.isInside ?? ground.isInside) && (margin.map { area.touches(outer, within: $0) } ?? true), isPainted = isInside || isResuming || Self.isRepainting
        let flags = UInt32((cuts ? 1 : 0) + (snaps ? 2 : 0) + (lasts ? 4 : 0) + (isPainted ? 8 : 0) + style * 16)
        if isResuming, let flies { fly(Flight(owner: entered, element: flies, slide: slide)) }
        let owner = loom_flight_enter(t.tx, t.ty, frame.midX.native, frame.midY.native, bounds.width.native, bounds.height.native, margin ?? -1, flags)
        if let flies { flying.append(Flight(owner: owner, element: flies, slide: slide)) }
        open.append(Open(owner: owner, isInside: isInside, view: cuts ? outer.shared(area) : outer, isPending: margin != nil))
        return isPainted
    }

    func take() -> Bool {
        guard let last = open.indices.last, open[last].isPending else { return false }
        open[last].isPending = false
        return true
    }

    func leave() {
        open.removeLast()
        loom_flight_leave()
    }

    func expects(_ id: UInt32, _ c: Canvas, _ rect: CGRect, _ radii: Radii, fills: Bool, tint: Ink?, wish: UInt32 = 0, later: UInt32 = 0, placed: Bool = false) {
        let (r, round) = c.shaped(rect, radii)
        guard r.width > 0, r.height > 0 else { return }
        loom_flight_await(id, wish, later, placed, Float(r.left), Float(r.top), Float(r.width), Float(r.height), Float(round.tl), Float(round.tr), Float(round.br), Float(round.bl),
                          Float(c.alpha), Float(max(1, 1 / c.t.magnitude)), fills, tint?.packed ?? 0, loom_flight_count() - (placed ? 1 : 0))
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
        if let owner = open.last?.owner { early.append((owner, look, size)) }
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
        guard isAhead, let owner = open.last?.owner else { return look.ahead = nil }
        look.ahead = owner
        unseen.append((owner, look))
    }

    func wake(in seconds: Double, line: Int) {
        if Self.repaints {
            if seconds <= 0.05 { isRestless = true } else { loom_flight_until(now + seconds) }
            return
        }
        if Self.callers.insert(line).inserted { FileHandle.standardError.write(Data("wake \(line) \(seconds)\n".utf8)) }
        if seconds > 0.02 { loom_flight_until(time + seconds) } else { hold("o") }
    }

    func hold(_ why: Unicode.Scalar) { loom_flight_hold(why.value) }

    func refuse(_ why: Unicode.Scalar) -> Bool {
        loom_flight_refuse(why.value)
        return false
    }

    func finish() {
        if Self.repaints {
            if isRestless { hold("o") }
            Self.paintsAgain = paintsAgain
            loom_flight_again { Places.paintsAgain?(Int($0), $1) ?? false }
        }
        Self.paints = paints
        loom_flight_late { Places.paints?(Int($0), $1) }
        Self.builds = { [weak self] in self?.build() }
        loom_flight_open { Places.builds?() }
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
