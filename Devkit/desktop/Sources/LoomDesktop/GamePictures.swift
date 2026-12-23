#if os(Linux) || os(Windows)
import CLoomHost
import Foundation
import Loom2D
import LoomCore

final class GamePictures {
    struct Detail: Hashable {
        var side = 1
        var factor = 1
        var halvings = 0

        var texels: Double { Double(factor) / Double(1 << halvings) }
    }

    private enum Part: Hashable {
        case cell(LoomSheetCell)
        case block(LoomTileBlock, of: ObjectIdentifier)
    }

    private struct Key: Hashable {
        let part: Part
        let detail: Detail
    }

    private struct Made {
        let id: UInt32
        let bytes: Int
        let edition: Int
        let arrivals: Int?
        var turn: Int
    }

    private struct ShownMap {
        let editions: LoomTileEditions
        var pixels = 0.0
        var detail = Detail()
        var turn = -1
    }

    private struct Sheet {
        var picture: LoomSheetPicture?
        var failed = false
        var turn: Int
        var bytes: Int { picture?.rgba.count ?? 0 }
    }

    private static let longestSide = 2048
    private static let blockSide = 512
    private static let smallestWork = 1 << 16
    private static let mostHalvings = 4
    private static let coarsest = 16

    var limit = 64 << 20
    var spare = 16 << 20
    var work = 6 * blockSide * blockSide
    private var made: [Key: Made] = [:]
    private var maps: [ObjectIdentifier: ShownMap] = [:]
    private var sheets: [String: Sheet] = [:]
    private var arrivals = 0
    private var turn = -1
    private var left = 0
    private var shown = 0
    private var refused = false
    private(set) var coarser = 0
    private(set) var bytes = 0

    var count: Int { made.values.reduce(0) { $0 + ($1.id == 0 ? 0 : 1) } }

    deinit { for picture in made.values where picture.id != 0 { loom_image_close(picture.id) } }

    static func detail(_ pixels: Double, width: Int, height: Int, tiles: Bool) -> Detail {
        var detail = Detail()
        let longest = max(width, height)
        guard longest > 0, pixels.isFinite, pixels > 0 else { return detail }
        if pixels > 1 {
            detail.factor = Int((min(pixels, Double(longestSide)) - 0.001).rounded(.up))
        } else {
            while detail.halvings < mostHalvings, pixels * Double(2 << detail.halvings) <= 1.001 { detail.halvings += 1 }
        }
        if tiles {
            detail.side = LoomShownTilemap.longestSide
            while detail.side > 1, (detail.side * longest * detail.factor) >> detail.halvings > blockSide { detail.side /= 2 }
            while detail.halvings > 0, (detail.side * width | detail.side * height) & ((1 << detail.halvings) - 1) != 0 { detail.halvings -= 1 }
        }
        detail.factor = max(1, min(detail.factor, longestSide / (detail.side * longest)))
        while (detail.side * longest) >> detail.halvings > longestSide { detail.halvings += 1 }
        return detail
    }

    func paint(_ element: Element, _ canvas: Canvas, _ bounds: CGRect, _ visible: Area, _ physics: LoomPhysicsSimulation, _ painter: Painter) {
        if turn != painter.turn { (turn, left, shown, refused) = (painter.turn, work, 0, false) }
        let pixels = canvas.t.magnitude * canvas.scale
        if let cell = physics.sprite(of: element) {
            guard cell.width > 0, cell.height > 0, bounds.width > 0, bounds.height > 0 else { return }
            let scale = max(Double(bounds.width) / Double(cell.width), Double(bounds.height) / Double(cell.height))
            let detail = Self.detail(scale * pixels / Double(1 << coarser), width: cell.width, height: cell.height, tiles: false)
            guard let picture = cellPicture(cell, detail, physics, painter) else { return }
            _ = canvas.image(picture, bounds, picture: bounds, Radii(), time: 0, tint: nil)
        } else if let map = physics.tilemap(of: element), let back = canvas.t.inverse {
            paint(map, back.bounds(visible.shared(canvas.t.area(bounds)).rect), pixels, canvas, physics, painter)
        }
    }

