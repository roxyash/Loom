import CLoomHost
import Foundation
import LoomCore

final class SceneCarry {
    typealias Setting = (canvas: Canvas, visible: Area)

    private struct Owner { weak var painter: Painter? }

    private struct Flying {
        let part: UInt32
        let owner: Int
        let element: Element
        let scale: Double
        let slides: Bool
    }

    private struct Late {
        let part: UInt32
        let owner: Int
        let element: Element
        let setting: Int
        let row: Area?
    }

    private struct Scroll {
        let part: UInt32
        let owner: Int
        let element: Element
        let canvas: Canvas
        var offset: CGPoint
        var isHeld = false
        var hasSlid = false
    }

    private struct Live {
        let part: UInt32
        let owner: Int
        let isInPlace: Bool
        let paint: (Double) -> Void
    }

    private(set) var isOpen = false
    private(set) var isInPlace = false
    private var hasOpened = false
    private(set) var flies = false
    private(set) var isLate = false
    private(set) var isResuming = false
    private var waits = false
    private var isBusy = false
    private var reopens = false
    private var awaited: (part: UInt32, photo: UInt32)?
    private var time = 0.0
    private var open: [UInt32] = []
    private var paces: [Pace] = []
    private var flying: [Flying] = []
    private var handed = 0
    private var late: [Late] = []
    private var lives: [Live] = []
    private var settings: [(parent: UInt32?, setting: Setting)] = []
    private var scrolls: [Scroll] = []
    private var slid: (element: Element, offset: CGPoint, owner: Int)?
    private var owners: [Owner] = []
    var owner = 0
    private var kept: UInt32?
    private var keptPhotos: [Late] = []
    var newRows: [Element] = []
    var restingWake: Double?

    func finish(at time: Double) {
        dropLeft()
        noteSlide()
        slid = nil
        let lasts = hasOpened && loom_carry_finish()
        flies = flies && (waits || lasts) && (paces.isEmpty || paces.contains { !$0.isOver(at: time) })
        flying.removeAll(keepingCapacity: true)
        handed = 0
        late.removeAll(keepingCapacity: true)
        lives.removeAll(keepingCapacity: true)
        settings.removeAll(keepingCapacity: true)
        scrolls.removeAll(keepingCapacity: true)
        keptPhotos.removeAll(keepingCapacity: true)
        newRows.removeAll(keepingCapacity: true)
        owners.removeAll(keepingCapacity: true)
    }

    func dropLeft() {
        while case let part = loom_carry_left(), part != .max {
            guard let piece = flying.first(where: { $0.part == part && !$0.slides }) else { continue }
            owners[piece.owner].painter?.animations.dropMotions(in: piece.element)
            loom_carry_land(keptPhotos.firstIndex { $0.part == part }.map(repaintPhoto) ?? part)
        }
    }

    func begin(at time: Double, starts: Bool, if isPlain: Bool) {
        let isAsked = isPlain && (starts || flies || reopens)
        isOpen = isAsked && loom_carry_begin({ time in
            RenderWindows.current.screen?.passes(at: time) ?? false
        }, { curve, elapsed in
            RenderWindows.current.screen?.painter.carry.progress(of: curve, after: elapsed) ?? 1
        }, {
            RenderWindows.current.screen?.painter.carry.hand()
        }, { part in
            if let screen = RenderWindows.current.screen { screen.painter.carry.paint(part, at: screen.clock.advanced) }
        })
        hasOpened = isOpen
        (self.time, flies, waits, awaited, kept, restingWake, isBusy, reopens) = (time, false, false, nil, nil, nil, !isPlain || isAsked && !isOpen, false)
        paces.removeAll(keepingCapacity: true)
        open.removeAll(keepingCapacity: true)
    }

    func interrupt() {
        halt()
        (isBusy, reopens) = (true, reopens || flies)
    }

    func join(_ painter: Painter) {
        guard isOpen else { return halt() }
        owner = owners.count
        owners.append(Owner(painter: painter))
    }

