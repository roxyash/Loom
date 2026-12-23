import Foundation
import LoomSIMD

struct RasterQuad3D {
    let corner: F3
    let across: F3
    let along: F3
    let minX: Int, maxX: Int, minY: Int, maxY: Int
    let s: F3, t: F3, inverse: F3, depth: F3

    init?(corner: F3, across: F3, along: F3, viewProj: M4, width: Int, height: Int) {
        let c = viewProj * F4(corner, 1), a = viewProj * F4(across, 0), b = viewProj * F4(along, 0)
        guard (c * 0).sum() == 0, (a * 0).sum() == 0, (b * 0).sum() == 0 else { return nil }
        var low = SIMD2<Float>(repeating: .infinity), high = SIMD2<Float>(repeating: -.infinity)
        func reach(_ v: F4) {
            guard v.w > 0 else { return }
            let at = SIMD2(v.x, -v.y) / v.w
            (low, high) = (simd_min(low, at), simd_max(high, at))
        }
        func follow(_ here: F4, _ next: F4) {
            if here.z >= 0 { reach(here) }
            if (here.z >= 0) != (next.z >= 0) { reach(here + (next - here) * (here.z / (here.z - next.z))) }
        }
        follow(c, c + a)
        follow(c + a, c + a + b)
        follow(c + a + b, c + b)
        follow(c + b, c)
        guard low.x <= 1, low.y <= 1, high.x >= -1, high.y >= -1 else { return nil }
        func pixel(_ v: Float, _ side: Int) -> Int { min(side - 1, Int((min(1, max(-1, v)) + 1) * 0.5 * Float(side))) }
        (minX, maxX, minY, maxY) = (pixel(low.x, width), pixel(high.x, width), pixel(low.y, height), pixel(high.y, height))

        func plane(_ v: F4) -> SIMD3<Double> { SIMD3(Double(v.x), Double(v.y), Double(v.w)) }
        func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
        }
        let p = plane(a), q = plane(b), r = plane(c), first = cross(q, r), area = (p * first).sum()
        guard area.isFinite, area != 0 else { return nil }
        let left = Double(minX) * 2 / Double(width) - 1, top = 1 - Double(minY) * 2 / Double(height)
        func onScreen(_ row: SIMD3<Double>) -> SIMD3<Double> {
            let v = row / area
            return SIMD3(v.x * left + v.y * top + v.z, v.x * 2 / Double(width), v.y * -2 / Double(height))
        }
        let s = onScreen(first), t = onScreen(cross(r, p)), inverse = onScreen(cross(p, q))
        guard (s * 0).sum() == 0, (t * 0).sum() == 0, (inverse * 0).sum() == 0 else { return nil }
        (self.s, self.t, self.inverse) = (F3(s), F3(t), F3(inverse))
        depth = F3(s * Double(a.z) + t * Double(b.z) + inverse * Double(c.z))
        (self.corner, self.across, self.along) = (corner, across, along)
    }

    var pixels: Int { (maxX - minX + 1) * (maxY - minY + 1) }

    @inline(__always)
    static func at(_ plane: F3, _ x: Float, _ y: Float) -> Float { plane.x + plane.y * x + plane.z * y }

    func columns(_ down: Float) -> ClosedRange<Int>? {
        let limit = Float(maxX - minX)
        var low: Float = 0, high = limit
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
        narrow(s)
        narrow(t)
        narrow(inverse - s)
        narrow(inverse - t)
        return low <= high ? Int(low)...Int(min(high.rounded(.up), limit)) : nil
    }
}

struct RasterSprite3D {
    var quad: RasterQuad3D
    var color: F3
    var glyph: UInt8
    var isLit: Bool
    var isNarrow: Bool
}

final class RasterSprites3D {
    static let maxOverdraw = 32
    static let leastArea = 1 << 20

    var glyphs = [SceneGlyph3D?](repeating: nil, count: 256)
    private(set) var sprites: [RasterSprite3D] = []
    private(set) var bands: [[UInt32]] = []
    private var viewProj = M3D.identity
    private var width = 0
    private var height = 0
    private var remaining = 0

    var bytes: Int {
        sprites.capacity * MemoryLayout<RasterSprite3D>.stride + bands.reduce(0) { $0 + $1.capacity * 4 } + glyphs.reduce(0) { $0 + ($1?.bytes ?? 0) }
    }

    func begin(viewProj: M4, width: Int, height: Int) {
        (self.viewProj, self.width, self.height) = (viewProj, width, height)
        remaining = max(Self.leastArea, width * height) * Self.maxOverdraw
        sprites.removeAll(keepingCapacity: true)
        let count = (height + RasterLane3D.bandHeight - 1) / RasterLane3D.bandHeight
        if bands.count != count { bands = Array(repeating: [], count: count) }
        for band in bands.indices { bands[band].removeAll(keepingCapacity: true) }
    }

