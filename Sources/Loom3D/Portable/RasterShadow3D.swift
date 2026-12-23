import Foundation
import LoomSIMD

final class RasterShadow3D {
    private static let bandShift = 6
    private static let blockShift = 3
    private static let maxWorkers = 6
    private static let constantBias: Float = 2
    private static let slopeBias: Float = 2.5
    private static let largestBias: Float = 0.02
    private static let normalOffset: Float = 1.5
    private static let tapOffset: Float = 0.75
    private static let edgeFade: Float = 24

    private final class Band {
        var depth: [Float] = []
        var nearest: [Float] = []
        var triangles: [SIMD3<UInt32>] = []
        var isClear = true
        var bytes: Int { (depth.capacity + nearest.capacity) * 4 + triangles.capacity * MemoryLayout<SIMD3<UInt32>>.stride }
    }

    let size: Int
    private let rows: Int
    private let bands: [Band]
    private var points: [F3] = []
    private var x = F4(0, 0, 0, 0), y = F4(0, 0, 0, 0), z = F4(0, 0, 0, 0)
    private var offset: Float = 0
    private var bias: Float = 0
    private var right = F3(1, 0, 0), up = F3(0, 1, 0)
    private(set) var triangles = 0

    var bytes: Int { bands.reduce(points.capacity * MemoryLayout<F3>.stride) { $0 + $1.bytes } }
    var count: Int { points.count }

    init(size: Int = SceneShadowSettings3D.mapSize) {
        self.size = size
        rows = 1 << Self.bandShift
        bands = (0..<(size + rows - 1) / rows).map { _ in Band() }
    }

    func begin(_ fit: SceneShadowFit3D, towardsSun: F3) {
        let m = fit.matrix.columns, half = Float(size) / 2
        x = F4(m.0.x, m.1.x, m.2.x, m.3.x + 1) * half
        y = F4(-m.0.y, -m.1.y, -m.2.y, 1 - m.3.y) * half
        z = F4(m.0.z, m.1.z, m.2.z, m.3.z)
        offset = fit.texel * Self.normalOffset
        bias = fit.bias
        let side = simd_cross(F3(0, 1, 0), -towardsSun), length = simd_length(side)
        right = length > 1e-3 ? side / length : F3(1, 0, 0)
        up = simd_cross(RasterLight3D.unit(-towardsSun), right)
        points.removeAll(keepingCapacity: true)
        triangles = 0
        for band in bands { band.triangles.removeAll(keepingCapacity: true) }
    }

    @inline(__always)
    private func placed(_ world: F3) -> F3 {
        let p = F4(world.x, world.y, world.z, 1)
        return F3((x * p).sum(), (y * p).sum(), (z * p).sum())
    }

    @inline(__always)
    func append(_ world: F3) { points.append(placed(world)) }

    @inline(__always)
    func append(_ world: F3, card: SIMD2<Float>) { points.append(placed(world + right * card.x + up * card.y)) }

    func add(_ indices: ArraySlice<UInt32>, base: Int, culls: Bool) {
        let count = points.count, edge = Double(size), last = bands.count - 1
        var i = indices.startIndex
        while i + 2 < indices.endIndex {
            let a = base + Int(indices[i]), b = base + Int(indices[i + 1]), c = base + Int(indices[i + 2])
            i += 3
            guard a < count, b < count, c < count else { continue }
            let p = points[a], q = points[b], r = points[c]
            let area = Double(q.x - p.x) * Double(r.y - p.y) - Double(q.y - p.y) * Double(r.x - p.x)
            guard area.isFinite, area != 0, area < 0 || !culls else { continue }
            let low = Double(min(p.y, q.y, r.y)), high = Double(max(p.y, q.y, r.y))
            guard low < edge, high > 0, min(p.x, q.x, r.x) < Float(size), max(p.x, q.x, r.x) > 0, min(p.z, q.z, r.z) <= 1, max(p.z, q.z, r.z) >= 0 else { continue }
            let first = Int(max(0, low)) >> Self.bandShift, final = min(last, Int(min(edge, high)) >> Self.bandShift)
            guard first <= final else { continue }
            triangles += 1
            let corners = SIMD3(UInt32(a), UInt32(b), UInt32(c))
            for band in first...final { bands[band].triangles.append(corners) }
        }
    }

    func finish() {
        let workers = max(1, min(bands.count, ProcessInfo.processInfo.activeProcessorCount, Self.maxWorkers, triangles))
        if workers == 1 {
            for band in bands.indices { fill(band) }
        } else {
            let count = bands.count
            DispatchQueue.concurrentPerform(iterations: workers) { worker in
                for band in stride(from: worker, to: count, by: workers) { self.fill(band) }
            }
        }
    }