    private func paint(_ map: LoomShownTilemap, _ seen: CGRect, _ pixels: Double, _ canvas: Canvas, _ physics: LoomPhysicsSimulation, _ painter: Painter) {
        let owner = ObjectIdentifier(map.editions), detail = detail(of: map, owner, Double(map.scale) * pixels, painter)
        for atlas in map.atlases where sheets[atlas] != nil { _ = sheet(atlas, physics, painter) }
        let blocks = map.blocks(near: seen, side: detail.side).map { (block: $0, frame: map.frame(of: $0)) }
        var ready: [(id: UInt32, frame: CGRect)] = [], isWhole = true
        for (block, frame) in blocks where frame.intersects(seen) {
            guard let picture = blockPicture(block, of: map, owner, detail, physics, painter) else {
                isWhole = false
                continue
            }
            if picture != 0 { ready.append((picture, frame)) }
        }
        if !isWhole {
            for (key, known) in made where known.id != 0 && key.detail != detail {
                guard case .block(let block, of: owner) = key.part, map.frame(of: block).intersects(seen) else { continue }
                made[key]?.turn = turn
                ready.insert((known.id, map.frame(of: block)), at: 0)
            }
        }
        for (id, frame) in ready { _ = canvas.image(id, frame, picture: frame, Radii(), time: 0, tint: nil) }
        if isWhole {
            for (block, frame) in blocks where left > 0 && !frame.intersects(seen) { _ = blockPicture(block, of: map, owner, detail, physics, painter) }
        }
    }

    private func detail(of map: LoomShownTilemap, _ owner: ObjectIdentifier, _ pixels: Double, _ painter: Painter) -> Detail {
        var known = maps[owner] ?? ShownMap(editions: map.editions)
        guard known.turn != turn else { return known.detail }
        let exact = Self.detail(pixels / Double(1 << coarser), width: map.tileWidth, height: map.tileHeight, tiles: true)
        let moves = known.turn == turn - 1 && known.pixels != pixels && 0.5...2 ~= pixels / Double(1 << coarser) / known.detail.texels
        if moves, exact != known.detail { painter.again(1.0 / 60) } else { known.detail = exact }
        (known.pixels, known.turn) = (pixels, turn)
        maps[owner] = known
        return known.detail
    }

    private func cellPicture(_ cell: LoomSheetCell, _ detail: Detail, _ physics: LoomPhysicsSimulation, _ painter: Painter) -> UInt32? {
        let key = Key(part: .cell(cell), detail: detail)
        if let known = made[key] {
            sheets[cell.atlas]?.turn = turn
            return seen(known, key)
        }
        guard !refused, let sheet = sheet(cell.atlas, physics, painter), let picture = LoomSheetPicture(cell, of: sheet, halvings: detail.halvings) else { return nil }
        return keep(picture, key, edition: 0, isWhole: true)
    }

    private func blockPicture(_ block: LoomTileBlock, of map: LoomShownTilemap, _ owner: ObjectIdentifier, _ detail: Detail, _ physics: LoomPhysicsSimulation, _ painter: Painter) -> UInt32? {
        let key = Key(part: .block(block, of: owner), detail: detail), known = made[key], edition = map.edition(of: block)
        if let known, known.edition == edition, known.arrivals ?? arrivals == arrivals { return seen(known, key) }
        guard left > 0, !refused else {
            if !refused { painter.again(1.0 / 60) }
            return known.flatMap { seen($0, key) }
        }
        let (picture, isWhole) = map.picture(of: block, halvings: detail.halvings) { sheet($0, physics, painter) }
        left -= max(Self.smallestWork, (picture.map { $0.width * $0.height } ?? 0) * detail.factor * detail.factor)
        return keep(picture, key, edition: edition, isWhole: isWhole)
    }

    private func seen(_ known: Made, _ key: Key) -> UInt32 {
        if known.turn != turn {
            made[key]?.turn = turn
            shown += known.bytes
        }
        return known.id
    }

