import Foundation
import LoomSIMD

struct RasterSprite3D {
    enum Kind: UInt8 { case glyph, blended, added }

    var kind: Kind
    var isLit = false
    var isNarrow = false
    var image: Int32
    var minX: Int32, maxX: Int32, minY: Int32, maxY: Int32
    var s: F3, t: F3, inverse: F3, depth: F3
    var color: F4
    var frame = F4.zero
    var corner: F3, across: F3, along: F3
}

final class RasterSprites3D {
    static let maxOverdraw = 32
    static let leastArea = 1 << 20

    private(set) var sprites: [RasterSprite3D] = []
    private(set) var bands: [[UInt32]] = []
    private(set) var glyphs: [SceneGlyph3D] = []
    private(set) var pictures: [ScenePicture3D] = []
    private(set) var isLinear = false
    private var viewProj = M3D.identity
    private var width = 0
    private var height = 0
    private var remaining = 0

    var isEmpty: Bool { sprites.isEmpty }
    var bytes: Int { sprites.capacity * MemoryLayout<RasterSprite3D>.stride + bands.reduce(0) { $0 + $1.capacity * 4 } }

    func begin(viewProj: M4, width: Int, height: Int, linear: Bool) {
        (self.viewProj, self.width, self.height, isLinear) = (viewProj, width, height, linear)
        remaining = max(Self.leastArea, width * height) * Self.maxOverdraw
        sprites.removeAll(keepingCapacity: true)
        glyphs.removeAll(keepingCapacity: true)
        pictures.removeAll(keepingCapacity: true)
        let count = (height + RasterLane3D.bandHeight - 1) / RasterLane3D.bandHeight
        if bands.count != count { bands = Array(repeating: [], count: count) }
        for band in bands.indices { bands[band].removeAll(keepingCapacity: true) }
    }

    func release() { (sprites, bands, glyphs, pictures) = ([], [], [], []) }

    func add(glyph: SceneGlyph3D) -> Int {
        glyphs.append(glyph)
        return glyphs.count - 1
    }

    func add(picture: ScenePicture3D) -> Int {
        pictures.append(picture)
        return pictures.count - 1
    }

    func add(_ card: ParticleCard3D, glyph: Int, lit: Bool) {
        place(corner: card.centre - (card.across + card.along) * 0.5, across: card.across, along: card.along) {
            RasterSprite3D(kind: .glyph, isLit: lit, isNarrow: card.isNarrow, image: Int32(glyph), minX: 0, maxX: 0, minY: 0, maxY: 0,
                           s: .zero, t: .zero, inverse: .zero, depth: .zero, color: F4(card.color, 1), corner: .zero, across: .zero, along: .zero)
        }
    }

    func add(_ quad: EmitterQuad3D, _ instance: EmitterInstance3D, picture: Int, adds: Bool) {
        guard instance.color.w > 0 else { return }
        place(corner: quad.corner, across: quad.across, along: quad.along) {
            RasterSprite3D(kind: adds ? .added : .blended, image: Int32(picture), minX: 0, maxX: 0, minY: 0, maxY: 0,
                           s: .zero, t: .zero, inverse: .zero, depth: .zero, color: instance.color, frame: instance.extra, corner: .zero, across: .zero, along: .zero)
        }
    }

