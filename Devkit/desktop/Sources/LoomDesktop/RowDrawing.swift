import CLoomHost
import Foundation
import LoomCore

final class RowDrawing {
    enum Step {
        case still(UInt32)
        case live(Element, x: Double, y: Double)
    }

    private static let failed: UInt32 = 0
    private static let empty = UInt32.max
    private static let margin = 60.0
    private let size: CGSize
    private let scale: Double
    private let origin: (x: Double, y: Double)
    private(set) var steps: [Step] = []
    private var blocks: [TextBlock] = []
    var motions: [Animations.Motion] = []
    private var reach: Area?
    private var contents: [ShownContent] = []
    private(set) var settling: [Element] = []
    private(set) var fails = false
    var stirs: Bool?

    init(_ row: Element, on canvas: Canvas) {
        size = row.frame.size
        scale = canvas.scale
        origin = Self.origin(of: row, on: canvas)
    }

    deinit {
        for case let .still(id) in steps { loom_recording_free(id) }
    }

    private static func origin(of row: Element, on canvas: Canvas) -> (x: Double, y: Double) {
        (canvas.t.tx + row.frame.origin.x.native, canvas.t.ty + row.frame.origin.y.native)
    }

    func serves(_ row: Element, on canvas: Canvas) -> Bool {
        size == row.frame.size && scale == canvas.scale && !row.children.contains(where: \.touched)
    }

    func fail() { fails = true }

    func keep(_ block: TextBlock) { blocks.append(block) }

    func keep(_ content: ShownContent) { contents.append(content) }

    func awaitRest(of e: Element) { settling.append(e) }

    func cover(_ extent: RowExtent) {
        reach = extent.roams ? nil : Area(left: extent.area.left - origin.x, top: extent.area.top - origin.y, right: extent.area.right - origin.x, bottom: extent.area.bottom - origin.y)
    }

    func isSeen(_ row: Element, on canvas: Canvas, _ visible: Area) -> Bool {
        guard let reach else { return true }
        let origin = Self.origin(of: row, on: canvas)
        return Area(left: reach.left + origin.x, top: reach.top + origin.y, right: reach.right + origin.x, bottom: reach.bottom + origin.y).touches(visible, within: Self.margin)
    }

    func hold(_ type: Typesetter, _ animations: Animations, turn: Int) {
        for block in blocks { type.keep(block) }
        for motion in motions { animations.keep(motion) }
        for content in contents { content.stay(turn) }
    }

    func open() -> Bool { loom_recording_begin() }

    func close() {
        let id = loom_recording_end()
        if id == Self.failed { fails = true } else if id != Self.empty { steps.append(.still(id)) }
    }

    func leave(_ e: Element, on canvas: Canvas) { steps.append(.live(e, x: canvas.t.tx - origin.x, y: canvas.t.ty - origin.y)) }

    func replay(_ row: Element, on canvas: Canvas, live: (Element, Canvas) -> Void) {
        let origin = Self.origin(of: row, on: canvas), shift = (x: Float(origin.x - self.origin.x), y: Float(origin.y - self.origin.y))
        for step in steps {
            switch step {
            case let .still(id):
                if !loom_recording_paint(id, shift.x, shift.y) { fails = true }
            case let .live(e, x, y):
                var place = canvas
                (place.t.tx, place.t.ty) = (origin.x + x, origin.y + y)
                live(e, place)
            }
        }
    }
}

final class RowExtent {
    private(set) var area = Area.nowhere
    private(set) var roams = false

    func add(_ e: Element, _ area: Area, roams: Bool = false) {
        let look = 3 * max(0, Double(e.style.blur)) + (LoomShadowPlan(e.style).map { Double(3 * abs($0.radius) + abs($0.offset.width) + abs($0.offset.height)) } ?? 0)
        self.area = self.area.joined(Area(left: area.left - look, top: area.top - look, right: area.right + look, bottom: area.bottom + look))
        self.roams = self.roams || roams
    }
}

struct RowPace {
    private static let longest = 5
    private static let pause = 4
    private var isUnused = false
    private var wasted = 0
    private var resumes = 0

    mutating func use() { (isUnused, wasted) = (false, 0) }

    func waits(at turn: Int) -> Bool { turn < resumes }

    mutating func rest(from turn: Int) { resumes = max(resumes, turn + Self.pause) }

    mutating func records(at turn: Int) -> Bool {
        if isUnused {
            isUnused = false
            wasted = min(wasted + 1, Self.longest)
            resumes = turn + 1 << wasted
        }
        guard turn >= resumes else { return false }
        isUnused = true
        return true
    }
}

struct RowRecording {
    let drawing: RowDrawing
    let row: Element
    let visible: Area
}

extension Canvas {
    var onlyMoves: Bool {
        t.a == 1 && t.b == 0 && t.c == 0 && t.d == 1 && alpha == 1 && pressFactor == 1 && fade == 1 && clips.isEmpty && blend == nil && frame == nil && mixing == nil
    }
}

