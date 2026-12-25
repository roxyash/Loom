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
        var isCut = false
        var stays = false
        var keeps = false
        var start: UInt32 = 0
        var end: UInt32 = 0
        var picture: UInt32 = 0
        var stamp: UInt32 = 0
        var others: [RowRecording.Picture] = []
        var area = Area.nowhere
        var x = 0.0
        var y = 0.0
        var made = 0
        var until = 0
        var pictures: [RowRecording.Picture] = []

        init(_ child: Element) { self.child = child }
    }

    struct Base: Equatable {
        let setting: RowRecording.Setting
        let visible: Area
    }

    var entries: [Entry] = []
    var base: Base?
    var x = 0.0
    var y = 0.0
    var number: UInt32 = 0
    var turn = 0
    var row: RowRecording?
    var isAway = false
    var rests = 0
    var wait = 0
    var misses = 0

    func judge() {
        var kept = 0
        for index in entries.indices where entries[index].state != .other { kept += 1 }
        guard kept * 4 < entries.count else {
            (misses, wait) = (0, 0)
            return
        }
        misses += 1
        guard misses > 1 else { return }
        wait = min(32, max(8, wait * 2))
        (rests, misses) = (turn + wait, 1)
    }

    func arrange(_ children: [Element], keeping isKept: Bool) -> [Entry] {
        var old = entries, next = 0
        entries = []
        guard isKept else { return children.map(Entry.init) }
        return children.map { child in
            var at = next
            while at < old.count, old[at].child !== child { at += 1 }
            guard at < old.count else { return Entry(child) }
            next = at + 1
            return old[at]
        }
    }
}

