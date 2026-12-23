import Foundation
import LoomSIMD

public struct SceneGlyph3D {
    public static let width = 40
    public static let height = 64
    static let faintest: Float = 0.4
    private static let slot = SIMD2<Float>(Float(width), Float(height))
    private static let sharpest: Float = 0.04
    private static let largestAnisotropy: Float = 4
    private static let levels: [(width: Int, height: Int, start: Int)] = {
        var levels = [(width: width, height: height, start: 0)]
        while let last = levels.last, last.width > 1 || last.height > 1 {
            levels.append((max(1, last.width / 2), max(1, last.height / 2), last.start + last.width * last.height))
        }
        return levels
    }()

    private var coverage: [UInt8]

    var bytes: Int { coverage.count }

    public init?(coverage first: [UInt8]) {
        guard first.count == Self.width * Self.height else { return nil }
        coverage = first
        for (last, level) in zip(Self.levels, Self.levels.dropFirst()) {
            for y in 0..<level.height {
                for x in 0..<level.width {
                    let x0 = min(last.width - 1, x * 2), x1 = min(last.width - 1, x * 2 + 1)
                    let y0 = last.start + min(last.height - 1, y * 2) * last.width, y1 = last.start + min(last.height - 1, y * 2 + 1) * last.width
                    let sum = Int(coverage[y0 + x0]) + Int(coverage[y0 + x1]) + Int(coverage[y1 + x0]) + Int(coverage[y1 + x1])
                    coverage.append(UInt8((sum + 2) / 4))
                }
            }
        }
    }

    private func sample(_ uv: SIMD2<Float>, _ level: (width: Int, height: Int, start: Int)) -> Float {
        let (w, h, start) = level
        let x = min(max(0, uv.x * Float(w) - 0.5), Float(w - 1)), y = min(max(0, uv.y * Float(h) - 0.5), Float(h - 1))
        let left = Int(x), top = Int(y), across = x - Float(left), down = y - Float(top)
        let right = min(left + 1, w - 1), upper = start + top * w, lower = start + min(top + 1, h - 1) * w
        let a = Float(coverage[upper + left]), b = Float(coverage[upper + right]), c = Float(coverage[lower + left]), d = Float(coverage[lower + right])
        let first = a + (b - a) * across, second = c + (d - c) * across
        return (first + (second - first) * down) / 255
    }

    func ink(_ uv: SIMD2<Float>, across: SIMD2<Float>, down: SIMD2<Float>) -> Float {
        let x = across * Self.slot, y = down * Self.slot
        let lengthX = (x * x).sum().squareRoot(), lengthY = (y * y).sum().squareRoot(), texels = max(lengthX, lengthY)
        guard texels.isFinite else { return 0 }
        let ratio = min(Self.largestAnisotropy, max(1, texels / max(min(lengthX, lengthY), 1e-6)))
        let levels = Self.levels, lod = min(Float(levels.count - 1), max(0, log2(max(texels / ratio, 1e-6))))
        let near = Int(lod), far = min(near + 1, levels.count - 1), blend = lod - Float(near)
        let taps = Int(ratio.rounded(.up)), axis = lengthX >= lengthY ? across : down
        var sum: Float = 0
        for tap in 0..<taps {
            let at = uv + axis * ((Float(tap) + 0.5) / Float(taps) - 0.5), first = sample(at, levels[near])
            sum += blend > 0 ? first + (sample(at, levels[far]) - first) * blend : first
        }
        let a = sum / Float(taps)
        let sharp = min(1, max(0, (a - 0.45) * 1.6 / min(max(texels, Self.sharpest), 1) + 0.5))
        return sharp + (min(1, max(0, a * 1.25)) - sharp) * min(1, max(0, texels - 1.5))
    }
}
