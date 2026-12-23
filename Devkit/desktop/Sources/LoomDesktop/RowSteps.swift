import Foundation
import LoomCore

struct RowStep {
    let outer: Int32
    let fill: Int32
    let origin: CGPoint
    let size: CGSize
    let leaf: (element: Element, look: Look)?
}

final class RowSteps {
    private(set) var list: [RowStep]?
    private(set) var fills: [(ink: Ink, radii: Radii)] = []

    init(_ row: Element, in painter: Painter) {
        var steps: [RowStep] = []
        if row.hasChildren, collect(row, outer: -1, in: painter, into: &steps) { list = steps } else { fills = [] }
    }

    private func collect(_ e: Element, outer: Int32, in painter: Painter, into steps: inout [RowStep]) -> Bool {
        let look = painter.look(e)
        if look.skipped { return true }
        let isTransparent = e.kind.isTransparent, leaf = !e.hasChildren
        guard isTransparent || look.isPlain && !e.rightToLeft else { return false }
        guard leaf || e.kind != .forEach && painter.showsPlainly(e) else { return false }
        if isTransparent { return e.children.allSatisfy { collect($0, outer: outer, in: painter, into: &steps) } }
        if leaf {
            if !look.isFrameOnly { steps.append(RowStep(outer: outer, fill: -1, origin: e.frame.origin, size: e.frame.size, leaf: (e, look))) }
            return true
        }
        guard !look.draws, !look.clips, !look.groups, look.children == nil, !e.kind.isScroll, look.surface.isBorderless else { return false }
        let ink = look.surface.ink
        if let ink { fills.append((ink, look.radii(e, e.frame.size))) }
        let index = Int32(steps.count)
        steps.append(RowStep(outer: outer, fill: ink == nil ? -1 : Int32(fills.count - 1), origin: e.frame.origin, size: e.frame.size, leaf: nil))
        return e.children.allSatisfy { collect($0, outer: index, in: painter, into: &steps) }
    }
}
