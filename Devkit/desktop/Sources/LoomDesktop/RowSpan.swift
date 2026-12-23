import Foundation
import LoomCore

final class RowSpan {
    static let margin = 60.0

    let area: Area
    let reach: Double
    let animated: [ElementLink]

    private init(_ area: Area, reach: Double, animated: [ElementLink]) {
        self.area = area
        self.reach = reach
        self.animated = animated
    }

    private struct Survey {
        var area = Area.nowhere
        var reach = RowSpan.margin
        var animated: [ElementLink] = []
        var isBounded = true

        mutating func add(_ frame: Area) {
            area = Area(left: min(area.left, frame.left), top: min(area.top, frame.top), right: max(area.right, frame.right), bottom: max(area.bottom, frame.bottom))
        }

        mutating func visit(_ e: Element, x: Double, y: Double, _ painter: Painter) {
            let look = painter.look(e)
            RowSpan.clearTouch(e)
            guard isBounded, !look.skipped else {
                if look.cuts { isBounded = false }
                e.forEachDescendant(RowSpan.clearTouch)
                return
            }
            var x = x, y = y
            if !e.kind.isTransparent {
                x += e.frame.origin.x.native
                y += e.frame.origin.y.native
                add(Area(left: x, top: y, right: x + e.frame.width.native, bottom: y + e.frame.height.native))
                if painter.animations.covers(e) { animated.append(e.link) }
                if !RowSpan.staysInside(e, look) { isBounded = false }
                reach = max(reach, RowSpan.shadowReach(e))
            } else if e.isLazy {
                isBounded = false
            }
            for child in e.children { visit(child, x: x, y: y, painter) }
        }
    }

    private static func clearTouch(_ e: Element) {
        guard e.touched else { return }
        e.touched = false
        (e.renderObject as? Look)?.reach = nil
    }

    static func of(_ row: Element, _ painter: Painter) -> RowSpan? {
        var survey = Survey()
        survey.visit(row, x: 0, y: 0, painter)
        return survey.isBounded && !survey.area.isEmpty ? RowSpan(survey.area, reach: survey.reach, animated: survey.animated) : nil
    }

    private static func staysInside(_ e: Element, _ look: Look) -> Bool {
        let s = e.style
        guard !look.moves(e), !look.oneSided, !look.guarded, !look.groups, !look.hasParticleOverlay, !look.isShaded, !look.bendsBottom,
              look.blend == nil, look.blur == 0, look.children == nil, s.backdrop.isNull, s.mask.isNull, s.shader.isNull, s.ripple == nil, s.scrub == nil else { return false }
        switch s.gradient.fields?["type"]?.asString {
        case nil, "linear", "radial", "conic": break
        default: return false
        }
        switch e.kind {
        case .vstack, .hstack, .zstack, .wrap, .button, .rect, .circle, .spacer: return s.pathData.isEmpty
        case .text, .image, .media, .radialProgress, .divider, .svg: return !e.hasChildren && !s.casts
        default: return false
        }
    }

    private static func shadowReach(_ e: Element) -> Double {
        let plain = Double(e.style.shadow) * 4
        guard case let .record(shadow) = e.style.shadowStyle else { return plain }
        let radius = shadow["radius"]?.asDouble ?? 6
        return max(plain, 4 * radius + max(abs(shadow["x"]?.asDouble ?? 0), abs(shadow["y"]?.asDouble ?? radius / 3)))
    }
}

private extension ElementStyle {
    var casts: Bool { shadow > 0 || !shadowStyle.isNull }
}

extension Painter {
    func passesOver(_ row: Element, _ look: Look, _ canvas: Canvas, _ visible: Area) -> Bool {
        if row.touched || !look.isSurveyed {
            look.span = RowSpan.of(row, self)
            look.isSurveyed = true
        }
        guard let span = look.span, passesRows, !isFixture, canvas.t.isStraight else { return false }
        let area = canvas.t.area(span.area.rect), reach = max(RowSpan.margin, span.reach * canvas.t.magnitude)
        guard !area.touches(visible, within: reach) else { return false }
        for link in span.animated {
            guard let e = link.element, animations.rests(e, rest(e)) else { return false }
        }
        passedRows += 1
        return true
    }
}