extension Look {
    func isStill(_ e: Element, _ type: Typesetter) -> Bool {
        let s = e.style
        guard opacity == 1, blur == 0, blend == nil, !moves(e), !oneSided, !guarded, !hasParticleOverlay, !hasMask, !isShaded, children == nil, !groups, !clips, !e.kind.isScroll, !s.hasStateContent else { return false }
        switch e.kind {
        case .vstack, .hstack, .zstack, .spacer, .button, .wrap, .rect, .circle: break
        case .text: guard Self.isStill(text: s, type.text(e, drawing: true, ink: nil).content), !Self.outlinesLines(e, type) else { return false }
        default: return false
        }
        guard case .custom = surface else { return true }
        return Self.isStill(surface: s)
    }

    private static func isStill(text s: ElementStyle, _ content: Typesetter.Content) -> Bool {
        s.secretText.isEmpty && s.counter.isEmpty && s.glyphRange.isNull && content.quotes.isEmpty && !content.marks.contains { $0.spoiler || $0.image != nil }
    }

    private static func outlinesLines(_ e: Element, _ type: Typesetter) -> Bool {
        guard !type.text(e).content.backgrounds.isEmpty else { return false }
        return type.placed(e).backgrounds.contains { if case let .block(rects) = $0.0 { rects.count > 1 } else { false } }
    }

    private static func isStill(surface s: ElementStyle) -> Bool {
        guard s.ripple == nil, s.pressColor == nil, s.hoverColor == nil, s.pathData.isEmpty, s.backdrop == .null, s.shader == .null, s.dash == .null else { return false }
        if LoomShadowPlan(s)?.usesPath == false { return false }
        guard s.gradient != .null else { return true }
        guard case let .record(gradient) = s.gradient else { return false }
        return gradient["type"].map { $0.asString == "linear" } ?? true
    }
}

extension Painter {
    private static let settleTurns = 8

    func drawRow(_ row: Element, _ look: Look, _ canvas: Canvas, _ visible: Area) -> Bool {
        if look.drawing == nil, look.pace.waits(at: turn) { return false }
        guard canvas.onlyMoves else { return false }
        guard animations.leaves(row) || animations.resting(row, rest(of: row)) != nil else {
            look.drawing = nil
            look.pace.rest(from: turn)
            return false
        }
        if let drawing = look.drawing, drawing.serves(row, on: canvas) {
            if drawing.fails { return false }
            drawing.hold(type, animations, turn: turn)
            replayedRows += 1
            look.pace.use()
            guard drawing.isSeen(row, on: canvas, visible) else {
                if drawing.settling.isEmpty { return true }
                if drawing.stirs == nil || turn % Self.settleTurns == 0 {
                    let (settled, stirs) = stirring(drawing.settling)
                    drawing.stirs = stirs
                    if settled { look.drawing = nil }
                }
                if drawing.stirs == true { again(1.0 / 60) }
                return true
            }
            drawing.replay(row, on: canvas) { draw($0, self.look($0), $1, visible) }
            if drawing.fails {
                look.drawing = nil
                again(0)
            } else if drawing.settling.contains(where: { isAtRest($0, self.look($0)) }) {
                look.drawing = nil
            }
            return true
        }
        look.drawing = nil
        guard look.pace.records(at: turn), look.changes == nil, look.isStill(row, type) else { return false }
        let drawing = RowDrawing(row, on: canvas)
        guard drawing.open() else { return false }
        settle(row)
        let outer = (extent: extent, kept: animations.startKeeping()), extent = RowExtent()
        self.extent = extent
        recording = RowRecording(drawing: drawing, row: row, visible: visible)
        draw(row, look, canvas, .everywhere)
        recording = nil
        drawing.close()
        drawing.cover(extent)
        drawing.motions = animations.finishKeeping(outer.kept)
        self.extent = outer.extent
        look.drawing = drawing
        return true
    }

    func drawPart(_ e: Element, _ look: Look, _ canvas: Canvas, of recording: RowRecording) -> Bool {
        let drawing = recording.drawing
        if e === recording.row || look.isStill(e, type) {
            if isAtRest(e, look) {
                if let content = look.changes { drawing.keep(content) }
                return false
            }
            drawing.awaitRest(of: e)
        }
        drawing.close()
        drawing.leave(e, on: canvas)
        self.recording = nil
        draw(e, look, canvas, recording.visible)
        self.recording = recording
        if !drawing.open() { drawing.fail() }
        return true
    }

    private func stirring(_ parts: [Element]) -> (settled: Bool, stirs: Bool) {
        let settled = parts.contains { e in
            if animations.covers(e) { _ = animated(e) }
            return isAtRest(e, self.look(e))
        }
        return (settled, parts.contains { animations.stirs($0) })
    }

    private func isAtRest(_ e: Element, _ look: Look) -> Bool {
        (animations.leaves(e) || animations.resting(e, rest(of: e)) != nil) && look.changes?.isSettled(e, turn) != false
    }

    func forgetRow(of e: Element) {
        for x in sequence(first: e, next: \.parent) { (x.renderObject as? Look)?.drawing = nil }
    }

    private func settle(_ e: Element) {
        if e.touched { (e.touched, self.look(e).reach) = (false, nil) }
        for child in e.children { settle(child) }
    }
}
