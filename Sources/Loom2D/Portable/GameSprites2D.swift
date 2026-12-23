import Foundation
import LoomCore
import LoomGame
import LoomUI

public struct LoomAtlasCell: Equatable {
    public var atlas: String
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int
    public var flipsAcross = false
    public var flipsDown = false
    public var swapsAxes = false
    public var opacity: Float = 1
}

public struct LoomAtlasPicture: Equatable {
    public let width: Int
    public let height: Int
    public let rgba: [UInt8]

    public init?(width: Int, height: Int, rgba: [UInt8]) {
        guard width > 0, height > 0, rgba.count == width * height * 4 else { return nil }
        self.width = width
        self.height = height
        self.rgba = rgba
    }

    init?(_ art: LoomPixelArt) { self.init(width: art.width, height: art.height, rgba: art.premultipliedRGBA()) }

    public func turned(like cell: LoomAtlasCell) -> LoomAtlasPicture {
        guard cell.swapsAxes || cell.flipsAcross || cell.flipsDown else { return self }
        let across = cell.swapsAxes ? height : width, down = cell.swapsAxes ? width : height
        var made = [UInt8](repeating: 0, count: rgba.count)
        for y in 0..<down {
            let v = cell.flipsDown ? down - 1 - y : y
            for x in 0..<across {
                let u = cell.flipsAcross ? across - 1 - x : x
                let from = (cell.swapsAxes ? u * width + v : v * width + u) * 4, to = (y * across + x) * 4
                made[to] = rgba[from]
                made[to + 1] = rgba[from + 1]
                made[to + 2] = rgba[from + 2]
                made[to + 3] = rgba[from + 3]
            }
        }
        return LoomAtlasPicture(width: across, height: down, rgba: made) ?? self
    }

    public func place(of cell: LoomAtlasCell) -> (x: Int, y: Int, width: Int, height: Int) {
        var x = cell.x, y = cell.y, w = cell.width, h = cell.height
        if cell.swapsAxes { (x, y, w, h) = (y, x, h, w) }
        if cell.flipsAcross { x = width - x - w }
        if cell.flipsDown { y = height - y - h }
        return (x, y, w, h)
    }
}

extension LoomPhysicsSimulation {
    public static func usesGame(_ document: Document) -> Bool {
        document.nodes.contains { n in n.props.contains { $0.key == .game } }
    }

    public static func imageName(ofAtlas key: String) -> String? {
        key.hasPrefix(P2Atlas.imagePrefix) ? String(key.dropFirst(P2Atlas.imagePrefix.count)) : nil
    }

    public func atlasPicture(_ key: String) -> LoomAtlasPicture? {
        for w in worlds {
            if let art = w.game.pixelAtlases[key] { return LoomAtlasPicture(art) }
        }
        return nil
    }

    public func sprite(of element: Element) -> LoomAtlasCell? {
        for w in worlds {
            guard let i = w.game.spriteIndex[ObjectIdentifier(element)], w.game.sprites[i].element === element else { continue }
            let s = w.game.sprites[i], shown = w.spritePose(s), r = s.sheet.sourceRect(frame: shown.frame)
            return LoomAtlasCell(atlas: s.atlas, x: r.x, y: r.y, width: r.width, height: r.height, flipsAcross: shown.flip)
        }
        return nil
    }

    func syncSprites(_ root: Element, skipping: Set<ObjectIdentifier> = []) {
        var seen = Set<ObjectIdentifier>()
        func visit(_ e: Element) {
            guard skipping.isEmpty || !skipping.contains(ObjectIdentifier(e)) else { return }
            if !e.style.hidden, case let .record(g) = e.style.game, g["kind"]?.asString == "sprite", syncSprite(e) { seen.insert(ObjectIdentifier(e)) }
            for c in e.children { visit(c) }
        }
        visit(root)
        pruneSprites(seen)
    }

    func syncSprite(_ e: Element) -> Bool {
        let key = ObjectIdentifier(e)
        guard case let .record(r) = e.style.game, r["kind"]?.asString == "sprite" else { return false }
        if let i = game.spriteIndex[key], game.sprites[i].element === e {
            if game.sprites[i].spec != e.style.game { updateSprite(i, r) }
            spritePlaced(i)
            return true
        }
        guard let parsed = LoomGameValues.spriteSheet(r["sheet"]) else { return false }
        guard admitsSpriteSheet(parsed.sheet, parsed.pixels) else { return false }
        let atlas = atlasKey(parsed.sheet.image, pixels: parsed.pixels)
        game.sprites.append(P2Sprite(element: e, spec: .null, sheet: parsed.sheet, atlas: atlas, animator: LoomSpriteAnimator(clip: 0), clip: nil, flip: nil, playing: true, drawing: spriteDrawing()))
        let i = game.sprites.count - 1
        game.spriteIndex[key] = i
        updateSprite(i, r)
        spritePlaced(i)
        return true
    }

    func updateSprite(_ i: Int, _ r: LoomRecord) {
        var s = game.sprites[i]
        s.spec = .record(r)
        let clip = r["clip"]?.asString
        if clip != s.clip {
            s.clip = clip
            if let clip, let k = s.sheet.clipIndex(clip) {
                s.animator.play(k)
                var fired: [(Int, String)] = []
                s.animator.start(s.sheet) { fired.append(($0, $1)) }
                for (c, n) in fired { queueSpriteEvent(s, c, n) }
            }
        }
        s.flip = r["flip"].flatMap { $0 == .null ? nil : $0.isTruthy }
        s.playing = r["playing"]?.isTruthy ?? true
        s.animator.speed = P2Spec.float(r["speed"], 1, 0...16)
        game.sprites[i] = s
    }

