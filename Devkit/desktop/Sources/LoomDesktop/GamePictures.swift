#if os(Linux) || os(Windows)
import CLoomHost
import Foundation
import Loom2D
import LoomCore

final class GamePictures {
    private struct Key: Hashable {
        let atlas: String
        let swapsAxes: Bool
        let flipsAcross: Bool
        let flipsDown: Bool
        let factor: Int
    }

    private struct Made {
        let id: UInt32
        let picture: LoomAtlasPicture
        var turn: Int
    }

    static let longestSide = 2048
    private var sources: [String: (picture: LoomAtlasPicture?, turn: Int)] = [:]
    private var made: [Key: Made] = [:]
    private var last: (key: Key, made: Made)?

    var count: Int { made.count }

    deinit { for picture in made.values { loom_image_close(picture.id) } }

    static func factor(width: Int, height: Int, pixelsPerPixel: Double) -> Int {
        let side = max(width, height)
        guard side > 0, pixelsPerPixel.isFinite else { return 1 }
        var factor = 1
        if case let .enlarge(wanted)? = LoomImageSampling.nearest.step(width: width, height: height, shown: CGSize(width: Double(width) * pixelsPerPixel, height: Double(height) * pixelsPerPixel)) { factor = wanted }
        while factor > 1, side * factor > longestSide { factor /= 2 }
        return factor
    }

    func paint(_ element: Element, _ canvas: Canvas, _ bounds: CGRect, _ visible: Area, _ physics: LoomPhysicsSimulation, _ painter: Painter) {
        if let cell = physics.sprite(of: element) {
            draw(cell, bounds, canvas, physics, painter)
        } else if physics.drawsTiles(of: element), let back = canvas.t.inverse {
            let seen = back.bounds(visible.shared(canvas.t.area(bounds)).rect)
            physics.tiles(of: element, in: seen) { cell, rect in draw(cell, Self.snapped(rect, canvas), canvas, physics, painter) }
        }
    }

    static func snapped(_ rect: CGRect, _ canvas: Canvas) -> CGRect {
        let t = canvas.t
        guard t.isStraight, canvas.scale > 0 else { return rect }
        func edge(_ v: CGFloat, _ k: Double, _ shift: Double) -> CGFloat { CGFloat((((Double(v) * k + shift) * canvas.scale).rounded() / canvas.scale - shift) / k) }
        let left = edge(rect.minX, t.a, t.tx), right = edge(rect.maxX, t.a, t.tx), top = edge(rect.minY, t.d, t.ty), bottom = edge(rect.maxY, t.d, t.ty)
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    private func draw(_ cell: LoomAtlasCell, _ rect: CGRect, _ canvas: Canvas, _ physics: LoomPhysicsSimulation, _ painter: Painter) {
        guard rect.width > 0, rect.height > 0, cell.width > 0, cell.height > 0, cell.opacity > 0 else { return }
        guard let source = source(cell.atlas, physics, painter) else { return }
        let across = cell.swapsAxes ? cell.height : cell.width, down = cell.swapsAxes ? cell.width : cell.height
        let shown = max(Double(rect.width) / Double(across), Double(rect.height) / Double(down)) * canvas.t.magnitude * canvas.scale
        let key = Key(atlas: cell.atlas, swapsAxes: cell.swapsAxes, flipsAcross: cell.flipsAcross, flipsDown: cell.flipsDown,
                      factor: Self.factor(width: source.width, height: source.height, pixelsPerPixel: shown))
        guard let picture = picture(key, of: source, like: cell, turn: painter.turn) else { return }
        let place = picture.picture.place(of: cell)
        guard place.x >= 0, place.y >= 0, place.x + place.width <= picture.picture.width, place.y + place.height <= picture.picture.height else { return }
        let x = rect.width / CGFloat(place.width), y = rect.height / CGFloat(place.height)
        let whole = CGRect(x: rect.minX - CGFloat(place.x) * x, y: rect.minY - CGFloat(place.y) * y, width: CGFloat(picture.picture.width) * x, height: CGFloat(picture.picture.height) * y)
        _ = (cell.opacity < 1 ? canvas.moved(0, 0, opacity: Double(cell.opacity)) : canvas).image(picture.id, rect, picture: whole, Radii(), time: 0, tint: nil)
    }

    private func source(_ atlas: String, _ physics: LoomPhysicsSimulation, _ painter: Painter) -> LoomAtlasPicture? {
        if let known = sources[atlas], known.picture != nil || known.turn == painter.turn {
            if known.turn != painter.turn { sources[atlas]?.turn = painter.turn }
            return known.picture
        }
        let picture = physics.atlasPicture(atlas) ?? LoomPhysicsSimulation.imageName(ofAtlas: atlas).flatMap { file($0, painter) }
        sources[atlas] = (picture, painter.turn)
        return picture
    }

    private func file(_ name: String, _ painter: Painter) -> LoomAtlasPicture? {
        guard case let .bitmap(id, _)? = painter.images.art(name) else { return nil }
        let width = Int(loom_image_width(id)), height = Int(loom_image_height(id)), count = width * height * 4
        guard width > 0, height > 0, max(width, height) <= Self.longestSide else { return nil }
        var pixels = [UInt8](repeating: 0, count: count)
        guard loom_image_copy(id, &pixels, count) else {
            painter.again(0.1)
            return nil
        }
        for i in stride(from: 0, to: count, by: 4) { pixels.swapAt(i, i + 2) }
        return LoomAtlasPicture(width: width, height: height, rgba: pixels)
    }

    private func picture(_ key: Key, of source: LoomAtlasPicture, like cell: LoomAtlasCell, turn: Int) -> Made? {
        if let last, last.key == key, last.made.turn == turn { return last.made }
        if var known = made[key] {
            known.turn = turn
            made[key] = known
            last = (key, known)
            return known
        }
        let turned = source.turned(like: cell)
        var pixels = turned.rgba, width = turned.width
        if key.factor > 1 {
            guard let enlarged = LoomImageSampling.apply(.enlarge(key.factor), to: pixels, width: width, height: turned.height) else { return nil }
            (pixels, width) = enlarged
        }
        let id = loom_image_create()
        guard loom_image_show(id, UInt32(width), UInt32(turned.height * key.factor), pixels, pixels.count) else {
            loom_image_close(id)
            return nil
        }
        let new = Made(id: id, picture: turned, turn: turn)
        made[key] = new
        last = (key, new)
        return new
    }

    func finish(turn: Int) {
        last = nil
        guard made.contains(where: { $0.value.turn != turn }) || sources.contains(where: { $0.value.turn != turn }) else { return }
        for (key, picture) in made where picture.turn != turn {
            loom_image_close(picture.id)
            made[key] = nil
        }
        sources = sources.filter { $0.value.turn == turn }
    }
}
#endif