    private func place(corner: F3, across: F3, along: F3, _ make: () -> RasterSprite3D) {
        let c = viewProj * F4(corner, 1), a = viewProj * F4(across, 0), b = viewProj * F4(along, 0)
        guard (c * 0).sum() == 0, (a * 0).sum() == 0, (b * 0).sum() == 0,
              let bounds = bounds([c, c + a, c + a + b, c + b]) else { return }
        func plane(_ v: F4) -> SIMD3<Double> { SIMD3(Double(v.x), Double(v.y), Double(v.w)) }
        func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
        }
        let p = plane(a), q = plane(b), r = plane(c), first = cross(q, r), area = (p * first).sum()
        guard area.isFinite, area != 0 else { return }
        let left = Double(bounds.minX) * 2 / Double(width) - 1, top = 1 - Double(bounds.minY) * 2 / Double(height)
        func onScreen(_ row: SIMD3<Double>) -> SIMD3<Double> {
            let v = row / area
            return SIMD3(v.x * left + v.y * top + v.z, v.x * 2 / Double(width), v.y * -2 / Double(height))
        }
        let s = onScreen(first), t = onScreen(cross(r, p)), inverse = onScreen(cross(p, q))
        let depth = s * Double(a.z) + t * Double(b.z) + inverse * Double(c.z)
        guard (s * 0).sum() == 0, (t * 0).sum() == 0, (inverse * 0).sum() == 0 else { return }
        let covered = (bounds.maxX - bounds.minX + 1) * (bounds.maxY - bounds.minY + 1)
        guard covered <= remaining else { return }
        remaining -= covered
        var sprite = make()
        (sprite.minX, sprite.maxX, sprite.minY, sprite.maxY) = (Int32(bounds.minX), Int32(bounds.maxX), Int32(bounds.minY), Int32(bounds.maxY))
        (sprite.s, sprite.t, sprite.inverse, sprite.depth) = (F3(s), F3(t), F3(inverse), F3(depth))
        (sprite.corner, sprite.across, sprite.along) = (corner, across, along)
        let id = UInt32(sprites.count)
        sprites.append(sprite)
        for band in bounds.minY / RasterLane3D.bandHeight...bounds.maxY / RasterLane3D.bandHeight { bands[band].append(id) }
    }

    private func bounds(_ corners: [F4]) -> (minX: Int, maxX: Int, minY: Int, maxY: Int)? {
        var low = SIMD2<Float>(repeating: .infinity), high = SIMD2<Float>(repeating: -.infinity)
        func reach(_ v: F4) {
            guard v.w > 0 else { return }
            let at = SIMD2(v.x, -v.y) / v.w
            (low, high) = (simd_min(low, at), simd_max(high, at))
        }
        for i in 0..<4 {
            let here = corners[i], next = corners[(i + 1) % 4]
            if here.z >= 0 { reach(here) }
            if (here.z >= 0) != (next.z >= 0) { reach(here + (next - here) * (here.z / (here.z - next.z))) }
        }
        guard low.x <= 1, low.y <= 1, high.x >= -1, high.y >= -1 else { return nil }
        func pixel(_ v: Float, _ side: Int) -> Int { min(side - 1, Int((min(max(v, -1), 1) + 1) * 0.5 * Float(side))) }
        return (pixel(low.x, width), pixel(high.x, width), pixel(low.y, height), pixel(high.y, height))
    }
}

struct SpriteColors3D {
    private static let steps = 4096
    private static let decoded = (0...255).map { SceneLight3D.linear(Float($0) / 255) }
    private static let encoded = (0...steps + 1).map { encode(Float($0) / Float(steps)) }
    private let decodes = Self.decoded
    private let encodes = Self.encoded

    static func encode(_ c: Float) -> Float { c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1 / 2.4) - 0.055 }

    @inline(__always)
    func linear(_ byte: UInt8) -> Float { decodes[Int(byte)] }

    @inline(__always)
    func linear(_ share: Float) -> Float {
        let at = min(max(share, 0), 1) * 255, low = Int(at), first = decodes[low]
        return first + (decodes[min(low + 1, 255)] - first) * (at - Float(low))
    }

    @inline(__always)
    func screen(_ light: Float) -> Float {
        guard light < 1 else { return light > 1 ? Self.encode(light) : 1 }
        let at = max(light, 0) * Float(Self.steps), low = Int(at), first = encodes[low]
        return first + (encodes[low + 1] - first) * (at - Float(low))
    }
}

final class SpriteLane3D {
    private static let samplesX = SIMD4<Float>(0.375, 0.875, 0.125, 0.625)
    private static let samplesY = SIMD4<Float>(0.125, 0.375, 0.625, 0.875)
    private static let faintestInk: Float = 0.4
    private static let upward = F4(0, 1, 0, 0)

    private var samples: [SIMD4<UInt8>] = []
    private var touched: [Bool] = []

    var bytes: Int { samples.capacity * 4 + touched.capacity }

