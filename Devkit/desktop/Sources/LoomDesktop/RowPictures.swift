import CLoomHost
import LoomCore

struct RowPicture {
    struct Setting: Equatable {
        let x: Double, y: Double, alpha: Double, scale: Double, scaleX: Double, scaleY: Double, generation: Int, left: Double, top: Double, right: Double, bottom: Double

        init?(_ canvas: Canvas, _ visible: Area, generation: Int) {
            guard canvas.t.isStraight, canvas.clips.isEmpty, canvas.blend == nil, canvas.frame == nil, canvas.mixing == nil, canvas.fade == 1, canvas.pressFactor == 1 else { return nil }
            (x, y, alpha, scale, scaleX, scaleY) = (canvas.t.tx, canvas.t.ty, canvas.alpha, canvas.scale, canvas.t.a, canvas.t.d)
            (left, top, right, bottom) = (visible.left, visible.top, visible.right, visible.bottom)
            self.generation = generation
        }
    }

    let setting: Setting
    var place: LoomStagePlace
    let count: UInt32
}

extension Painter {
    func drawRows(_ rows: Element, _ canvas: Canvas, _ visible: Area) -> Bool {
        guard replaysRows, swells.isEmpty, shakes.isEmpty, !animations.lending, !isFixture, rows.isLazy, restingRows.contains(rows),
              let setting = RowPicture.Setting(canvas, visible, generation: type.generation) else { return false }
        let pinned = pin(of: rows)?.row
        let touched = [hovered, hoverColored, hoverContent, selection?.element].compactMap { $0.flatMap { row(of: $0, in: rows) } }
        for row in rows.children where row !== pinned {
            let look = look(row)
            guard !look.skipped else { continue }
            let changed = row.touched, place = loom_stage_place()
            let isTouched = touched.contains { $0 === row }
            if !changed, !isTouched, let picture = look.picture, picture.setting == setting, loom_stage_replay(picture.place, picture.count) {
                look.picture?.place = place
                replayedRows += 1
                continue
            }
            if changed || look.picture == nil { forgetChanges(in: row) }
            let isTimed = timing { draw(row, look, canvas, visible) }
            let end = loom_stage_place()
            look.picture = isTimed || isTouched || place.frame == 0 || end.frame == 0 ? nil : RowPicture(setting: setting, place: place, count: end.start - place.start)
        }
        return true
    }

    private func row(of e: Element, in rows: Element) -> Element? {
        var node = e
        while let parent = node.parent {
            if parent === rows { return node }
            node = parent
        }
        return nil
    }

    private func forgetChanges(in e: Element) {
        if e.touched {
            e.touched = false
            (e.renderObject as? Look)?.reach = nil
        }
        for child in e.children { forgetChanges(in: child) }
    }
}
