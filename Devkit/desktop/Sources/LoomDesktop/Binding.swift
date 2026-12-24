import Foundation
import LoomCore

@_silgen_name("loom_flight_bind")
private func loom_flight_bind(_ boxes: UnsafePointer<Float>?, _ count: Int, _ known: UInt32, _ fresh: UInt32, _ isChanging: Bool)

final class Binding {
    static let isOn = ProcessInfo.processInfo.environment["LOOM_FLIGHT"] == "4"

    private struct Tile {
        let element: Element
        var turn: Int
    }

    private var tiles: [ObjectIdentifier: Tile] = [:]
    private var boxes: [Float] = []
    private var turn = 0
    private var known: UInt32 = 0
    private var fresh: UInt32 = 0

    func start(turn: Int) {
        if Int(known + fresh) < tiles.count { tiles = tiles.filter { $0.value.turn == self.turn } }
        self.turn = turn
        (known, fresh) = (0, 0)
        boxes.removeAll(keepingCapacity: true)
    }

    func takes(_ e: Element, _ place: Affine, _ visible: Area, isChanging: Bool) -> Bool {
        let id = ObjectIdentifier(e)
        guard place.area(e.frame).touches(visible, within: 60) else { return true }
        guard let tile = tiles[id], tile.element === e else {
            tiles[id] = Tile(element: e, turn: turn)
            fresh += 1
            return false
        }
        tiles[id]?.turn = turn
        known += 1
        let at = place.apply(e.frame.origin)
        if isChanging { hand(e, Float(at.x), Float(at.y)) } else { boxes.append(Float(at.x)); boxes.append(Float(at.y)) }
        return true
    }

    private func hand(_ e: Element, _ x: Float, _ y: Float) {
        let size = e.frame.size
        boxes.append(x)
        boxes.append(y)
        boxes.append(Float(size.width))
        boxes.append(Float(size.height))
        boxes.append(e.style.corners == .null ? 0 : Float(Radii(e.style, size).tl))
        boxes.append(Float(e.style.opacity))
        for child in e.children { hand(child, Float(child.frame.origin.x), Float(child.frame.origin.y)) }
    }

    func finish(isChanging: Bool) {
        boxes.withUnsafeBufferPointer { loom_flight_bind($0.baseAddress, $0.count, known, fresh, isChanging) }
    }
}