    private func fill(_ index: Int) {
        let band = bands[index]
        guard !band.triangles.isEmpty else {
            band.isClear = true
            return
        }
        let top = index << Self.bandShift, bottom = min(size, top + rows), blocks = size >> Self.blockShift, side = 1 << Self.blockShift
        var depth: [Float] = [], nearest: [Float] = []
        swap(&depth, &band.depth)
        swap(&nearest, &band.nearest)
        if depth.count != size * rows { depth = Array(repeating: 1, count: size * rows) } else { for i in depth.indices { depth[i] = 1 } }
        if nearest.count != blocks * (rows >> Self.blockShift) { nearest = Array(repeating: 1, count: blocks * (rows >> Self.blockShift)) }
        for corners in band.triangles {
            Self.cover(points[Int(corners.x)], points[Int(corners.y)], points[Int(corners.z)], top: top, bottom: bottom, size: size, &depth)
        }
        for block in nearest.indices {
            let left = (block % blocks) << Self.blockShift, start = (block / blocks) << Self.blockShift
            var least: Float = 1
            for row in start..<start + side {
                let at = row * size + left
                for texel in at..<at + side { least = min(least, depth[texel]) }
            }
            nearest[block] = least
        }
        swap(&depth, &band.depth)
        swap(&nearest, &band.nearest)
        band.isClear = false
    }

    private static func cover(_ p: F3, _ q: F3, _ r: F3, top: Int, bottom: Int, size: Int, _ depth: inout [Float]) {
        let px = Double(p.x), py = Double(p.y), qx = Double(q.x), qy = Double(q.y), rx = Double(r.x), ry = Double(r.y)
        let area = (qx - px) * (ry - py) - (qy - py) * (rx - px)
        let across = Float((Double(q.z - p.z) * (ry - py) - Double(r.z - p.z) * (qy - py)) / area)
        let down = Float((Double(r.z - p.z) * (qx - px) - Double(q.z - p.z) * (rx - px)) / area)
        guard across.isFinite, down.isFinite else { return }
        let lift = min(largestBias, constantBias * max(p.z, q.z, r.z).ulp + slopeBias * max(abs(across), abs(down)))
        let first = max(top, Int((min(py, qy, ry) - 0.5).rounded(.up))), last = min(bottom - 1, Int((max(py, qy, ry) - 0.5).rounded(.down)))
        guard first <= last else { return }
        let edges = [(px, py, qx, qy), (qx, qy, rx, ry), (rx, ry, px, py)]
        for row in first...last {
            let line = Double(row) + 0.5
            var from = Double.infinity, to = -Double.infinity
            for (ax, ay, bx, by) in edges where ay != by && (line - ay) * (line - by) <= 0 {
                let crossing = ax + (line - ay) * (bx - ax) / (by - ay)
                from = min(from, crossing)
                to = max(to, crossing)
            }
            guard from <= to else { continue }
            let start = Int(max(0, (from - 0.5).rounded(.up))), end = Int(min(Double(size - 1), (to - 0.5).rounded(.down)))
            guard start <= end else { continue }
            let origin = p.z + across * (Float(start) + 0.5 - p.x) + down * (Float(line) - p.y), at = (row - top) * size
            for texel in start...end {
                let raw = origin + across * Float(texel - start), lifted = raw + lift
                if raw >= 0, raw <= 1, lifted < depth[at + texel] { depth[at + texel] = lifted }
            }
        }
    }

    @inline(__always)
    private func stored(_ column: Int, _ row: Int) -> Float {
        let band = bands[row >> Self.bandShift]
        return band.isClear ? 1 : band.depth[(row & (rows - 1)) * size + column]
    }

    @inline(__always)
    private func nearest(_ column: Int, _ row: Int) -> Float {
        let band = bands[row >> Self.bandShift]
        return band.isClear ? 1 : band.nearest[((row & (rows - 1)) >> Self.blockShift) * (size >> Self.blockShift) + column >> Self.blockShift]
    }

    @inline(__always)
    private func tap(_ column: Float, _ row: Float, _ reference: Float) -> Float {
        let left = column.rounded(.down), above = row.rounded(.down), across = column - left, down = row - above
        let x0 = min(max(Int(left), 0), size - 1), x1 = min(max(Int(left) + 1, 0), size - 1)
        let y0 = min(max(Int(above), 0), size - 1), y1 = min(max(Int(above) + 1, 0), size - 1)
        let upper = (reference < stored(x0, y0) ? 1 - across : 0) + (reference < stored(x1, y0) ? across : 0)
        let lower = (reference < stored(x0, y1) ? 1 - across : 0) + (reference < stored(x1, y1) ? across : 0)
        return upper * (1 - down) + lower * down
    }

    func light(at world: F3, normal: F3) -> Float {
        let place = placed(world + normal * offset), edge = Float(size)
        guard place.x > 0, place.y > 0, place.x < edge, place.y < edge, place.z < 1 else { return 1 }
        let reference = place.z - bias, column = place.x - 0.5, row = place.y - 0.5, reach = Self.tapOffset
        let x0 = max(Int((column - reach).rounded(.down)), 0), x1 = min(Int((column + reach).rounded(.down)) + 1, size - 1)
        let y0 = max(Int((row - reach).rounded(.down)), 0), y1 = min(Int((row + reach).rounded(.down)) + 1, size - 1)
        if reference < min(min(nearest(x0, y0), nearest(x1, y0)), min(nearest(x0, y1), nearest(x1, y1))) { return 1 }
        let sum = tap(column - reach, row - reach, reference) + tap(column + reach, row - reach, reference)
            + tap(column - reach, row + reach, reference) + tap(column + reach, row + reach, reference)
        let inset = min(min(place.x, edge - place.x), min(place.y, edge - place.y)) / edge
        return 1 + (sum * 0.25 - 1) * min(1, max(0, inset * Self.edgeFade))
    }
}
