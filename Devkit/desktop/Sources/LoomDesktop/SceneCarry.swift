import CLoomHost
import Foundation
import LoomCore

final class SceneCarry {
    typealias Setting = (canvas: Canvas, visible: Area)

    private struct Late {
        let part: UInt32
        let element: Element
        let setting: Int
    }

    private(set) var isOpen = false
    private(set) var flies = false
    private var isResuming = false
    private var waits = false
    private var awaited: (part: UInt32, photo: UInt32)?
    private var time = 0.0
    private var parts: UInt32 = 0
    private var open: [UInt32] = []
    private var paces: [Pace] = []
    private var flying: [(part: UInt32, element: Element)] = []
    private var late: [Late] = []
    private var settings: [(parent: UInt32?, setting: Setting)] = []

    func settle(_ animations: Animations) {
        for (part, element) in flying where loom_carry_left(part) { animations.forget(element) }
        flies = flies && (waits || loom_carry_lasts())
        flying.removeAll(keepingCapacity: true)
        late.removeAll(keepingCapacity: true)
        settings.removeAll(keepingCapacity: true)
    }

    func begin(at time: Double, changes: Bool, if isPlain: Bool) {
        isOpen = isPlain && (changes || flies)
        (self.time, flies, waits, awaited, parts) = (time, false, false, nil, 0)
        paces.removeAll(keepingCapacity: true)
        open.removeAll(keepingCapacity: true)
        guard isOpen else { return }
        loom_carry_begin({ curve, elapsed in
            RenderWindows.current.screen?.painter.carry.progress(of: curve, after: elapsed) ?? 1
        }, { part in
            RenderWindows.current.screen?.painter.paintLate(part)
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
        guard !pace.isOver(at: time) else { return rest(to, by: scale) }
        return LoomLeg(from_x: Double(from.x) * scale, from_y: Double(from.y) * scale, to_x: Double(to.x) * scale, to_y: Double(to.y) * scale, curve: curve(pace))
    }

    private func rest(_ at: CGPoint, by scale: Double = 1) -> LoomLeg {
        LoomLeg(from_x: 0, from_y: 0, to_x: Double(at.x) * scale, to_y: Double(at.y) * scale, curve: 0)
    }

    func follows(_ flight: @autoclosure () -> Animations.Flight?) -> Bool {
        guard isOpen, flight() != nil else { return false }
        flies = true
        return true
    }

    func enter(_ e: Element, _ area: Area, _ flight: Animations.Flight? = nil, by scale: Double = 1, margin: Double = .infinity, cuts: Bool = false, snaps: Bool = false) -> Bool {
        guard !isResuming else {
            isResuming = false
            return loom_carry_enter(LoomPart())
        }
        let center = flight?.center.map { leg($0.from, $0.to, $0.pace, by: scale) } ?? rest(.zero)
        let size = flight?.size.map { leg(CGPoint(x: $0.from.width, y: $0.from.height), CGPoint(x: $0.to.width, y: $0.to.height), $0.pace, by: scale) } ?? rest(CGPoint(x: area.width, y: area.height))
        if center.curve > 0 || size.curve > 0 { flying.append((parts, e)) }
        open.append(parts)
        parts += 1
        return loom_carry_enter(LoomPart(x: area.left, y: area.top, center: center, size: size, margin: margin, cuts: cuts, snaps: snaps))
    }

    func leave() {
        guard isOpen else { return }
        open.removeLast()
        loom_carry_leave()
    }

    func rest() { if isOpen { loom_carry_rest() } }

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

    func last(until pace: Pace?) {
        guard isOpen else { return }
        if let pace { loom_carry_until(pace.end - time) } else { halt() }
    }

    func last(for seconds: Double) { if isOpen { loom_carry_until(seconds) } }

    func postpone(_ e: Element, _ canvas: Canvas, _ visible: Area, photo: UInt32 = 0) {
        guard let part = open.last else { return }
        let parent = open.dropLast().last
        if parent == nil || settings.last.map({ $0.parent == parent && $0.setting.visible == visible && $0.setting.canvas.t == canvas.t && $0.setting.canvas.alpha == canvas.alpha }) != true {
            settings.append((parent, (canvas, visible)))
        }
        late.append(Late(part: part, element: e, setting: settings.count - 1))
        loom_carry_postpone(photo)
    }

    func resuming(_ part: UInt32, _ paint: (Element, Setting) -> Void) {
        guard let piece = late.first(where: { $0.part == part }) else { return }
        (isOpen, isResuming) = (true, true)
        open.append(part)
        paint(piece.element, settings[piece.setting].setting)
        (isOpen, isResuming) = (false, false)
        open.removeAll(keepingCapacity: true)
    }
}
