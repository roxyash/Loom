import Foundation
import LoomSIMD

public final class ScenePicture3D {
    private static let maxSide = 2048
    private static let maxTexels = 1 << 20

    public let id: UInt32
    let width: Int
    let height: Int
    private let levels: [(width: Int, height: Int, start: Int)]
    private let texels: [SIMD4<UInt8>]

    var bytes: Int { texels.count * 4 }

    public static func fits(width: Int, height: Int) -> Bool {
        (1...maxSide).contains(width) && (1...maxSide).contains(height) && width * height <= maxTexels
    }

    public init?(id: UInt32, width: Int, height: Int, premultipliedBGRA pixels: [UInt8]) {
        guard Self.fits(width: width, height: height), pixels.count == width * height * 4 else { return nil }
        (self.id, self.width, self.height) = (id, width, height)
        var texels = (0..<width * height).map { SIMD4(pixels[$0 * 4 + 2], pixels[$0 * 4 + 1], pixels[$0 * 4], pixels[$0 * 4 + 3]) }
        var levels = [(width: width, height: height, start: 0)]
        while let last = levels.last, last.width > 1 || last.height > 1 {
            let w = max(1, last.width / 2), h = max(1, last.height / 2), start = texels.count
            func wide(_ x: Int, _ y: Int) -> SIMD4<UInt16> {
                SIMD4(truncatingIfNeeded: texels[last.start + min(y, last.height - 1) * last.width + min(x, last.width - 1)])
            }
            for y in 0..<h {
                for x in 0..<w {
                    let sum = wide(x * 2, y * 2) &+ wide(x * 2 + 1, y * 2) &+ wide(x * 2, y * 2 + 1) &+ wide(x * 2 + 1, y * 2 + 1)
                    texels.append(SIMD4(truncatingIfNeeded: (sum &+ 2) &>> 2))
                }
            }
            levels.append((w, h, start))
        }
        self.levels = levels
        self.texels = texels
    }

    func level(across: SIMD2<Float>, down: SIMD2<Float>) -> Int {
        let size = SIMD2(Float(width), Float(height)), x = across * size, y = down * size
        let texels = max((x * x).sum(), (y * y).sum()).squareRoot()
        guard texels > 1, texels.isFinite else { return 0 }
        return min(levels.count - 1, Int(log2(texels).rounded()))
    }

    func sample(_ uv: SIMD2<Float>, level: Int) -> F4 {
        let (w, h, start) = levels[level]
        let x = min(max(0, uv.x * Float(w) - 0.5), Float(w - 1)), y = min(max(0, uv.y * Float(h) - 0.5), Float(h - 1))
        let left = Int(x), top = Int(y), across = x - Float(left), down = y - Float(top)
        let right = min(left + 1, w - 1), upper = start + top * w, lower = start + min(top + 1, h - 1) * w
        let a = F4(texels[upper + left]), b = F4(texels[upper + right]), c = F4(texels[lower + left]), d = F4(texels[lower + right])
        let first = a + (b - a) * across, second = c + (d - c) * across
        return (first + (second - first) * down) / 255
    }
}

public enum ScenePictureState3D {
    case loading, missing
    case ready(ScenePicture3D)
}

public struct SceneGlyph3D {
    public static let width = 40
    public static let height = 64
    private static let slot = SIMD2<Float>(Float(width), Float(height))
    private static let sharpest: Float = 0.04
    private static let largestAnisotropy: Float = 4

    private var levels: [(width: Int, height: Int, start: Int)] = []
    private var coverage: [UInt8] = []

    var bytes: Int { coverage.count }

    public init?(coverage first: [UInt8]) {
        guard first.count == Self.width * Self.height else { return nil }
        coverage = first
        levels = [(Self.width, Self.height, 0)]
        while let last = levels.last, last.width > 1 || last.height > 1 {
            let w = max(1, last.width / 2), h = max(1, last.height / 2), start = coverage.count
            for y in 0..<h {
                for x in 0..<w {
                    let x0 = min(last.width - 1, x * 2), x1 = min(last.width - 1, x * 2 + 1)
                    let y0 = last.start + min(last.height - 1, y * 2) * last.width, y1 = last.start + min(last.height - 1, y * 2 + 1) * last.width
                    let sum = Int(coverage[y0 + x0]) + Int(coverage[y0 + x1]) + Int(coverage[y1 + x0]) + Int(coverage[y1 + x1])
                    coverage.append(UInt8((sum + 2) / 4))
                }
            }
            levels.append((w, h, start))
        }
    }

    private func sample(_ uv: SIMD2<Float>, level: Int) -> Float {
        let (w, h, start) = levels[level]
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
        let ratio = min(Self.largestAnisotropy, texels / max(min(lengthX, lengthY), 1e-6))
        let lod = min(Float(levels.count - 1), max(0, log2(max(texels / ratio, 1e-6))))
        let near = Int(lod), far = min(near + 1, levels.count - 1), blend = lod - Float(near)
        let taps = Int(ratio.rounded(.up)), axis = lengthX >= lengthY ? across : down
        var sum: Float = 0
        for tap in 0..<taps {
            let at = uv + axis * ((Float(tap) + 0.5) / Float(taps) - 0.5), first = sample(at, level: near)
            sum += blend > 0 ? first + (sample(at, level: far) - first) * blend : first
        }
        let a = sum / Float(taps)
        let sharp = min(1, max(0, (a - 0.45) * 1.6 / min(max(texels, Self.sharpest), 1) + 0.5))
        return sharp + (min(1, max(0, a * 1.25)) - sharp) * min(1, max(0, texels - 1.5))
    }
}
