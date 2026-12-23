import CLoomHost
import LoomCore

final class Still {
    private static let noMark = UInt32.max
    private static let refusalLimit = 2

    private var canvas: Canvas
    private var visible: Area
    private var frame: UInt32
    private var marks: (from: UInt32, to: UInt32)?
    private var refusals = 0
    private(set) var motions: RestingMotions

    init(_ canvas: Canvas, _ visible: Area, _ motions: RestingMotions, from: UInt32, at frame: UInt32) {
        (self.canvas, self.visible, self.motions, self.frame) = (canvas, visible, motions, frame)
        marks = Self.span(from: from)
        refusals = marks == nil ? 1 : 0
    }

    private static func span(from: UInt32) -> (from: UInt32, to: UInt32)? {
        guard from != noMark else { return nil }
        let to = loom_stage_mark()
        return to == noMark ? nil : (from, to)
    }

    func isKept(before frame: UInt32) -> Bool { self.frame &+ 1 == frame && refusals < Self.refusalLimit }

    func shows(_ canvas: Canvas, _ visible: Area) -> Bool { visible == self.visible && canvas.places(like: self.canvas) }

    func replay(at frame: UInt32) -> Bool {
        guard let kept = marks else { return false }
        let made = loom_stage_replay(kept.from, kept.to)
        guard made != .max else {
            marks = nil
            refusals += 1
            return false
        }
        marks = (UInt32(truncatingIfNeeded: made >> 32), UInt32(truncatingIfNeeded: made))
        refusals = 0
        self.frame = frame
        return true
    }

    func keep(_ canvas: Canvas, _ visible: Area, _ motions: RestingMotions, from: UInt32?, at frame: UInt32) {
        if !shows(canvas, visible) { (self.canvas, self.visible, refusals) = (canvas, visible, 0) }
        marks = from.flatMap { Self.span(from: $0) }
        if from != nil, marks == nil { refusals += 1 }
        (self.motions, self.frame) = (motions, frame)
    }
}

extension Canvas {
    var isDirect: Bool { blend == nil && frame == nil && mixing == nil }

    func places(like o: Canvas) -> Bool {
        t == o.t && alpha == o.alpha && pressFactor == o.pressFactor && scale == o.scale && fade == o.fade && viewport == o.viewport && clips == o.clips
    }
}