    func draw(_ sprites: RasterSprites3D, _ light: RasterLight3D, band: Int, top: Int, bottom: Int, width: Int,
              _ depth: inout [SIMD4<Float>], _ pixels: inout [UInt8], _ start: Int, _ under: (_ x: Int, _ y: Int, _ sample: Int) -> SIMD4<UInt8>) {
        let area = width * RasterLane3D.bandHeight
        if touched.count != area {
            samples = Array(repeating: .zero, count: area * 4)
            touched = Array(repeating: false, count: area)
        } else {
            for i in touched.indices { touched[i] = false }
        }
        let colors = SpriteColors3D()
        var surface = RasterSurface3D(material: 1, roughness: 0, metalness: 0)
        surface.receives = false
        for id in sprites.bands[band] {
            let sprite = sprites.sprites[Int(id)]
            surface.kind = sprite.isLit ? 1 : RasterSurface3D.unlit
            let spreadS = Self.spread(sprite.s), spreadT = Self.spread(sprite.t), spreadW = Self.spread(sprite.inverse), spreadZ = Self.spread(sprite.depth)
            for y in max(top, Int(sprite.minY))..<max(max(top, Int(sprite.minY)), min(bottom, Int(sprite.maxY) + 1)) {
                let down = Float(y - Int(sprite.minY)), row = (y - top) * width
                guard let (first, last) = Self.span(sprite, down) else { continue }
                for column in first...last {
                    let x = Int(sprite.minX) + column, across = Float(column)
                    let s = spreadS + Self.at(sprite.s, across, down), t = spreadT + Self.at(sprite.t, across, down)
                    let w = spreadW + Self.at(sprite.inverse, across, down), z = spreadZ + Self.at(sprite.depth, across, down)
                    let i = row + x, before = depth[i]
                    let inside = (s .>= 0) .& (t .>= 0) .& (s .<= w) .& (t .<= w) .& (z .>= 0)
                    let covered = inside .& (sprite.kind == .glyph ? z .< before : z .<= before)
                    guard covered != SIMDMask(repeating: false) else { continue }
                    let centre = Self.at(sprite.inverse, across + 0.5, down + 0.5)
                    guard centre != 0 else { continue }
                    let u = Self.at(sprite.s, across + 0.5, down + 0.5) / centre, v = Self.at(sprite.t, across + 0.5, down + 0.5) / centre
                    let right = SIMD2(sprite.s.y - u * sprite.inverse.y, v * sprite.inverse.y - sprite.t.y) / centre
                    let below = SIMD2(sprite.s.z - u * sprite.inverse.z, v * sprite.inverse.z - sprite.t.z) / centre
                    if sprite.kind == .glyph {
                        let squeeze = SIMD2<Float>(sprite.isNarrow ? ParticleFlight3D.narrowShare : 1, 1)
                        let ink = sprites.glyphs[Int(sprite.image)].ink(SIMD2(0.5 + (u - 0.5) * squeeze.x, 1 - v), across: right * squeeze, down: below * squeeze)
                        guard ink >= Self.faintestInk else { continue }
                        let world = F4(sprite.corner + sprite.across * u + sprite.along * v, 0)
                        let base = sprite.color * (0.7 + v * 0.4)
                        let lit = light.fogged(light.color(surface, base: base, occlusion: 1, world: world, normal: Self.upward), at: world)
                        let paint = Self.bytes(F4(lit.x, lit.y, lit.z, 1))
                        touch(i, x, y, under)
                        for k in 0..<4 where covered[k] { samples[i * 4 + k] = paint }
                        depth[i] = before.replacing(with: z, where: covered)
                    } else {
                        guard let source = Self.source(sprite, sprites.pictures[Int(sprite.image)], SIMD2(u, 1 - v), right, below, colors, linear: sprites.isLinear) else { continue }
                        touch(i, x, y, under)
                        let keep = sprite.kind == .added ? 1 : 1 - source.w
                        var known = SIMD4<UInt8>.zero, blended = SIMD4<UInt8>.zero, isKnown = false
                        for k in 0..<4 where covered[k] {
                            let old = samples[i * 4 + k]
                            if !isKnown || old != known {
                                (known, isKnown) = (old, true)
                                blended = Self.blend(source, keep, over: old, colors, linear: sprites.isLinear)
                            }
                            samples[i * 4 + k] = blended
                        }
                    }
                }
            }
        }
        for i in 0..<(bottom - top) * width where touched[i] {
            var sum = SIMD4<UInt32>(repeating: 2)
            for k in 0..<4 { sum &+= SIMD4(truncatingIfNeeded: samples[i * 4 + k]) }
            let color = SIMD4<UInt8>(truncatingIfNeeded: sum &>> 2), at = start + i * 4
            (pixels[at], pixels[at + 1], pixels[at + 2], pixels[at + 3]) = (color.x, color.y, color.z, color.w)
        }
    }

