import CLoomHost
import Foundation
import LoomCore

final class SceneCarry {
    typealias Setting = (canvas: Canvas, visible: Area)

    private struct Flying {
        let part: UInt32
        let element: Element
        let scale: Double
        let slides: Bool
    }

    private struct Late {
        let part: UInt32
        let element: Element
        let setting: Int
        let row: Area?
    }

    private struct Scroll {
        let part: UInt32
        let element: Element
        let canvas: Canvas
        var offset: CGPoint
        var isHeld = false
        var hasSlid = false
    }

    private(set) var isOpen = false
    private(set) var flies = false
    private(set) var isLate = false
    private var isResuming = false
    private var waits = false
    private var isBusy = false
    private var reopens = false
    private var awaited: (part: UInt32, photo: UInt32)?
    private var time = 0.0
    private var parts: UInt32 = 0
    private var open: [UInt32] = []
    private var paces: [Pace] = []
    private var flying: [Flying] = []
    private var handed = 0
    private var late: [Late] = []
    private var lives: [(part: UInt32, paint: (Double) -> Void)] = []
    private var settings: [(parent: UInt32?, setting: Setting)] = []
    private var scrolls: [Scroll] = []
    private var slid: (element: Element, offset: CGPoint)?
    var newRows: [Element] = []

    func settle(_ animations: Animations) {
        for piece in flying where !piece.slides && loom_carry_left(piece.part) { animations.forget(piece.element) }
        flies = flies && (waits || loom_carry_lasts())
        flying.removeAll(keepingCapacity: true)
        handed = 0
        late.removeAll(keepingCapacity: true)
        lives.removeAll(keepingCapacity: true)
        settings.removeAll(keepingCapacity: true)
        scrolls.removeAll(keepingCapacity: true)
        newRows.removeAll(keepingCapacity: true)
        noteSlide(animations)
        slid = nil
    }

    func begin(at time: Double, changes: Bool, if isPlain: Bool) {
        isOpen = isPlain && (changes || flies || reopens)
        (self.time, flies, waits, awaited, parts, isBusy, reopens) = (time, false, false, nil, 0, !isPlain, false)
        paces.removeAll(keepingCapacity: true)
        open.removeAll(keepingCapacity: true)
        guard isOpen else { return }
        loom_carry_begin({ time in
            RenderWindows.current.screen?.passes(at: time) ?? false
        }, { curve, elapsed in
            RenderWindows.current.screen?.painter.carry.progress(of: curve, after: elapsed) ?? 1
        }, {
            RenderWindows.current.screen?.painter.handFlights()
        }, { part in
            if let screen = RenderWindows.current.screen { screen.painter.paintLate(part, at: screen.clock.advanced) }
        })
    }

    func end() {
        isOpen = false
        if flies { RenderWindows.current.fly() }
    }

    private func progress(of curve: UInt32, after elapsed: Double) -> Double {
        let index = Int(curve) - 1
        return paces.indices.contains(index) ? paces[index].progress(at: time + elapsed) : 1
    }

    private func curve(_ pace: Pace) -> UInt32 {
        if let known = paces.lastIndex(where: { $0 === pace || $0.start == pace.start && $0.curve == pace.curve }) { return UInt32(known + 1) }
        paces.append(pace)
        return loom_carry_curve(pace.progress(at: time), pace.end - time)
    }

    private func leg(_ from: CGPoint, _ to: CGPoint, _ pace: Pace, by scale: Double) -> LoomLeg {
        guard !pace.isOver(at: time) else { return LoomLeg() }
        return LoomLeg(from_x: Double(from.x) * scale, from_y: Double(from.y) * scale, to_x: Double(to.x) * scale, to_y: Double(to.y) * scale, curve: curve(pace))
    }

    func hand(_ animations: Animations) {
        for piece in flying[handed...] {
            guard let flight = piece.slides ? animations.slideFlight(of: piece.element) : animations.flight(of: piece.element) else { return loom_carry_halt() }
            let center = flight.center.map { leg($0.from, $0.to, $0.pace, by: piece.scale) } ?? LoomLeg()
            let size = flight.size.map { leg(CGPoint(x: $0.from.width, y: $0.from.height), CGPoint(x: $0.to.width, y: $0.to.height), $0.pace, by: piece.scale) } ?? LoomLeg()
            if center.curve > 0 || size.curve > 0 { loom_carry_fly(piece.part, center, size) }
        }
        handed = flying.count
    }

    func follows(_ isFlight: @autoclosure () -> Bool) -> Bool {
        guard isOpen || isBusy, isFlight() else { return false }
        if isOpen { flies = true } else { reopens = true }
        return isOpen
    }

    func enter(_ area: Area, flying element: Element? = nil, by scale: Double = 1, slides: Bool = false, margin: Double = .infinity, cuts: Bool = false, snaps: Bool = false, isSeen: Bool = true) {
        if isResuming {
            isResuming = false
        } else {
            if let element { flying.append(Flying(part: parts, element: element, scale: scale, slides: slides)) }
            open.append(parts)
            parts += 1
        }
        loom_carry_enter(LoomPart(x: area.left, y: area.top, width: area.width, height: area.height, margin: margin, cuts: cuts, snaps: snaps, is_seen: isSeen))
    }

    func leave() {
        guard isOpen else { return }
        open.removeLast()
        loom_carry_leave()
    }