    func queueSpriteEvent(_ s: P2Sprite, _ clip: Int, _ name: String) {
        guard handlers.contains("spriteEvent"), game.notes.count < Self.maxEventsPerFrame else { return }
        game.notes.append(("spriteEvent", [.string(name), .string(s.element.style.id), .string(s.sheet.clips[clip].name)]))
    }

    func stepSprites(_ h: Double) {
        for i in game.sprites.indices {
            var s = game.sprites[i]
            if s.clip == nil, let at = index[ObjectIdentifier(s.element)] {
                var mode: String?
                if let c = game.controllerIndex(bodies[at].id) {
                    mode = game.controllers[c].state.mode.name
                } else if bodies[at].steering != nil || bodies[at].walking {
                    mode = "walk"
                } else if s.sheet.clipIndex("walk") == s.animator.clip {
                    mode = "idle"
                }
                if let mode, let k = s.sheet.clipIndex(mode), k != s.animator.clip {
                    let current = s.sheet.clips.indices.contains(s.animator.clip) ? s.sheet.clips[s.animator.clip] : nil
                    if current?.loop != false || s.animator.finished {
                        s.animator.play(k)
                        let sprite = s
                        s.animator.start(s.sheet) { clip, name in queueSpriteEvent(sprite, clip, name) }
                    }
                }
            }
            guard s.playing else {
                game.sprites[i].animator = s.animator
                continue
            }
            let sprite = s
            var animator = s.animator
            animator.advance(h, sheet: sprite.sheet, event: { clip, name in self.queueSpriteEvent(sprite, clip, name) }, ended: { clip in
                if self.handlers.contains("spriteEnd"), self.game.notes.count < Self.maxEventsPerFrame {
                    self.game.notes.append(("spriteEnd", [.string(sprite.element.style.id), .string(sprite.sheet.clips[clip].name)]))
                }
            })
            game.sprites[i].animator = animator
        }
    }

    func spritePose(_ s: P2Sprite) -> (frame: Int32, flip: Bool) {
        let frame = s.animator.frame(in: s.sheet)
        var flip = s.flip ?? false
        if s.flip == nil, let at = index[ObjectIdentifier(s.element)] {
            if let c = game.controllerIndex(bodies[at].id) {
                flip = game.controllers[c].state.facing < 0
            } else {
                flip = bodies[at].facing < 0
            }
        }
        return (frame, flip)
    }

    func pruneSprites(_ seen: Set<ObjectIdentifier>) {
        guard game.sprites.count != seen.count else { return }
        var kept: [P2Sprite] = []
        for s in game.sprites {
            if seen.contains(ObjectIdentifier(s.element)) { kept.append(s) } else { spriteRemoved(s) }
        }
        game.sprites = kept
        game.spriteIndex = Dictionary(uniqueKeysWithValues: kept.enumerated().map { (ObjectIdentifier($0.element.element), $0.offset) })
        dropUnusedAtlases()
    }

    func dropUnusedAtlases() {
        guard !game.pixelAtlases.isEmpty else { return }
        var used = Set(game.sprites.map(\.atlas))
        for t in game.tilemaps { used.formUnion(t.atlasKeys) }
        game.pixelAtlases = game.pixelAtlases.filter { used.contains($0.key) }
    }

    func performGame(_ name: String, _ args: [Value]) -> Bool {
        switch name {
        case "p2d.play":
            guard let id = args.first?.asString, let clip = args.count > 1 ? args[1].asString : nil else { return true }
            for i in game.sprites.indices where game.sprites[i].element.style.id == id {
                guard let k = game.sprites[i].sheet.clipIndex(clip) else { continue }
                game.sprites[i].animator.play(k, restart: args.count > 2 && args[2].isTruthy)
                let sprite = game.sprites[i]
                game.sprites[i].animator.start(sprite.sheet) { c, n in self.queueSpriteEvent(sprite, c, n) }
                spriteChanged(i)
            }
        case "p2d.cameraShake":
            game.rig.shake(max(0, min(1, args.finiteFloat(at: 0) ?? 0.5)))
        case "p2d.setTile":
            guard let x = args.finiteFloat(at: 0), let y = args.finiteFloat(at: 1), let gid = args.finiteFloat(at: 2), gid >= 0, gid < Float(1 << 28) else { return true }
            setTile(CGPoint(x: CGFloat(x), y: CGFloat(y)), gid: UInt32(gid), layer: args.count > 3 ? args[3].asString : nil)
        default:
            return false
        }
        startIfNeeded()
        return true
    }

    func queryGame(_ name: String, _ args: [Value]) -> Value? {
        switch name {
        case "p2d.camera":
            guard game.camera != nil else { return .null }
            let r = visibleRect()
            return .record(LoomRecord(pairs: [("x", .double(Double(r.minX))), ("y", .double(Double(r.minY))), ("w", .double(Double(r.width))), ("h", .double(Double(r.height)))]))
        case "p2d.path":
            guard let x1 = args.finiteDouble(at: 0), let y1 = args.finiteDouble(at: 1), let x2 = args.finiteDouble(at: 2), let y2 = args.finiteDouble(at: 3) else { return .null }
            return path(from: CGPoint(x: x1, y: y1), to: CGPoint(x: x2, y: y2), diagonal: args.count > 4 ? args[4].isTruthy : true)
        case "p2d.tile":
            guard let x = args.finiteDouble(at: 0), let y = args.finiteDouble(at: 1), let hit = tilemapAt(CGPoint(x: x, y: y), layer: args.count > 2 ? args[2].asString : nil) else { return .int(0) }
            return .int(Int(game.tilemaps[hit.index].map.layers[hit.layer].gid(hit.x, hit.y) & LoomTilemap.gidMask))
        case "p2d.objects":
            return mapObjects(args.first?.asString)
        default:
            return nil
        }
    }
}
