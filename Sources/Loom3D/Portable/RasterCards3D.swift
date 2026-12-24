import Foundation
import LoomSIMD

struct RasterCard3D {
    let origin, across, down: F3
    let tint: F4
    let surface: Int
    let glyph: RasterGlyph3D
    let glyphShare: Float
    let filter: RasterGlyph3D.Filter
    let left, right, top, bottom: Int
    let base, dx, dy: F4

    init?(origin: F3, across: F3, down: F3, tint: F4, surface: Int, glyph: RasterGlyph3D, glyphShare: Float = 1, projection: M4, half: SIMD2<Float>) {
        let a = projection * F4(origin, 1), u = projection * F4(across, 0), v = projection * F4(down, 0)
        let b = a + u, c = a + v, d = b + v
        guard max(a.z, b.z, c.z, d.z) >= 0 else { return nil }
        let size = half * 2
        var low = SIMD2<Float>.zero, high = size
        if min(a.w, b.w, c.w, d.w) > 0 {
            func pixel(_ p: F4) -> SIMD2<Float> { half + SIMD2(p.x, -p.y) / p.w * half }
            let p = pixel(a), q = pixel(b), r = pixel(c), s = pixel(d)
            low = pointwiseMax(low, pointwiseMin(pointwiseMin(p, q), pointwiseMin(r, s)))
            high = pointwiseMin(high, pointwiseMax(pointwiseMax(p, q), pointwiseMax(r, s)))
        }
        guard low.x < high.x, low.y < high.y else { return nil }
        left = Int(low.x)
        right = Int(high.x.rounded(.up))
        top = Int(low.y)
        bottom = Int(high.y.rounded(.up))
        func screen(_ p: F4) -> F3 { F3((p.x + p.w) * half.x, (p.w - p.y) * half.y, p.w) }
        let (x, y, start) = RasterMaterials3D.inverse((screen(u), screen(v), screen(a)))
        let z = F3(u.z, v.z, a.z)
        base = F4(start, simd_dot(z, start))
        dx = F4(x, simd_dot(z, x))
        dy = F4(y, simd_dot(z, y))
        guard x != .zero, y != .zero, (base * 0).sum() == 0, (dx * 0).sum() == 0, (dy * 0).sum() == 0 else { return nil }
        let w = (a.w + d.w) * 0.5
        func slope(_ delta: F3) -> SIMD2<Float> { (SIMD2(delta.x, delta.y) - delta.z * 0.5) * w * SIMD2(glyphShare, 1) }
        filter = RasterGlyph3D.Filter(dx: slope(x), dy: slope(y))
        self.origin = origin
        self.across = across
        self.down = down
        self.tint = tint
        self.surface = surface
        self.glyph = glyph
        self.glyphShare = glyphShare
    }

    @inline(__always)
    func ink(_ center: F4, _ surface: RasterSurface3D, _ light: RasterLight3D) -> (pixel: SIMD4<UInt8>, world: F4)? {
        let uv = SIMD2(center.x, center.y) / center.z
        guard glyph.covers(SIMD2(0.5 + (uv.x - 0.5) * glyphShare, uv.y), filter: filter) else { return nil }
        let world = F4(origin + across * uv.x + down * uv.y, 0)
        let base = tint * (0.7 + (1 - uv.y) * 0.4)
        let lit = light.color(surface, base: base, occlusion: 1, world: world, normal: F4(0, 1, 0, 0))
        return (RasterLane3D.bytes(light.fogged(lit, at: world)), world)
    }
}

final class RasterCards3D {
    private var glyphs: [Int: RasterGlyph3D?] = [:]
    private var cards: [RasterCard3D] = []
    private var surfaces: [RasterSurface3D] = []
    private var bands: [[UInt32]] = []
    var particles: SceneParticles3D?
    var animating = false

    var count: Int { cards.count }

    var bytes: Int {
        cards.capacity * MemoryLayout<RasterCard3D>.stride + bands.reduce(0) { $0 + $1.capacity * 4 }
            + glyphs.values.reduce(0) { $0 + ($1?.bytes ?? 0) } + (particles?.bytes ?? 0)
    }