    func add(_ card: ParticleCard3D, isLit: Bool) {
        guard glyphs[Int(card.code)] != nil,
              let quad = RasterQuad3D(corner: card.centre - (card.across + card.along) * 0.5, across: card.across, along: card.along, viewProj: viewProj, width: width, height: height),
              quad.pixels <= remaining else { return }
        remaining -= quad.pixels
        let id = UInt32(sprites.count)
        sprites.append(RasterSprite3D(quad: quad, color: card.color, glyph: card.code, isLit: isLit, isNarrow: card.isNarrow))
        for band in quad.minY / RasterLane3D.bandHeight...quad.maxY / RasterLane3D.bandHeight { bands[band].append(id) }
    }
}

final class SpriteLane3D {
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
        for id in sprites.bands[band] {
            let sprite = sprites.sprites[Int(id)], quad = sprite.quad
            guard let glyph = sprites.glyphs[Int(sprite.glyph)] else { continue }
            var surface = RasterSurface3D(material: sprite.isLit ? 1 : RasterSurface3D.unlit, roughness: 0, metalness: 0)
            surface.receives = false
            let squeeze = SIMD2<Float>(sprite.isNarrow ? ParticleFlight3D.narrowShare : 1, 1), color = F4(sprite.color, 1)
            let spreadS = Self.spread(quad.s), spreadT = Self.spread(quad.t), spreadW = Self.spread(quad.inverse), spreadZ = Self.spread(quad.depth)
            for y in max(top, quad.minY)...min(bottom - 1, quad.maxY) {
                let down = Float(y - quad.minY), row = (y - top) * width
                guard let columns = quad.columns(down) else { continue }
                for column in columns {
                    let x = quad.minX + column, across = Float(column), i = row + x, before = depth[i]
                    let s = spreadS + RasterQuad3D.at(quad.s, across, down), t = spreadT + RasterQuad3D.at(quad.t, across, down)
                    let w = spreadW + RasterQuad3D.at(quad.inverse, across, down), z = spreadZ + RasterQuad3D.at(quad.depth, across, down)
                    let covered = (s .>= 0) .& (t .>= 0) .& (s .<= w) .& (t .<= w) .& (z .>= 0) .& (z .< before)
                    guard covered != SIMDMask(repeating: false) else { continue }
                    let centre = RasterQuad3D.at(quad.inverse, across + 0.5, down + 0.5)
                    guard centre != 0 else { continue }
                    let u = RasterQuad3D.at(quad.s, across + 0.5, down + 0.5) / centre, v = RasterQuad3D.at(quad.t, across + 0.5, down + 0.5) / centre
                    let right = SIMD2(quad.s.y - u * quad.inverse.y, v * quad.inverse.y - quad.t.y) / centre
                    let below = SIMD2(quad.s.z - u * quad.inverse.z, v * quad.inverse.z - quad.t.z) / centre
                    let ink = glyph.ink(SIMD2(0.5 + (u - 0.5) * squeeze.x, 1 - v), across: right * squeeze, down: below * squeeze)
                    guard ink >= Self.faintestInk else { continue }
                    let world = F4(quad.corner + quad.across * u + quad.along * v, 0)
                    let paint = Self.bytes(light.fogged(light.color(surface, base: color * (0.7 + v * 0.4), occlusion: 1, world: world, normal: Self.upward), at: world))
                    if !touched[i] {
                        touched[i] = true
                        for k in 0..<4 { samples[i * 4 + k] = under(x, y, k) }
                    }
                    for k in 0..<4 where covered[k] { samples[i * 4 + k] = paint }
                    depth[i] = before.replacing(with: z, where: covered)
                }
            }
        }
        for i in 0..<(bottom - top) * width where touched[i] {
            var sum = SIMD4<UInt32>(repeating: 2)
            for k in 0..<4 { sum &+= SIMD4(truncatingIfNeeded: samples[i * 4 + k]) }
            RasterLane3D.put(SIMD4(truncatingIfNeeded: sum &>> 2), &pixels, start + i * 4)
        }
    }

    @inline(__always)
    private static func spread(_ plane: F3) -> SIMD4<Float> { RasterLane3D.samplesX * plane.y + RasterLane3D.samplesY * plane.z }

    @inline(__always)
    private static func bytes(_ color: F4) -> SIMD4<UInt8> {
        func byte(_ part: Float) -> UInt8 { UInt8((part > 0 ? min(part, 1) : 0) * 255 + 0.5) }
        return SIMD4(byte(color.x), byte(color.y), byte(color.z), 255)
    }
}
