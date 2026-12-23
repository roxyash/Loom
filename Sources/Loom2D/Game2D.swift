import Foundation
import LoomCore
import LoomGame
import LoomUI
import LoomSIMD

final class LoomSpriteLayer {
    let layer: LoomPluginLayer
    var shown: Int32 = -1
    var shownFlip = false
    var shownAtlas = false

    init(layer: LoomPluginLayer) { self.layer = layer }
}

final class LoomTileLayers {
    let root: LoomPluginLayer
    var chunks: [Int: LoomGame2D.Chunk] = [:]
    var visible = SIMD4<Int32>(0, 0, -1, -1)
    var pendingChunks = false

    init(root: LoomPluginLayer) { self.root = root }
}

extension P2Sprite {
    var look: LoomSpriteLayer? { drawing as? LoomSpriteLayer }
    var shown: Int32 { look?.shown ?? -1 }
}

extension P2Tilemap {
    var look: LoomTileLayers? { drawing as? LoomTileLayers }
    var chunks: [Int: LoomGame2D.Chunk] { look?.chunks ?? [:] }
}

final class LoomGame2D: LoomGameRules2D {
    struct Chunk {
        let layer: LoomPluginLayer
        var drawn = false
        var attached = false
        var lastSeen = 0
    }

    static let chunkTiles = P2TileLayout.chunkTiles
    static let maxChunkImages: [LoomTrust: Int] = [.untrusted: 48, .user: 160, .app: 512]
    static let chunkDrawsPerFrame = 6

    var atlases: [String: CGImage] = [:]
    struct TileCrops {
        let layout: (Int, Int, Int, Int, Int, Int)
        var images: [CGImage?] = []
    }
    var crops: [String: TileCrops] = [:]
    var loading: [String: LoomImageRequest] = [:]
    var frame = 0
}

extension LoomPhysicsPlugin {
    func removeCameraPose() {
        guard let layer = container?.renderObject as? LoomPluginLayer else { return }
        LoomLayerTransaction.begin(animated: false)
        layer.sublayerTransform = LoomPluginLayerPose.identity
        LoomLayerTransaction.commit()
    }

    func showCameraPose(_ shown: P2CameraView) {
        guard let layer = container?.renderObject as? LoomPluginLayer else { return }
        let z = CGFloat(shown.zoom)
        let t = LoomPluginLayerPose.scale(x: z, y: z, movedBy: shown.offset)
        let wasDisabled = LoomLayerTransaction.actionsDisabled
        LoomLayerTransaction.disableActions()
        layer.sublayerTransform = t
        LoomLayerTransaction.actionsDisabled = wasDisabled
    }