    private func paint(_ part: UInt32, at time: Double) {
        let owner = lives.first { $0.part == part }?.owner ?? late.first { $0.part == part }?.owner
        if let painter = owner.flatMap({ owners[$0].painter }) { painter.paintLate(part, at: time) } else { loom_carry_halt() }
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

    private func hand() {
        for piece in flying[handed...] {
            let animations = owners[piece.owner].painter?.animations
            guard let flight = piece.slides ? animations?.slideFlight(of: piece.element) : animations?.flight(of: piece.element) else { return loom_carry_halt() }
            let center = flight.center.map { leg($0.from, $0.to, $0.pace, by: piece.scale) } ?? LoomLeg()
            let size = flight.size.map { leg(CGPoint(x: $0.from.width, y: $0.from.height), CGPoint(x: $0.to.width, y: $0.to.height), $0.pace, by: piece.scale) } ?? LoomLeg()
            if center.curve > 0 || size.curve > 0 { loom_carry_fly(piece.part, center, size) }
        }
        handed = flying.count
    }

    func follows(_ isFlight: @autoclosure () -> Bool) -> Bool {
        let isKept = isOpen || isInPlace
        guard isKept || isBusy, isFlight() else { return false }
        if isKept { flies = true } else { reopens = true }
        return isKept
    }

    @discardableResult
    func enter(_ area: Area, flying element: Element? = nil, by scale: Double = 1, slides: Bool = false, margin: Double = .infinity, cuts: Bool = false,
               isSeen: Bool = true, isLive: Bool = false, isInPlace: Bool = false) -> UInt32 {
        let place = LoomPart(x: area.left, y: area.top, width: area.width, height: area.height, margin: margin, cuts: cuts, is_seen: isSeen, is_live: isLive, in_place: isInPlace)
        let part = loom_carry_enter(place)
        if let element, !isResuming { flying.append(Flying(part: part, owner: owner, element: element, scale: scale, slides: slides)) }
        isResuming = false
        open.append(part)
        return part
    }

    func leave() {
        guard isOpen else { return }
        open.removeLast()
        loom_carry_leave()
    }

    func enter(contentOf e: Element, _ canvas: Canvas, at place: Affine, slides: Bool) {
        let part = enter(place.area(.zero), flying: slides ? e : nil, by: place.a, slides: slides)
        if e.kind == .scroll { scrolls.append(Scroll(part: part, owner: owner, element: e, canvas: canvas, offset: e.scrollOffset)) }
    }

    func live(_ area: Area, at time: Double, inPlace: Bool, _ paint: @escaping (Double) -> Void) {
        lives.append(Live(part: enter(area, isLive: true, isInPlace: inPlace), owner: owner, isInPlace: inPlace, paint: paint))
        (isOpen, isInPlace) = (false, inPlace)
        paint(time)
        (isOpen, isInPlace) = (isInPlace == inPlace, false)
        leave()
    }

    func repaint(_ part: UInt32, at time: Double) -> Bool {
        guard let live = lives.first(where: { $0.part == part }) else { return false }
        isInPlace = live.isInPlace
        live.paint(time)
        isInPlace = false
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

    func isFlying(above e: Element) -> Bool {
        sequence(first: e, next: \.parent).contains { holder in flying.contains { $0.element === holder } }
    }

    var scrolling: Element? { loom_carry_slides() ? slid?.element : nil }

    private func noteSlide() {
        guard let slid, !loom_carry_slides() else { return }
        owners[slid.owner].painter?.animations.showed(slid.element, at: slid.offset)
    }

    func slide(_ e: Element) -> Bool {
        noteSlide()
        guard let index = scrolls.firstIndex(where: { $0.element === e }), index == scrolls.lastIndex(where: { $0.element === e }) else { return false }
        let scroll = scrolls[index]
        func top(_ offset: CGPoint) -> Double { scroll.canvas.scrolled(offset, slid: .zero).ty }
        guard !scroll.isHeld, scroll.offset.x == e.scrollOffset.x, loom_carry_slide(scroll.part, top(e.scrollOffset) - top(scroll.offset)) else { return false }
        (scrolls[index].offset, scrolls[index].hasSlid) = (e.scrollOffset, true)
        slid = (e, e.scrollOffset, scroll.owner)
        return true
    }

    func halt() {
        guard isOpen || isInPlace else { return }
        (isOpen, isInPlace) = (false, false)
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

    func keepPhoto(until end: Double?) {
        guard isOpen else { return }
        guard let end, let part = open.last, kept.map({ $0 == part }) != false else { return halt() }
        kept = part
        loom_carry_until(end - time)
    }

    func keepsPhoto() -> Bool {
        guard let part = kept, part == open.last else { return false }
        kept = nil
        return true
    }

    func hold(photo e: Element, _ canvas: Canvas, _ visible: Area) {
        if let photo = piece(e, canvas, visible) { keptPhotos.append(photo) }
    }

    func repaintPhotos(where isAsked: (Element) -> Bool) -> Bool {
        for index in keptPhotos.indices.reversed() where isAsked(keptPhotos[index].element) {
            guard repaintPhoto(index) != .max else { return false }
        }
        return true
    }

    private func repaintPhoto(_ index: Int) -> UInt32 {
        let photo = keptPhotos.remove(at: index), part = loom_carry_repaint(photo.part)
        if part != .max { late.append(Late(part: part, owner: photo.owner, element: photo.element, setting: photo.setting, row: nil)) }
        return part
    }

    func postpone(row e: Element, _ area: Area, _ canvas: Canvas, _ visible: Area) {
        enter(area, margin: Painter.nearby, isSeen: false)
        postpone(e, canvas, visible, row: area)
        leave()
    }

    func postpone(_ e: Element, _ canvas: Canvas, _ visible: Area, photo: UInt32 = 0, row: Area? = nil) {
        guard let piece = piece(e, canvas, visible, row: row) else { return }
        late.append(piece)
        loom_carry_postpone(photo)
    }

    private func piece(_ e: Element, _ canvas: Canvas, _ visible: Area, row: Area? = nil) -> Late? {
        guard let part = open.last else { return nil }
        let parent = open.count > 1 ? open[open.count - 2] : nil, last = settings.count - 1
        if parent == nil || last < 0 || settings[last].parent != parent || settings[last].setting.visible != visible || settings[last].setting.canvas.t != canvas.t
            || settings[last].setting.canvas.alpha != canvas.alpha {
            settings.append((parent, (canvas, visible)))
        }
        return Late(part: part, owner: owner, element: e, setting: settings.count - 1, row: row)
    }

    func resuming(_ part: UInt32, _ paint: (Element, Setting) -> Void) {
        guard let piece = late.first(where: { $0.part == part }) else { return loom_carry_halt() }
        (isOpen, isResuming, isLate, owner) = (true, true, true, piece.owner)
        if let row = piece.row { enter(row) }
        paint(piece.element, settings[piece.setting].setting)
        if piece.row != nil { leave() }
        (isOpen, isResuming, isLate) = (false, false, false)
        open.removeAll(keepingCapacity: true)
    }
}

extension Screen {
    var awaitsFlights: Bool { runtime.awaitsAnimation || painter.animations.awaitsFlights || nested.values.contains(where: \.awaitsFlights) }

    private func followClocks(_ time: Double) {
        clock.follow(time)
        for child in nested.values { child.followClocks(time) }
    }

    func slidesInPlace(_ e: Element) -> Bool {
        guard parent == nil, !awaitsFrame, nested.isEmpty, slides.isEmpty, elasticEdge == nil, documentLiveScroll == nil, painter.rowPins == nil, painter.field == nil, focused == nil,
              overlayEffects.count == 0, !session.awaitsRows, painter.slides(e) else { return false }
        RenderWindows.current.fly()
        return true
    }

    func passes(at time: Double) -> Bool {
        followClocks(time)
        painter.carry.dropLeft()
        guard buildLaterRows() else { return false }
        guard let scroll = painter.carry.scrolling else { return true }
        let content = scroll.contentSize, offset = scroll.scrollOffset, generation = session.rowGeneration
        let built = runtime.lazyForEaches.map { (rows: $0, count: $0.children.count, span: $0.realizedSpan) }
        relayout()
        guard scroll.contentSize == content, scroll.scrollOffset == offset, built.allSatisfy({ Self.holds($0.rows, $0.span) }) else { return false }
        for (rows, count, span) in built {
            let met = generation == session.rowGeneration ? 0 : painter.meetRows(of: rows, beside: span)
            guard rows.children.count == count + met else { return false }
        }
        guard painter.newRowsStayOutside(in: scroll), painter.repaintKeptPhotos(), !session.runAppearanceHandlers(), !runtime.publishGeometry(feedback: .heldUntilSettled) else { return false }
        loadMore.check(runtime) { _ = runtime.handle("loadMore", [.string($0)]) }
        return !runtime.hasPendingChanges
    }

    private func buildLaterRows() -> Bool {
        guard session.awaitsRows else { return true }
        guard session.reflowsLater, parent == nil, nested.isEmpty, !runtime.hasPendingChanges else { return false }
        let lists = runtime.lazyForEaches.map { rows in
            (rows: rows, scroll: sequence(first: rows, next: \.layoutParent).first { $0.kind.isScroll }, count: rows.children.count, span: rows.realizedSpan, places: rows.children.map { (row: $0, frame: $0.frame) })
        }
        let offsets = lists.map { $0.scroll?.scrollOffset }
        func endBelow() -> Bool {
            lists.allSatisfy { list in list.scroll.map { $0.contentSize.height >= $0.scrollOffset.y + $0.frame.height + 60 } == true }
        }
        let endedBelow = endBelow()
        session.buildMoreRows()
        relayout()
        guard endedBelow, endBelow(), !session.awaitsRows, !runtime.hasPendingChanges, lists.map({ $0.scroll?.scrollOffset }) == offsets else { return false }
        for list in lists {
            guard list.rows.children.count == list.count + painter.meetRows(of: list.rows, beside: list.span), list.places.allSatisfy({ $0.row.frame == $0.frame }) else { return false }
        }
        return lists.allSatisfy { list in list.scroll.map(painter.laterRowsStayOutside) == true }
    }

    private static func holds(_ rows: Element, _ span: ClosedRange<Int>?) -> Bool {
        guard let span else { return true }
        return rows.realizedSpan.map { $0.lowerBound <= span.lowerBound && $0.upperBound >= span.upperBound } == true
    }
}
