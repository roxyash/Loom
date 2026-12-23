import CLoomHost
import Foundation
import LoomCore

struct ConfettiPiece {
    let center: CGPoint
    let across: CGPoint
    let down: CGPoint
    let ink: Ink
    let isRound: Bool

    var reach: CGRect {
        let x = isRound ? hypot(across.x, down.x) : abs(across.x) + abs(down.x), y = isRound ? hypot(across.y, down.y) : abs(across.y) + abs(down.y)
        return CGRect(x: center.x - x, y: center.y - y, width: 2 * x, height: 2 * y)
    }

    func outline(_ canvas: Canvas) {
        let down = across.x * down.y < across.y * down.x ? CGPoint(x: -down.x, y: -down.y) : down
        func point(_ x: Double, _ y: Double) -> (x: Double, y: Double) {
            (Double(center.x) + Double(across.x) * x + Double(down.x) * y, Double(center.y) + Double(across.y) * x + Double(down.y) * y)
        }
        guard isRound else {
            let a = point(-1, -1), b = point(1, -1), c = point(1, 1), d = point(-1, 1)
            canvas.move(a.x, a.y)
            canvas.line(b.x, b.y)
            canvas.line(c.x, c.y)
            canvas.line(d.x, d.y)
            return loom_path_close()
        }
        let start = point(1, 0), arc = 0.5522847498
        canvas.move(start.x, start.y)
        for (x, y) in [(1.0, 0.0), (0.0, 1.0), (-1.0, 0.0), (0.0, -1.0)] {
            let a = point(x - y * arc, y + x * arc), b = point(-y + x * arc, x + y * arc), end = point(-y, x)
            canvas.cubic(a.x, a.y, b.x, b.y, end.x, end.y)
        }
        loom_path_close()
    }
}

extension Painter {
    func confetti(in e: Element, _ canvas: Canvas, _ bounds: CGRect, _ visible: Area) {
        guard let bodies, canvas.alpha > 0 else { return }
        let area = canvas.t.area(bounds), seen = area.shared(visible)
        guard !seen.isEmpty else { return }
        let canvas = viewed(e, canvas)
        var batches: [UInt32: [ConfettiPiece]] = [:]
        bodies.confetti(in: e) { piece in
            let ink = piece.ink.faded(canvas.alpha).packed
            if ink & 0xff > 0, canvas.t.area(piece.reach).touches(seen) { batches[ink, default: []].append(piece) }
        }
        guard !batches.isEmpty else { return }
        loom_clip_push(Float(area.left), Float(area.top), Float(area.width), Float(area.height))
        for (ink, pieces) in batches.sorted(by: { $0.key < $1.key }) {
            loom_path_begin()
            for piece in pieces { piece.outline(canvas) }
            loom_path_fill(ink, false)
        }
        loom_clip_pop()
    }
}