    @inline(__always)
    private func touch(_ i: Int, _ x: Int, _ y: Int, _ under: (Int, Int, Int) -> SIMD4<UInt8>) {
        guard !touched[i] else { return }
        touched[i] = true
        for k in 0..<4 { samples[i * 4 + k] = under(x, y, k) }
    }

    @inline(__always)
    private static func spread(_ plane: F3) -> SIMD4<Float> { samplesX * plane.y + samplesY * plane.z }

    @inline(__always)
    private static func at(_ plane: F3, _ x: Float, _ y: Float) -> Float { plane.x + plane.y * x + plane.z * y }

    private static func span(_ sprite: RasterSprite3D, _ down: Float) -> (Int, Int)? {
        let limit = Float(sprite.maxX - sprite.minX)
        var low: Float = 0, high = limit
        @inline(__always)
        func narrow(_ edge: F3) {
            let reach = edge.x + edge.z * down + max(edge.z, 0)
            if edge.y > 0 {
                low = max(low, -reach / edge.y - 1)
            } else if edge.y < 0 {
                high = min(high, -reach / edge.y)
            } else if reach < 0 {
                high = -1
            }
        }
        narrow(sprite.s)
        narrow(sprite.t)
        narrow(sprite.inverse - sprite.s)
        narrow(sprite.inverse - sprite.t)
        guard low <= high else { return nil }
        return (Int(low), Int(min(high.rounded(.up), limit)))
    }

    @inline(__always)
    private static func bytes(_ color: F4) -> SIMD4<UInt8> {
        func byte(_ part: Float) -> UInt8 { UInt8((part > 0 ? min(part, 1) : 0) * 255 + 0.5) }
        return SIMD4(byte(color.x), byte(color.y), byte(color.z), byte(color.w))
    }

    private static func source(_ sprite: RasterSprite3D, _ picture: ScenePicture3D, _ uv: SIMD2<Float>, _ across: SIMD2<Float>, _ down: SIMD2<Float>, _ colors: SpriteColors3D, linear: Bool) -> F4? {
        let sheet = SIMD2(sprite.frame.y, sprite.frame.z), index = sprite.frame.x.rounded(.down), share = sprite.frame.x - index
        let level = picture.level(across: across / sheet, down: down / sheet)
        func cell(_ index: Float) -> SIMD2<Float> {
            let row = (index / sheet.x).rounded(.down)
            return (uv + SIMD2(index - row * sheet.x, row)) / sheet
        }
        var texel = picture.sample(cell(index), level: level)
        if share > 0 {
            let next = index + 1 < sheet.x * sheet.y ? index + 1 : 0
            texel += (picture.sample(cell(next), level: level) - texel) * share
        }
        guard texel.w > 0, sprite.color.w > 0 else { return nil }
        let alpha = texel.w * sprite.color.w, paint = texel / max(texel.w, 1e-4)
        func channel(_ part: Float, _ tint: Float) -> Float {
            let light = max(0, colors.linear(part) * tint)
            return min(1, (linear ? light : colors.screen(light)) * alpha)
        }
        return F4(channel(paint.x, sprite.color.x), channel(paint.y, sprite.color.y), channel(paint.z, sprite.color.z), alpha)
    }

    private static func blend(_ source: F4, _ keep: Float, over old: SIMD4<UInt8>, _ colors: SpriteColors3D, linear: Bool) -> SIMD4<UInt8> {
        guard linear else { return bytes(source + F4(old) / 255 * keep) }
        func channel(_ part: Float, _ byte: UInt8) -> Float { colors.screen(min(1, part + colors.linear(byte) * keep)) }
        return bytes(F4(channel(source.x, old.x), channel(source.y, old.y), channel(source.z, old.z), source.w + Float(old.w) / 255 * keep))
    }
}