extension Painter {
    func drawBand(_ loop: Element, _ canvas: Canvas, _ visible: Area, _ paint: (Element) -> Void) -> Bool {
        guard on(1, takesRows), on(3, canvas.t.isEven), on(9, !drawsAsideOfBand), let setting = setting(of: loop, in: loop, on: canvas) else { return false }
        let id = ObjectIdentifier(loop), band = bands[id] ?? RowBand()
        bands[id] = band
        guard turn >= band.rests else {
            (band.turn, band.base, band.entries) = (turn, nil, [])
            return false
        }
        let base = RowBand.Base(setting: setting, visible: visible), number = loom_replay_number(), before = band.number, turn = turn, scale = canvas.scale
        let dx = (canvas.t.tx - band.x) * scale, dy = (canvas.t.ty - band.y) * scale, px = dx.rounded(), py = dy.rounded()
        let isKept = band.base != nil && on(12, band.base?.setting == base.setting) && on(13, band.base?.visible == base.visible) && on(14, before &+ 1 == number) && on(16, abs(dx - px) < 0.001 && abs(dy - py) < 0.001)
        let isStill = px == 0 && py == 0, x = isKept ? px / scale : 0, y = isKept ? py / scale : 0
        (band.base, band.x, band.y, band.number, band.turn) = (base, canvas.t.tx, canvas.t.ty, number, turn)
        let hasNews = news != pictureNews, hasLeaving = !transitions.isEmpty, isChanging = animations.isChanging
        var entries: [RowBand.Entry]
        if isKept, on(17, !loop.isRevised) { (entries, band.entries) = (band.entries, []) } else { entries = band.arrange(loop.children, keeping: isKept) }
        var first = -1, last = -1, shown = 0

        func replays(_ index: Int, through end: Int) -> Bool {
            let start = entries[index].start, stretch = loom_replay_across(before, start, entries[end].end, Float(x), Float(y))
            guard stretch.whole else { return false }
            let by = stretch.start &- start
            for at in index...end where entries[at].state == .whole {
                entries[at].start &+= by
                entries[at].end &+= by
                replayed += 1
            }
            return true
        }

        func flush() {
            guard first >= 0 else { return }
            let (from, to) = (first, last)
            first = -1
            guard !replays(from, through: to), !Guards.off(42) else { return }
            for index in from...to where entries[index].state == .whole {
                shown -= 1
                redraw(index)
            }
        }

        func redraw(_ index: Int) {
            let row = entries[index].row!
            (row.record.start, row.record.end) = (entries[index].start, entries[index].end)
            (row.number, row.visible) = (before, visible)
            row.origin = CGPoint(x: entries[index].x - x, y: entries[index].y - y)
            row.age = entries[index].until < turn ? RowRecording.longest : turn - 1 - entries[index].made
            if row.age > 0 { (row.isUsed, row.wait) = (true, 1) }
            draw(index)
        }

        func renew(_ index: Int) {
            let row = entries[index].row!
            if !row.isRenewed || Guards.off(48) { row.setting = nil }
            row.isRenewed.toggle()
        }

        func draw(_ index: Int) {
            let child = entries[index].child, outer = openBand
            (band.row, band.isAway) = (nil, false)
            openBand = band
            paint(child)
            openBand = outer
            var entry = RowBand.Entry(child)
            defer { entries[index] = entry }
            guard let row = band.row, on(20, row.animated.isEmpty), on(22, isAlone(row.element, in: child)) else { return }
            let frame = row.element.frame
            if band.isAway {
                entry.state = .away
            } else {
                guard on(25, row.number == number), on(79, row.emoji.isEmpty), on(26, !row.pictures.contains(where: \.next)) else { return }
                let pictures = row.pictures.filter { $0.id != 0 }
                entry.state = .whole
                (entry.start, entry.end, entry.isCut, entry.stays) = (row.record.start, row.record.end, row.isCut, row.stays)
                (entry.x, entry.y, entry.made) = (Double(row.origin.x), Double(row.origin.y), turn - row.age)
                entry.until = entry.made + RowRecording.longest - index % 32
                entry.keeps = !row.notes.isEmpty || !row.blocks.isEmpty || !row.changes.isEmpty
                (entry.picture, entry.stamp) = pictures.first.map { ($0.id, $0.stamp) } ?? (0, 0)
                if pictures.count > 1 { entry.others = Array(pictures.dropFirst()) }
                entry.pictures = row.pictures.filter { $0.hosted != nil }
            }
            entry.row = row
            entry.area = row.reach.map { canvas.t.area($0.offsetBy(dx: frame.minX, dy: frame.minY)) } ?? .everywhere
            var node = row.element.parent
            while !Guards.off(49), let e = node, e !== loop {
                e.acceptRevision()
                node = e.parent
            }
        }

        func holds(_ index: Int) -> Bool {
            guard on(27, !entries[index].child.isRevised) else { return false }
            guard isChanging || hasLeaving else { return true }
            let e = entries[index].row!.element
            return on(29, !(isChanging && animations.displaces(e))) && on(30, transitions.leaving(before: e).isEmpty) && on(31, !holdsLeaving(e, in: entries[index].child)) && on(32, !transitions.changes(e))
        }

        func holdsPictures(_ index: Int) -> Bool {
            if hasNews, !on(33, entries[index].pictures.allSatisfy(isAnsweredAsBefore)) { return false }
            guard on(34, entries[index].picture == 0 || loom_image_keep(entries[index].picture) == entries[index].stamp) else { return false }
            return on(35, entries[index].others.allSatisfy { loom_image_keep($0.id) == $0.stamp })
        }

        for index in entries.indices {
            guard entries[index].state != .other else {
                flush()
                draw(index)
                continue
            }
            if !isStill { entries[index].area = entries[index].area.moved(x, y) }
            let isHeld = holds(index)
            if isHeld, !entries[index].area.touches(visible, within: Guards.off(41) ? -60 : 60) {
                if entries[index].state == .whole { (entries[index].state, entries[index].pictures, entries[index].others) = (.away, [], []) }
                shown += 1
                continue
            }
            guard entries[index].state == .whole else {
                flush()
                draw(index)
                continue
            }
            entries[index].x += x
            entries[index].y += y
            let isShown = isHeld && holdsPictures(index)
            if isHeld, !isShown { renew(index) }
            guard isShown, on(36, entries[index].until >= turn), isStill || on(37, !entries[index].isCut) && on(38, !entries[index].stays), on(39, !entries[index].keeps || keepsRow(entries[index].row!)) else {
                flush()
                redraw(index)
                continue
            }
            if first >= 0, !on(40, entries[last].end == entries[index].start) { flush() }
            if first < 0 { first = index }
            last = index
            shown += 1
        }
        flush()
        rowsShown += shown
        if !Guards.off(50) { loop.acceptRevision() }
        band.entries = entries
        band.judge()
        return true
    }

    private func isAnsweredAsBefore(_ picture: RowRecording.Picture) -> Bool {
        guard let hosted = picture.hosted else { return true }
        if picture.id == 0, !on(43, picture.isPending == images.hostHandles(hosted.name)) { return false }
        let shown = images.host?(hosted.name, hosted.size)
        return on(44, shown?.next == nil) && (on(45, shown?.id ?? 0 == picture.id) || picture.isHeld && !Guards.off(46))
    }

    private func holdsLeaving(_ row: Element, in child: Element) -> Bool {
        var node = row
        while node !== child, transitions.leaving(lastIn: node).isEmpty, let parent = node.parent { node = parent }
        return !transitions.leaving(lastIn: node).isEmpty
    }

    private func isAlone(_ row: Element, in child: Element) -> Bool {
        var node = row
        while node !== child {
            guard let parent = node.parent, parent.kind.isTransparent, parent.children.count == 1 else { return false }
            node = parent
        }
        return true
    }

    private func keepsRow(_ row: RowRecording) -> Bool {
        guard on(47, row.notes.allSatisfy(\.isHeld)) else { return false }
        row.notes.forEach(images.keep)
        row.blocks.forEach(type.keep)
        row.changes.forEach { $0.keep(turn: turn) }
        return true
    }
}
