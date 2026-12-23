import Foundation
import LoomCore

struct MetalGlassFieldPlan {
    struct Key: Hashable {
        let bounds: SIMD4<Double>
        let origin: SIMD2<Double>
        let width: Int
        let height: Int
        let scale: Double
        let distances: SIMD2<Double>
    }

    let width: Int
    let height: Int
    let distances: (zero: Double, one: Double)
    let cacheKey: Key

    init?(rect: CGRect, scale: Double, bounds: @autoclosure () -> CGRect,
          distances: (zero: Double, one: Double)?, dark: Bool) {
        guard let (width, height) = MetalGlassPathSDF.pixelSize(width: Double(rect.width), height: Double(rect.height), scale: scale) else { return nil }
        let box = bounds()
        let levels = distances ?? MetalGlassPathSDF.distances(side: Double(min(box.width, box.height)), dark: dark)
        self.width = width
        self.height = height
        self.distances = levels
        cacheKey = Key(bounds: SIMD4(Double(box.minX), Double(box.minY), Double(box.width), Double(box.height)),
                       origin: SIMD2(Double(rect.minX), Double(rect.minY)), width: width, height: height, scale: scale,
                       distances: SIMD2(levels.zero, levels.one))
    }

    func shouldClearCache(heldFields: Int, heldPixels: Int) -> Bool {
        heldFields >= MetalGlassPathSDF.cachedFields || heldPixels + width * height > MetalGlassPathSDF.cachedFieldPixels
    }
}
