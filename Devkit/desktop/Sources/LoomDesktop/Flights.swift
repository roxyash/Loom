import CLoomHost
import Foundation
import LoomCore

final class FlightPicture {
    let id: UInt32

    private init(_ id: UInt32) { self.id = id }

    deinit { loom_image_close(id) }

    static func taken(of e: Element, by painter: Painter, scale: Double) -> FlightPicture? {
        let picture = FlightPicture(loom_image_create()), flights = painter.flights
        guard picture.id > 0, let back = (painter.animated(e).map { $0.turn.pose($0.frame) } ?? painter.pose(e)).inverse else { return nil }
        painter.flights = nil
        defer { painter.flights = flights }
        var canvas = Canvas(t: back)
        (canvas.scale, canvas.frame) = (scale, Affine())
        let bounds = CGRect(origin: .zero, size: e.frame.size)
        loom_snapshot_begin()
        _ = painter.glass.capture { painter.draw(e, painter.look(e), canvas, Area(bounds)) }
        return loom_snapshot_end(picture.id, 0, 0, Float(bounds.width), Float(bounds.height)) ? picture : nil
    }
}

final class FlightLanding: LoomFlightLandingEntry {
    let record: LoomFlightRecord
    fileprivate weak var screen: Screen?
    fileprivate weak var element: Element?
    fileprivate let end: Double
    fileprivate var canvas: Canvas?

    fileprivate init(_ record: LoomFlightRecord, on screen: Screen, _ element: Element, until end: Double) {
        (self.record, self.screen, self.element, self.end) = (record, screen, element, end)
    }
}

final class Flights {
    private final class Parked {
        let serial: Int
        let picture: FlightPicture
        let frame: CGRect
        let radii: Radii
        let drop: LoomFlightDrop
        var dropped: Double?

        init(_ record: LoomFlightRecord, _ picture: FlightPicture) {
            let launch = record.launch
            (serial, self.picture, drop) = (record.serial, picture, launch.drop)
            frame = LoomPresentationHostPlan.parkedFrame(snapshotFrame: launch.snapshotFrame, launchFrame: launch.frame)
            radii = Radii(Double(launch.cornerRadius)).clamped(frame.size)
        }
    }

    private final class Poster {
        let picture: FlightPicture
        let name: String
        let crop: CGRect
        weak var screen: Screen?
        weak var element: Element?
        var faded: Double?

        init(_ picture: FlightPicture, over e: Element, on screen: Screen, crop: CGRect) {
            (self.picture, self.crop, self.screen, element, name) = (picture, crop, screen, e, e.style.image)
        }

        var end: Double? { faded.map { $0 + LoomPresentationHostPlan.standInFadeDuration } }

        func opacity(at time: Double) -> Double {
            faded.map { 1 - Poster.fade.progress(at: time - $0) } ?? 1
        }

        private static let fade = LoomCurve(kind: .timing("easeInOut"), duration: LoomPresentationHostPlan.standInFadeDuration, delay: 0)
    }

    private struct Source {
        let serial: Int
        weak var element: Element?
    }

    private weak var window: Screen?
    private var registry = LoomFlightRegistry<FlightLanding>()
    private var deadlines: [Int: Double] = [:]
    private var parked: [Parked] = []
    private var concealed: [Source] = []
    private var posters: [Poster] = []
    private var standIns = LoomFlightStandInQueue<Poster, Element>()
    private var nextPoll: Double?
    private weak var lifting: Element?

    var isIdle: Bool { registry.isEmpty && parked.isEmpty && posters.isEmpty }

    var next: Double? { (Array(deadlines.values) + registry.landings.map(\.end) + posters.compactMap(\.end) + [nextPoll].compactMap { $0 }).min() }

    var held: [FlightPicture] { registry.pending.compactMap { $0.picture as? FlightPicture } }
    var crops: [CGRect] { posters.map(\.crop) }

    func isPending(_ id: String) -> Bool { registry.isPending(id, in: self) }
    func isLanding(_ id: String) -> Bool { registry.isLanding(id, in: self) }

    func launch(_ launch: LoomFlightLaunch, picture: FlightPicture?, conceals source: Element?, from screen: Screen) {
        let documents = screen.top.documents.filter { $0.document.hasFlightTargets }
        let record = registry.launch(launch, picture: picture, in: self, known: documents.flatMap { LoomFlightWeakElement.targets(of: launch.id, in: $0.runtime.root) })
        if launch.parks, let picture { parked.append(Parked(record, picture)) }
        if let source { concealed.append(Source(serial: record.serial, element: source)) }
        deadlines[record.serial] = screen.clock.now + launch.wait
        loom_host_redraw()
    }

    func cancel(_ id: String, animated: Bool, at time: Double) {
        for record in registry.pending where record.isFlight(id, in: self) { drop(record, at: animated ? time : nil) }
        for landing in registry.landings where landing.record.isFlight(id, in: self) { land(landing) }
    }