    func enter(contentOf e: Element, _ canvas: Canvas, at place: Affine, slides: Bool) {
        if e.kind == .scroll { scrolls.append(Scroll(part: parts, element: e, canvas: canvas, offset: e.scrollOffset)) }
        enter(place.area(.zero), flying: slides ? e : nil, by: place.a, slides: slides)
    }

    func live(_ area: Area, at time: Double, _ paint: @escaping (Double) -> Void) {
        lives.append((parts, paint))
        enter(area)
        loom_carry_live()
        isOpen = false
        paint(time)
        isOpen = true
        leave()
    }

    func repaint(_ part: UInt32, at time: Double) -> Bool {
        guard let live = lives.first(where: { $0.part == part }) else { return false }
        live.paint(time)
        return true
    }

    func rest() {
        hold()
        if isOpen { loom_carry_rest() }
    }

    func hold() {
        guard isOpen else { return }
        if isLate, scrolls.contains(where: \.hasSlid) { return halt() }
        for index in scrolls.indices where isLate || open.contains(scrolls[index].part) { scrolls[index].isHeld = true }
    }

    var scrolling: Element? { loom_carry_slides() ? slid?.element : nil }

    private func noteSlide(_ animations: Animations) {
        guard let slid, !loom_carry_slides() else { return }
        animations.showed(slid.element, at: slid.offset)
    }

    func slide(_ e: Element, _ animations: Animations) -> Bool {
        noteSlide(animations)
        guard let index = scrolls.firstIndex(where: { $0.element === e }), index == scrolls.lastIndex(where: { $0.element === e }) else { return false }
        let scroll = scrolls[index]
        func top(_ offset: CGPoint) -> Double { scroll.canvas.scrolled(offset, slid: .zero).ty }
        guard !scroll.isHeld, scroll.offset.x == e.scrollOffset.x, loom_carry_slide(scroll.part, top(e.scrollOffset) - top(scroll.offset)) else { return false }
        (scrolls[index].offset, scrolls[index].hasSlid) = (e.scrollOffset, true)
        slid = (e, e.scrollOffset)
        return true
    }

    func halt() {
        guard isOpen else { return }
        isOpen = false
        loom_carry_halt()
    }

    func wait(for photo: UInt32? = nil) {
        guard isOpen else { return }
        waits = true
        guard let photo, let part = open.last, awaited.map({ $0.part == part }) != false else { return halt() }
        awaited = (part, photo)
    }

    func missing() -> UInt32? {
        guard let missing = awaited, missing.part == open.last else { return nil }
        awaited = nil
        return missing.photo
    }

    func last(until end: Double?) {
        guard isOpen else { return }
        if let end { loom_carry_until(end - time) } else { halt() }
    }

    func postpone(row e: Element, _ area: Area, _ canvas: Canvas, _ visible: Area) {
        enter(area, margin: 60, isSeen: false)
        postpone(e, canvas, visible, row: area)
        leave()
    }

    func postpone(_ e: Element, _ canvas: Canvas, _ visible: Area, photo: UInt32 = 0, row: Area? = nil) {
        guard let part = open.last else { return }
        let parent = open.dropLast().last
        if parent == nil || settings.last.map({ $0.parent == parent && $0.setting.visible == visible && $0.setting.canvas.t == canvas.t && $0.setting.canvas.alpha == canvas.alpha }) != true {
            settings.append((parent, (canvas, visible)))
        }
        late.append(Late(part: part, element: e, setting: settings.count - 1, row: row))
        loom_carry_postpone(photo)
    }

    func resuming(_ part: UInt32, _ paint: (Element, Setting) -> Void) {
        guard let piece = late.first(where: { $0.part == part }) else { return }
        (isOpen, isResuming, isLate) = (true, true, true)
        open.append(part)
        if let row = piece.row { enter(row) }
        paint(piece.element, settings[piece.setting].setting)
        if piece.row != nil { leave() }
        (isOpen, isResuming, isLate) = (false, false, false)
        open.removeAll(keepingCapacity: true)
    }
}

extension Screen {
    func slidesInPlace(_ e: Element) -> Bool {
        guard parent == nil, !awaitsFrame, nested.isEmpty, slides.isEmpty, elasticEdge == nil, documentLiveScroll == nil, painter.rowPins == nil, painter.field == nil, focused == nil,
              overlayEffects.count == 0, !session.awaitsRows, painter.slides(e) else { return false }
        RenderWindows.current.fly()
        return true
    }

    func passes(at time: Double) -> Bool {
        clock.follow(time)
        guard let scroll = painter.carry.scrolling else { return true }
        let content = scroll.contentSize, offset = scroll.scrollOffset, generation = session.rowGeneration
        let built = runtime.lazyForEaches.map { (rows: $0, span: $0.realizedSpan) }
        relayout()
        guard scroll.contentSize == content, scroll.scrollOffset == offset, built.allSatisfy({ Self.holds($0.rows, $0.span) }) else { return false }
        if generation != session.rowGeneration { painter.meetRows(in: runtime.lazyForEaches) }
        guard painter.newRowsStayOutside, !session.runAppearanceHandlers(), !runtime.publishGeometry(feedback: .heldUntilSettled) else { return false }
        loadMore.check(runtime) { _ = runtime.handle("loadMore", [.string($0)]) }
        return !runtime.hasPendingChanges
    }

    private static func holds(_ rows: Element, _ span: ClosedRange<Int>?) -> Bool {
        guard let span else { return true }
        return rows.realizedSpan.map { $0.lowerBound <= span.lowerBound && $0.upperBound >= span.upperBound } == true
    }
}