    func begin(_ frame: RasterFrame3D) {
        let count = frame.bands.count
        animating = false
        cards.removeAll(keepingCapacity: true)
        surfaces.removeAll(keepingCapacity: true)
        if bands.count != count { bands = Array(repeating: [], count: count) }
        for band in bands.indices {
            let keep = bands[band].capacity <= max(4096, bands[band].count * 4)
            bands[band].removeAll(keepingCapacity: keep)
        }
    }

    func glyph(_ code: Int, weight: Int = 0, codes: GlyphCodes3D, mask: SceneGlyph3D) -> RasterGlyph3D? {
        let key = code + weight * 256
        if glyphs[key] == nil { glyphs[key] = .some(RasterGlyph3D(code, weight: weight, codes: codes, mask: mask)) }
        return glyphs[key] ?? nil
    }

    func add(_ surface: RasterSurface3D) -> Int {
        surfaces.append(surface)
        return surfaces.count - 1
    }

    func add(_ card: RasterCard3D, within area: inout Int) {
        let cost = (card.right - card.left) * (card.bottom - card.top)
        guard cost <= area else { return }
        area -= cost
        let id = UInt32(cards.count)
        cards.append(card)
        for band in (card.top / RasterLane3D.bandHeight)...((card.bottom - 1) / RasterLane3D.bandHeight) { bands[band].append(id) }
    }

    func draws(_ band: Int) -> Bool { !bands[band].isEmpty }

    func drawAscii(_ frame: RasterFrame3D, top: Int, bottom: Int, start: Int, buffer: inout AsciiBuffer3D, pixels: inout [UInt8]) {
        for id in bands[top / RasterLane3D.bandHeight] {
            let card = cards[Int(id)], surface = surfaces[card.surface]
            let offset = (card.dx + card.dy) * 0.5
            for y in max(top, card.top)..<min(bottom, card.bottom) {
                let row = start + (y - top) * frame.width, origin = card.base + card.dy * Float(y)
                for x in card.left..<card.right {
                    let i = row + x, center = origin + card.dx * Float(x) + offset
                    guard center.w >= 0, center.w < buffer.depth[i],
                          center.x >= 0, center.x < center.z, center.y >= 0, center.y < center.z,
                          let ink = card.ink(center, surface, frame.light) else { continue }
                    buffer.depth[i] = center.w
                    buffer.info[i] = AsciiBuffer3D.sample(surface, eye: frame.light.eye, world: ink.world, normal: F4(0, 1, 0, 0))
                    RasterLane3D.put(ink.pixel, &pixels, i * 4)
                }
            }
        }
    }

    func draw(_ frame: RasterFrame3D, top: Int, bottom: Int, depth: inout [SIMD4<Float>], samples: inout [SIMD4<UInt8>]) {
        let sx = RasterLane3D.samplesX, sy = RasterLane3D.samplesY
        for id in bands[top / RasterLane3D.bandHeight] {
            let card = cards[Int(id)], surface = surfaces[card.surface]
            let dx = card.dx, dy = card.dy
            let du = sx * dx.x + sy * dy.x, dv = sx * dx.y + sy * dy.y
            let dq = sx * dx.z + sy * dy.z, dz = sx * dx.w + sy * dy.w
            for y in max(top, card.top)..<min(bottom, card.bottom) {
                let row = (y - top) * frame.width, origin = card.base + dy * Float(y)
                for x in card.left..<card.right {
                    let i = row + x, at = origin + dx * Float(x)
                    let z = dz + at.w
                    var covered = (z .< depth[i]) .& (z .>= 0)
                    guard any(covered) else { continue }
                    let u = du + at.x, v = dv + at.y, q = dq + at.z
                    covered = covered .& (u .>= 0) .& (u .< q) .& (v .>= 0) .& (v .< q)
                    guard any(covered) else { continue }
                    let center = at + (dx + dy) * 0.5
                    guard let pixel = card.ink(center, surface, frame.light)?.pixel else { continue }
                    depth[i] = depth[i].replacing(with: z, where: covered)
                    for s in 0..<4 where covered[s] { samples[i * 4 + s] = pixel }
                }
            }
        }
    }
}