    func step(in window: Screen, at time: Double) {
        self.window = window
        for record in registry.pending where deadlines[record.serial].map({ $0 <= time }) == true { drop(record, at: time) }
        for landing in registry.landings where landing.end <= time { land(landing) }
        checkStandIns(at: time)
    }

    private func drop(_ record: LoomFlightRecord, at time: Double?) {
        take(record)
        if let time {
            parked.first { $0.serial == record.serial }?.dropped = time
        } else {
            unpark(record)
        }
        reveal(record)
        loom_host_redraw()
    }

    private func take(_ record: LoomFlightRecord) {
        registry.take(record)
        deadlines[record.serial] = nil
    }

    private func unpark(_ record: LoomFlightRecord) { parked.removeAll { $0.serial == record.serial } }

    private func land(_ landing: FlightLanding) {
        guard registry.finish(landing) else { return }
        if !registry.landings.contains(where: { $0.record === landing.record }) { reveal(landing.record) }
        loom_host_redraw()
    }

    private func reveal(_ record: LoomFlightRecord) { concealed.removeAll { $0.serial == record.serial } }

    func update(_ screen: Screen) -> Bool {
        guard screen.document.hasFlightTargets, !registry.pending.isEmpty else { return false }
        let visible = screen.visibleRect
        var caught = false
        for record in registry.pending {
            let spots = LoomFlightArrival.spots(for: record, in: screen.runtime.root, visible: visible, isRendered: screen.isShown, frame: \.layoutFrameInRoot)
            guard !spots.isEmpty, land(record, at: spots, on: screen) else { continue }
            caught = true
        }
        return caught
    }

    private func land(_ record: LoomFlightRecord, at spots: [LoomFlightArrival.Spot], on screen: Screen) -> Bool {
        guard let back = screen.placement.inverse else { return false }
        take(record)
        unpark(record)
        let arrival = LoomFlightArrival(of: record, at: spots, since: screen.clock.advanced, rect: back.bounds, point: back.apply)
        for spot in spots { registry.add(FlightLanding(record, on: screen, spot.element, until: arrival.since + spot.target.hold)) }
        for (index, spot) in spots.enumerated() {
            if let handler = spot.element.flightHandler {
                screen.runtime.perform(action: handler.action, on: handler.element, arguments: [.record(arrival.landing(at: index, of: record))])
            }
            if spot.target.standsIn, let picture = record.picture as? FlightPicture {
                standIn(picture, inside: spot, of: arrival, on: screen, until: arrival.standInEnd(at: spot, of: record))
            }
        }
        return true
    }

    private func standIn(_ picture: FlightPicture, inside spot: LoomFlightArrival.Spot, of arrival: LoomFlightArrival, on screen: Screen, until: Double) {
        func shown(_ e: Element) -> CGRect { screen.window(e).bounds(CGRect(origin: .zero, size: e.frame.size)) }
        let placed = spot.frame.origin, origin = shown(spot.element).origin
        spot.element.forEachDescendant { child in
            guard child.kind == .image, screen.images.standsIn(for: child.style.image),
                  let crop = arrival.crop(shown(child).offsetBy(dx: placed.x - origin.x, dy: placed.y - origin.y)) else { return }
            posters.removeAll { $0.element === child }
            let poster = Poster(picture, over: child, on: screen, crop: crop)
            posters.append(poster)
            standIns.add(poster, over: child, until: until)
        }
    }

    private func checkStandIns(at time: Double) {
        if nextPoll.map({ $0 <= time }) == true {
            standIns.pollFired()
            nextPoll = nil
        }
        guard !posters.isEmpty else { return }
        let pass = standIns.check(at: time, covers: { poster, e in
            poster.screen?.isShown(e) == true && e.style.image == poster.name
        }, isDrawn: { [posters] e in
            posters.first { $0.element === e }?.screen?.images.hasVisiblePixels(e.style.image, e.frame.size) == true
        })
        for poster in pass.fading { poster.faded = time }
        posters.removeAll { poster in
            pass.dropped.contains { $0 === poster } || poster.element == nil || poster.end.map { $0 <= time } == true
        }
        if pass.schedulesNext { nextPoll = time + LoomPresentationHostPlan.standInPollInterval }
    }

    func cover(_ e: Element, _ c: Canvas, _ rect: CGRect, _ radii: Radii, in painter: Painter) {
        guard let poster = posters.first(where: { $0.element === e }) else { return }
        let crop = poster.crop, size = CGSize(width: rect.width / crop.width, height: rect.height / crop.height)
        let whole = CGRect(x: rect.minX - crop.minX * size.width, y: rect.minY - crop.minY * size.height, width: size.width, height: size.height)
        _ = c.opaque(c.alpha * poster.opacity(at: painter.time)).image(poster.picture.id, rect, picture: whole, radii, time: 0, tint: nil)
        if poster.faded != nil { painter.again(1.0 / 60) }
    }

