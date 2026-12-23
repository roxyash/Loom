import Foundation
import LoomSIMD

struct EmitterQuad3D {
    var corner: F3
    var across: F3
    var along: F3

    init?(_ p: EmitterInstance3D, facing: F3?, right: F3, up: F3) {
        let size = p.place.w
        guard size > 0 else { return nil }
        let place = F3(p.place.x, p.place.y, p.place.z), motion = F3(p.motion.x, p.motion.y, p.motion.z)
        var x = right, y = up, tail = F3.zero
        if simd_length_squared(motion) > 1e-12 {
            let back = simd_cross(right, up), axis = facing ?? motion, side = simd_cross(back, axis), squared = simd_length_squared(side)
            x = squared > 1e-6 * simd_length_squared(axis) ? side / squared.squareRoot() : -right
            y = simd_cross(x, back)
            tail = facing.map { $0 * simd_length(motion) } ?? motion
        } else {
            if let facing {
                let reference = abs(facing.z) < 0.999 ? F3(0, 0, -1) : F3(-1, 0, 0)
                y = simd_normalize(reference - facing * simd_dot(reference, facing))
                x = simd_cross(y, facing)
            }
            let c = cos(p.motion.w), k = sin(p.motion.w)
            (x, y) = (x * c + y * k, y * c - x * k)
        }
        corner = place - (x + y) * size
        across = x * (2 * size)
        along = y * (2 * size) + tail
    }
}