    func contentTransformHere(for element: Element) -> CGAffineTransform? {
        guard element === container, let shown = cameraView else { return nil }
        let origin = shown.contentOrigin, z = CGFloat(shown.zoom)
        return CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: 1 / z, y: 1 / z)
    }

    func makeSpriteLayer() -> LoomSpriteLayer {
        let layer = LoomPlainLayer.make()
        layer.magnificationFilter = .nearest
        layer.minificationFilter = .nearest
        layer.contentsGravity = .resize
        layer.actions = ["contents": NSNull(), "contentsRect": NSNull(), "transform": NSNull(), "bounds": NSNull(), "position": NSNull()]
        return LoomSpriteLayer(layer: layer)
    }

    func admitsSprite(_ sheet: LoomSpriteSheet, _ art: LoomPixelArt?) -> Bool {
        let caps = view?.effectBudget?.continuous ?? LoomContinuousBudget.plugin
        let all = peers
        let shown = all.reduce(0) { $0 + $1.game.sprites.count }
        let frames = sheet.clips.reduce(0) { $0 + $1.frames.count }
        guard let art, art.width * art.height <= caps.spritePixels, frames <= caps.spriteFrames, shown < caps.sprites else {
            recordAdmissionFailure("Sprite", "Plugin sprites draw pixels art of at most \(caps.spritePixels) pixels and \(caps.spriteFrames) frames, \(caps.sprites) sprites at once")
            return false
        }
        let key = P2Atlas.key(sheet.image, pixels: art)
        guard game.atlases[key] == nil else { return true }
        let drawn = all.reduce(0) { total, w in total + w.game.atlases.values.reduce(0) { $0 + $1.width * $1.height } }
        guard drawn + art.width * art.height <= caps.spritePixels * 4 else {
            recordAdmissionFailure("Sprite", "Plugin sprite sheets hold at most \(caps.spritePixels * 4) pixels together")
            return false
        }
        return true
    }

    func attachSpriteLayer(_ i: Int) {
        let s = game.sprites[i]
        guard let look = s.look, let host = s.element.renderObject as? LoomPluginLayer else { return }
        if look.layer.superlayer !== host {
            LoomLayerTransaction.begin(animated: false)
            host.addSublayer(look.layer)
            LoomLayerTransaction.commit()
            look.shown = -1
        }
        if look.layer.frame != host.bounds {
            LoomLayerTransaction.begin(animated: false)
            look.layer.frame = host.bounds
            LoomLayerTransaction.commit()
        }
        drawSprite(i)
    }

    func drawSprite(_ i: Int) {
        let s = game.sprites[i]
        guard let look = s.look, let atlas = game.atlases[s.atlas] else { return }
        let (frame, flip) = spritePose(s)
        guard frame != look.shown || flip != look.shownFlip || !look.shownAtlas else { return }
        guard let rect = P2Atlas.unitRect(s.sheet.sourceRect(frame: frame), width: atlas.width, height: atlas.height) else {
            look.layer.contents = nil
            look.shownAtlas = false
            return
        }
        look.layer.contents = atlas
        look.layer.contentsRect = rect
        look.layer.transform = flip ? LoomPluginLayerPose.scale(x: -1, y: 1) : LoomPluginLayerPose.identity
        look.shown = frame
        look.shownFlip = flip
        look.shownAtlas = true
    }

    func registerAtlas(_ image: String, pixels: LoomPixelArt?) -> String {
        if let art = pixels {
            let key = P2Atlas.key(image, pixels: art)
            if game.atlases[key] == nil, let img = LoomPhysicsPlugin.image(art) { game.atlases[key] = img }
            return key
        }
        let key = P2Atlas.key(image, pixels: nil)
        if game.atlases[key] == nil, game.loading[key] == nil, let source = view?.images {
            var delivered: CGImage?
            var sync = true
            let request = source.loadImage(image, size: .zero, scale: 1) { [weak self] img, _ in
                guard let img else { return }
                if sync {
                    delivered = img
                } else {
                    self?.atlasLoaded(key, img)
                }
            }
            sync = false
            if let delivered { game.atlases[key] = delivered } else if let request { game.loading[key] = request }
        }
        return key
    }

    func atlasLoaded(_ key: String, _ image: CGImage) {
        game.loading[key] = nil
        game.atlases[key] = image
        game.crops[key] = nil
        for i in game.sprites.indices where game.sprites[i].atlas == key { game.sprites[i].look?.shownAtlas = false; drawSprite(i) }
        for i in game.tilemaps.indices { redrawTiles(i, chunk: nil) }
        cullTilemaps()
    }

    static func image(_ art: LoomPixelArt) -> CGImage? {
        let bytes = art.premultipliedRGBA()
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(width: art.width, height: art.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: art.width * 4,
                       space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    func crop(_ key: String, _ ts: LoomTileset, _ local: UInt32) -> CGImage? {
        guard let atlas = game.atlases[key], local < 1 << 20 else { return nil }
        let i = Int(local)
        let layout = (ts.tileWidth, ts.tileHeight, ts.columns, ts.margin, ts.spacing, ts.tileCount)
        if let cache = game.crops[key], cache.layout == layout, cache.images.indices.contains(i), let image = cache.images[i] {
            return image
        }
        let r = ts.sourceRect(local: local)
        guard P2Atlas.contains(r, width: atlas.width, height: atlas.height) else { return nil }
        let c = atlas.cropping(to: CGRect(x: r.x, y: r.y, width: r.width, height: r.height))
        guard i < 16_384 else { return c }
        if game.crops[key].map({ $0.layout == layout }) != true {
            game.crops[key] = LoomGame2D.TileCrops(layout: layout)
        }
        let have = game.crops[key]?.images.count ?? 0
        if have <= i { game.crops[key]?.images.append(contentsOf: repeatElement(nil, count: i + 1 - have)) }
        game.crops[key]?.images[i] = c
        return c
    }

    func makeTileLayers() -> LoomTileLayers {
        let root = LoomPlainLayer.make()
        root.actions = ["sublayers": NSNull(), "bounds": NSNull(), "position": NSNull()]
        root.anchorPoint = .zero
        return LoomTileLayers(root: root)
    }

    func redrawTiles(_ i: Int, chunk: Int?) {
        guard let look = game.tilemaps[i].look else { return }
        if let chunk {
            look.chunks[chunk]?.drawn = false
        } else {
            for k in look.chunks.keys { look.chunks[k]?.drawn = false }
        }
        look.visible = SIMD4(0, 0, -1, -1)
    }

    func attachTilemapRoot(_ i: Int) {
        let t = game.tilemaps[i]
        guard let look = t.look, let host = t.element?.renderObject as? LoomPluginLayer else { return }
        LoomLayerTransaction.begin(animated: false)
        if look.root.superlayer !== host { host.addSublayer(look.root) }
        let size = t.layout.size
        if look.root.bounds.size != size { look.root.bounds = CGRect(origin: .zero, size: size) }
        if look.root.position != .zero { look.root.position = .zero }
        LoomLayerTransaction.commit()
        cullTilemap(i)
    }

    func cullTilemaps() {
        for i in game.tilemaps.indices { cullTilemap(i) }
    }

    func cullTilemap(_ i: Int) {
        let t = game.tilemaps[i]
        guard let look = t.look else { return }
        let layout = t.layout, columns = layout.columns
        guard let range = layout.chunks(in: visibleRect()) else { return }
        guard range != look.visible || look.pendingChunks else { return }
        look.visible = range
        look.pendingChunks = false
        game.frame += 1
        LoomLayerTransaction.begin(animated: false)
        var draws = 0
        if range.x <= range.z && range.y <= range.w {
            for cy in Int(range.y)...Int(range.w) {
                for cx in Int(range.x)...Int(range.z) {
                    let k = cy * columns + cx
                    var chunk = look.chunks[k] ?? LoomGame2D.Chunk(layer: makeChunkLayer(layout.chunkFrame(cx, cy)))
                    if !chunk.drawn {
                        if draws < LoomGame2D.chunkDrawsPerFrame {
                            chunk.layer.contents = renderChunk(t, cx, cy)
                            chunk.drawn = true
                            draws += 1
                        } else {
                            look.pendingChunks = true
                        }
                    }
                    if !chunk.attached {
                        look.root.addSublayer(chunk.layer)
                        chunk.attached = true
                    }
                    chunk.lastSeen = game.frame
                    look.chunks[k] = chunk
                }
            }
        }
        for (k, chunk) in look.chunks where chunk.attached && chunk.lastSeen != game.frame {
            chunk.layer.removeFromSuperlayer()
            look.chunks[k]?.attached = false
        }
        let budget = LoomGame2D.maxChunkImages[view?.trust ?? .untrusted] ?? 48
        if look.chunks.count > budget {
            let old = look.chunks.filter { !$0.value.attached }.sorted { $0.value.lastSeen < $1.value.lastSeen }
            for (k, _) in old.prefix(look.chunks.count - budget) { look.chunks[k] = nil }
        }
        LoomLayerTransaction.commit()
        startChunkFramesIfNeeded()
    }

    func startChunkFramesIfNeeded() {
        guard stopFrames == nil, stopChunkFrames == nil, let view, game.tilemaps.contains(where: { $0.look?.pendingChunks == true }) else { return }
        stopChunkFrames = view.loomFrames(maxFps: config.displayHz) { [weak self] _ in self?.drawPendingChunks() }
    }

    func drawPendingChunks() {
        guard stopChunkFrames != nil else { return }
        cullTilemaps()
        if !game.tilemaps.contains(where: { $0.look?.pendingChunks == true }) { endChunkFrames() }
    }

    func endChunkFrames() {
        stopChunkFrames?()
        stopChunkFrames = nil
    }

    func makeChunkLayer(_ frame: CGRect) -> LoomPluginLayer {
        let l = LoomPlainLayer.make()
        l.frame = frame
        l.magnificationFilter = .nearest
        l.minificationFilter = .nearest
        l.contentsGravity = .resize
        l.actions = ["contents": NSNull(), "position": NSNull(), "bounds": NSNull(), "onOrderIn": NSNull(), "onOrderOut": NSNull()]
        return l
    }

    func renderChunk(_ t: P2Tilemap, _ cx: Int, _ cy: Int) -> CGImage? {
        let n = LoomGame2D.chunkTiles
        let tw = t.map.tileWidth, th = t.map.tileHeight
        let w = n * tw, h = n * th
        guard w > 0, h > 0, w <= 16_384, h <= 16_384,
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .none
        var any = false
        t.map.drawnTiles(in: LoomTileRect(x: cx * n, y: cy * n, width: n, height: n), draw: t.draw) { tile in
            let ts = t.map.tilesets[tile.tileset]
            guard tile.tileset < t.atlasKeys.count, let img = crop(t.atlasKeys[tile.tileset], ts, tile.local) else { return }
            let tx = tile.x - cx * n, ty = tile.y - cy * n
            let rect = CGRect(x: tx * tw, y: h - (ty + 1) * th, width: ts.tileWidth, height: ts.tileHeight)
            ctx.setAlpha(CGFloat(tile.opacity))
            if tile.flags == 0 {
                ctx.draw(img, in: rect)
            } else {
                ctx.saveGState()
                ctx.translateBy(x: rect.midX, y: rect.midY)
                ctx.scaleBy(x: 1, y: -1)
                var m = CGAffineTransform.identity
                if tile.flags & LoomTilemap.flipDiagonal != 0 { m = CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0) }
                if tile.flags & LoomTilemap.flipHorizontal != 0 { m = m.concatenating(CGAffineTransform(scaleX: -1, y: 1)) }
                if tile.flags & LoomTilemap.flipVertical != 0 { m = m.concatenating(CGAffineTransform(scaleX: 1, y: -1)) }
                ctx.concatenate(m)
                ctx.scaleBy(x: 1, y: -1)
                ctx.draw(img, in: CGRect(x: -rect.width / 2, y: -rect.height / 2, width: rect.width, height: rect.height))
                ctx.restoreGState()
            }
            any = true
        }
        return any ? ctx.makeImage() : nil
    }

    func renderGame(_ alpha: Float) {
        applyCamera(alpha)
        for i in game.sprites.indices { drawSprite(i) }
        if !game.tilemaps.isEmpty { cullTilemaps() }
    }
}