    private func keep(_ picture: LoomSheetPicture?, _ key: Key, edition: Int, isWhole: Bool) -> UInt32? {
        drop(key)
        guard let picture else {
            made[key] = Made(id: 0, bytes: 0, edition: edition, arrivals: isWhole ? nil : arrivals, turn: turn)
            return 0
        }
        let factor = key.detail.factor, bytes = picture.rgba.count * factor * factor
        shown += bytes
        if self.bytes + bytes > limit { dropUnseen(to: limit - bytes) }
        guard self.bytes + bytes <= limit else {
            refused = true
            return nil
        }
        guard let (pixels, width) = factor > 1 ? LoomImageSampling.apply(.enlarge(factor), to: picture.rgba, width: picture.width, height: picture.height) : (picture.rgba, picture.width) else { return nil }
        let id = loom_image_create()
        guard loom_image_show(id, UInt32(width), UInt32(picture.height * factor), pixels, pixels.count) else {
            loom_image_close(id)
            return nil
        }
        made[key] = Made(id: id, bytes: bytes, edition: edition, arrivals: isWhole ? nil : arrivals, turn: turn)
        self.bytes += bytes
        return id
    }

    private func drop(_ key: Key) {
        guard let old = made.removeValue(forKey: key) else { return }
        bytes -= old.bytes
        if old.id != 0 { loom_image_close(old.id) }
    }

    private func dropUnseen(to most: Int) {
        for (key, _) in made.filter({ $0.value.turn != turn && $0.value.id != 0 }).sorted(by: { $0.value.turn < $1.value.turn }) {
            guard bytes > most else { return }
            drop(key)
        }
    }

    private func sheet(_ atlas: String, _ physics: LoomPhysicsSimulation, _ painter: Painter) -> LoomSheetPicture? {
        if let known = sheets[atlas], known.picture != nil || known.failed || known.turn == turn {
            sheets[atlas]?.turn = turn
            return known.picture
        }
        var sheet = Sheet(turn: turn)
        if let art = physics.atlasPicture(atlas) {
            if fits(atlas, art.width, art.height) { sheet.picture = art } else { sheet.failed = true }
        } else if let name = LoomPhysicsSimulation.imageName(ofAtlas: atlas) {
            (sheet.picture, sheet.failed) = file(name, painter)
        }
        if sheet.picture != nil { arrivals += 1 }
        sheets[atlas] = sheet
        return sheet.picture
    }

    private func file(_ name: String, _ painter: Painter) -> (LoomSheetPicture?, failed: Bool) {
        guard let art = painter.images.art(name) else { return (nil, false) }
        guard case let .bitmap(id, _) = art, loom_image_state(id) != 2 else {
            Log.note("the sheet \(name) has no pixels to draw")
            return (nil, true)
        }
        let width = Int(loom_image_width(id)), height = Int(loom_image_height(id)), count = width * height * 4
        guard count > 0 else { return (nil, false) }
        guard fits(name, width, height) else { return (nil, true) }
        var pixels = [UInt8](repeating: 0, count: count)
        guard loom_image_copy(id, &pixels, count) else { return (nil, false) }
        for i in stride(from: 0, to: count, by: 4) { pixels.swapAt(i, i + 2) }
        return (LoomSheetPicture(width: width, height: height, rgba: pixels), false)
    }

    private func fits(_ name: String, _ width: Int, _ height: Int) -> Bool {
        if sheets.values.reduce(width * height * 4, { $0 + $1.bytes }) <= limit { return true }
        Log.note("the sheet \(name) of \(width) x \(height) pixels does not fit into \(limit >> 20) MB")
        return false
    }

    func finish(turn: Int) {
        guard !made.isEmpty || !maps.isEmpty || !sheets.isEmpty else { return }
        self.turn = turn
        maps = maps.filter { $0.value.turn == turn }
        sheets = sheets.filter { $0.value.turn == turn }
        for (key, picture) in made where picture.turn != turn {
            switch key.part {
            case let .cell(cell): if sheets[cell.atlas] == nil { drop(key) }
            case let .block(_, of: owner): if maps[owner]?.detail != key.detail { drop(key) }
            }
        }
        dropUnseen(to: spare + made.values.reduce(0) { $0 + ($1.turn == turn ? $1.bytes : 0) })
        guard refused ? coarser < Self.coarsest : coarser > 0 && shown * 4 <= limit / 4 * 3 else { return }
        coarser += refused ? 1 : -1
        refused = false
        loom_host_redraw()
    }
}
#endif
