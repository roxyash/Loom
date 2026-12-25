import CLoomHost
import Foundation
import LoomCore

final class RowBand {
    enum State {
        case away
        case whole
        case other
    }

    struct Entry {
        let child: Element
        var row: RowRecording?
        var state = State.other
        var start: UInt32 = 0
        var end: UInt32 = 0
        var area = Area.nowhere
        var x = 0.0
        var y = 0.0
        var until = 0
        var isCut = false
        var stays = false
        var keeps = false
        var pictures: [RowRecording.Picture] = []
    }

    struct Base: Equatable {
        let setting: RowRecording.Setting
        let viewport: Area
    }

    var entries: [Entry] = []
    var base: Base?
    var x = 0.0
    var y = 0.0
    var number: UInt32 = 0
    var turn = 0
    var rowsSeen = 0
    var row: RowRecording?
    var isAway = false
}

extension Painter {
    func drawBand(_ loop: Element, _ canvas: Canvas, _ visible: Area, _ paint: (Element) -> Void) -> Bool {
        guard takesRows, isListing, canvas.t.isEven, canvas.clips.isEmpty, canvas.blend == nil, canvas.frame == nil, canvas.mixing == nil, !canvas.isExact, !exactRows, !drawsAsideOfBand,
              hoverContent == nil, lively.isEmpty || !lively.contains(ObjectIdentifier(loop)) else { return false }
        let id = ObjectIdentifier(loop), band: RowBand
        if let known = bands[id] { band = known } else {
            band = RowBand()
            bands[id] = band
        }
        let setting = RowRecording.Setting(place: Affine(a: canvas.t.a, d: canvas.t.d), alpha: canvas.alpha, fade: canvas.fade, scale: canvas.scale, palette: type.generation, icons: images.generation,
                                           foreground: loop.effectiveForeground, reducesMotion: reducesMotion)
        let base = RowBand.Base(setting: setting, viewport: visible)
        let number = loom_replay_number(), dx = canvas.t.tx - band.x, dy = canvas.t.ty - band.y
        let px = (dx * canvas.scale).rounded(), py = (dy * canvas.scale).rounded()
        let isKept = band.base == base && band.number &+ 1 == number && band.turn == turn - 1 && abs(dx * canvas.scale - px) < 0.001 && abs(dy * canvas.scale - py) < 0.001
        let shift = (x: isKept ? px / canvas.scale : 0, y: isKept ? py / canvas.scale : 0), isStill = px == 0 && py == 0
        let before = band.number
        (band.base, band.x, band.y, band.number, band.turn) = (base, canvas.t.tx, canvas.t.ty, number, turn)
        let children = loop.children, pin = pin(of: loop), hasNews = news != pictureNews, hasLeaving = !transitions.isEmpty, isChanging = animations.isChanging
        var old = band.entries, next = 0, made: [RowBand.Entry] = [], first = 0, isRun = false
        band.entries = []
        made.reserveCapacity(children.count)

        func flush() {
            guard isRun else { return }
            isRun = false
            let start = made[first...].first { $0.state == .whole }!.start, end = made[first...].last { $0.state == .whole }!.end
            let stretch = loom_replay(before, start, end, Float(shift.x), Float(shift.y))
            if stretch.whole {
                let by = stretch.start &- start
                for index in first..<made.count where made[index].state == .whole {
                    made[index].start = made[index].start &+ by
                    made[index].end = made[index].end &+ by
                    replayed += 1
                }
                return
            }
            for index in first..<made.count where made[index].state == .whole { made[index] = redraw(made[index]) }
        }

        func redraw(_ entry: RowBand.Entry) -> RowBand.Entry {
            if isKept, let row = entry.row, entry.state == .whole {
                row.record.start = entry.start
                row.record.end = entry.end
                row.number = before
                row.origin = CGPoint(x: entry.x - shift.x, y: entry.y - shift.y)
                row.visible = visible
                row.age = RowRecording.longest - max(0, entry.until - turn) - 1
                if row.age > 0 { (row.isUsed, row.wait) = (true, 1) }
            }
            return draw(entry.child)
        }

        func draw(_ child: Element) -> RowBand.Entry {
            var entry = RowBand.Entry(child: child)
            (band.rowsSeen, band.row, band.isAway) = (0, nil, false)
            let outer = openBand
            openBand = band
            paint(child)
            openBand = outer
            guard band.rowsSeen == 1, let row = band.row, !row.element.isRevised, row.animated.isEmpty, child !== pin?.row, isPlainPath(from: row.element, to: child) else { return entry }
            entry.row = row
            let frame = row.element.frame
            entry.area = row.reach.map { canvas.t.area($0.offsetBy(dx: frame.minX, dy: frame.minY)) } ?? .everywhere
            if band.isAway {
                entry.state = .away
            } else {
                guard row.fits, row.setting != nil, row.number == number, !row.pictures.contains(where: { $0.id == 0 || $0.next }) else { return entry }
                entry.state = .whole
                (entry.start, entry.end, entry.isCut, entry.stays) = (row.record.start, row.record.end, row.isCut, row.stays)
                (entry.x, entry.y) = (Double(row.origin.x), Double(row.origin.y))
                entry.until = turn + RowRecording.longest - row.age
                entry.keeps = !row.notes.isEmpty || !row.blocks.isEmpty || !row.changes.isEmpty
                entry.pictures = row.pictures
            }
            var node = row.element.parent
            while let e = node, e !== loop {
                e.acceptRevision()
                node = e.parent
            }
            return entry
        }

        func holds(_ entry: RowBand.Entry) -> Bool {
            guard let row = entry.row, !entry.child.isRevised, entry.child !== pin?.row else { return false }
            if isChanging, animations.displaces(row.element) { return false }
            if hasLeaving, !transitions.leaving(before: row.element).isEmpty || !transitions.leaving(lastIn: entry.child).isEmpty || transitions.changes(row.element) { return false }
            return true
        }

        func holdsPictures(_ entry: RowBand.Entry) -> Bool {
            for picture in entry.pictures {
                if hasNews, let hosted = picture.hosted {
                    let shown = images.host?(hosted.name, hosted.size)
                    guard shown?.next == nil, picture.isHeld || shown?.id ?? 0 == picture.id else { return false }
                }
                guard loom_image_keep(picture.id) == picture.stamp else { return false }
            }
            return true
        }

        for child in children {
            var found: RowBand.Entry?
            if isKept {
                var at = next
                while at < old.count, old[at].child !== child { at += 1 }
                if at < old.count {
                    found = old[at]
                    old[at].row = nil
                    next = at + 1
                }
            }
            guard var entry = found, entry.state != .other else {
                flush()
                made.append(draw(child))
                continue
            }
            entry.area = entry.area.moved(shift.x, shift.y)
            let isNear = entry.area.touches(visible, within: 60)
            if holds(entry), entry.state == .away || !isNear {
                if !isNear {
                    entry.state = .away
                    (entry.pictures, entry.isCut, entry.keeps) = ([], false, false)
                    showInBand(entry.row!)
                    made.append(entry)
                    continue
                }
                flush()
                made.append(draw(child))
                continue
            }
            entry.x += shift.x
            entry.y += shift.y
            guard holds(entry), entry.until >= turn, isStill || !entry.isCut && !entry.stays, holdsPictures(entry), !entry.keeps || keepsRow(entry.row!) else {
                flush()
                made.append(redraw(entry))
                continue
            }
            showInBand(entry.row!)
            if isStill || entry.area.isInside(visible) {
                if isRun, let last = made.last(where: { $0.state == .whole }), last.end != entry.start { flush() }
                if !isRun { (isRun, first) = (true, made.count) }
                made.append(entry)
                continue
            }
            flush()
            let stretch = loom_replay(before, entry.start, entry.end, Float(shift.x), Float(shift.y))
            if stretch.whole {
                (entry.start, entry.end) = (stretch.start, stretch.end)
                replayed += 1
                made.append(entry)
            } else {
                made.append(redraw(entry))
            }
        }
        flush()
        band.entries = made
        return true
    }

    private func isPlainPath(from row: Element, to child: Element) -> Bool {
        var node = row
        while node !== child {
            guard let parent = node.parent, parent.kind.isTransparent, parent.children.count == 1 else { return false }
            node = parent
        }
        return true
    }

    private func keepsRow(_ row: RowRecording) -> Bool {
        guard row.notes.allSatisfy(\.isHeld) else { return false }
        row.notes.forEach(images.keep)
        row.blocks.forEach(type.keep)
        row.changes.forEach { $0.keep(turn: turn) }
        return true
    }
}