    func picture(named name: String) -> HostPicture? {
        (registry.record(named: name)?.picture as? FlightPicture).map { HostPicture(id: $0.id) }
    }

    func holdsBack(_ e: Element, _ canvas: Canvas) -> Bool {
        if concealed.contains(where: { $0.element === e }) { return true }
        guard lifting !== e, let landing = registry.landings.first(where: { $0.element === e }) else { return false }
        landing.canvas = canvas
        return true
    }

    func paint(on canvas: Canvas, in window: Screen) -> (wake: Double?, paced: Double?) {
        guard window === self.window else { return (nil, nil) }
        let time = window.painter.time
        parked.removeAll { parked in parked.dropped.map { time - $0 >= parked.drop.span } == true }
        for parked in parked { paint(parked, on: canvas, at: time) }
        var wakes = [parked.contains { $0.dropped != nil } ? 1.0 / 60 : nil], paces: [Double?] = []
        for landing in registry.landings {
            guard let element = landing.element, let painter = landing.screen?.painter, var own = landing.canvas?.unturned else {
                land(landing)
                continue
            }
            landing.canvas = nil
            (own.alpha, own.clips, own.blend) = (1, [], nil)
            lifting = element
            painter.draw(element, painter.look(element), own, Area(CGRect(origin: .zero, size: window.size)))
            lifting = nil
            wakes.append(painter.wake)
            paces.append(painter.paced)
        }
        return (wakes.compactMap { $0 }.min(), paces.compactMap { $0 }.min())
    }

    private func paint(_ parked: Parked, on canvas: Canvas, at time: Double) {
        let look = parked.dropped.map { parked.drop.look(at: time - $0) } ?? (opacity: 1, scale: 1), frame = parked.frame
        var canvas = canvas
        canvas.alpha *= look.opacity
        let x = Double(frame.midX), y = Double(frame.midY)
        canvas.t = Affine.translation(-x, -y).then(.scale(look.scale, look.scale)).then(.translation(x, y)).then(canvas.t)
        _ = canvas.image(parked.picture.id, frame, picture: frame, parked.radii, time: 0, tint: nil)
    }
}

extension Images {
    func standsIn(for name: String) -> Bool { !name.isEmpty && (host != nil || kind(name) == .hosted) }

    func hasVisiblePixels(_ name: String, _ size: CGSize) -> Bool {
        guard let id = host?(name, size)?.id ?? picture(name) else { return false }
        let count = Int(loom_image_width(id)) * Int(loom_image_height(id)) * 4
        guard count > 0 else { return false }
        var pixels = [UInt8](repeating: 0, count: count)
        return loom_image_copy(id, &pixels, count) && stride(from: 3, to: count, by: 4).contains { pixels[$0] > 0 }
    }
}

extension Screen {
    var documents: [Screen] { [self] + children.flatMap(\.documents) }

    var visibleRect: CGRect {
        let own = CGRect(origin: .zero, size: size)
        guard let (parent, host) = hosting else { return own }
        let shown = LoomElementReach(host, in: parent.visibleRect) { parent.window($0).bounds(CGRect(origin: .zero, size: $0.frame.size)) }.visibleFrame
        guard !shown.isNull, let back = placement.inverse else { return .null }
        return own.intersection(back.bounds(parent.placement.bounds(shown)))
    }

    func isFlightPending(_ id: String) -> Bool { top.flights?.isPending(id) == true }

    func isFlightLanding(_ id: String) -> Bool { top.flights?.isLanding(id) == true }

    func cancelFlight(_ id: String, animated: Bool) { top.flights?.cancel(id, animated: animated, at: clock.now) }

    @discardableResult
    func launchFlight(_ id: String, snapshotFrame: CGRect? = nil, anchors: [String: CGPoint] = [:], parks: Bool = false, timeout: Double = 1,
                      drop: LoomFlightDrop = .fade, conceals: Bool = false) -> Bool {
        guard isInWindow, let source = LoomFlightLaunch.source(of: id, in: runtime.root, isRendered: isShown) else { return false }
        let local = source.layoutFrameInRoot
        guard local.width > 0, local.height > 0 else { return false }
        cancelFlight(id, animated: false)
        guard !reducesMotion else { return false }
        let launch = LoomFlightLaunch(id: id, frame: placement.bounds(local), cornerRadius: source.style.cornerRadius, snapshotFrame: snapshotFrame.map(placement.bounds),
                                      anchors: anchors.mapValues(placement.apply), parks: parks, timeout: timeout, drop: drop)
        guard launch.isVisible else { return false }
        top.openFlights().launch(launch, picture: .taken(of: source, by: painter, scale: scale), conceals: conceals ? source : nil, from: self)
        return true
    }
}
