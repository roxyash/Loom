import Foundation
import LoomCore
import LoomSIMD

struct SceneShadowSettings3D {
    static let mapSize = 1024
    static let maxContactOccluders = 4

    var isOn = true
    var strength: Float = 0.65
    var ambient: Float = 1
    var contact = true

    init(_ fields: LoomRecord? = nil) {
        guard let fields else { return }
        isOn = fields["shadows"]?.isTruthy ?? true
        strength = Scene3DModel.float(fields["shadowStrength"], 0.65).clamped(0...1)
        ambient = Scene3DModel.float(fields["shadowAmbient"], 1).clamped(0...1)
        contact = fields["contactShadows"]?.isTruthy ?? true
    }
}

struct SceneOccluder3D: Equatable {
    var low: F3
    var high: F3
    var radius: Float

    static func nearest(_ nodes: [Node3D], to target: F3) -> [SceneOccluder3D] {
        var found: [(distance: Float, capsule: SceneOccluder3D)] = []
        for n in nodes where n.kind == .model && n.shown && n.hasBounds && n.castShadow {
            guard let skeleton = n.modelAsset?.skeleton, !skeleton.joints.isEmpty else { continue }
            let w = min(n.hi.x - n.lo.x, n.hi.z - n.lo.z), h = n.hi.y - n.lo.y
            guard w > 0.01, h > 0.01 else { continue }
            let r = min(w * 0.35, h * 0.45)
            let cx = (n.lo.x + n.hi.x) / 2, cz = (n.lo.z + n.hi.z) / 2
            let capsule = SceneOccluder3D(low: F3(cx, n.lo.y + r, cz), high: F3(cx, max(n.lo.y + r, n.hi.y - r), cz), radius: r)
            found.append((simd_length(F3(cx, target.y, cz) - target), capsule))
        }
        found.sort { $0.distance < $1.distance }
        return found.prefix(SceneShadowSettings3D.maxContactOccluders).map(\.capsule)
    }

    static func ambientKept(_ capsules: [SceneOccluder3D], at point: F3, normal: F3) -> Float {
        var kept: Float = 1
        for capsule in capsules {
            let axis = capsule.high - capsule.low, r = capsule.radius
            let reach = simd_length(axis) * 0.5 + r * 5
            let fromMiddle = point - (capsule.low + capsule.high) * 0.5
            guard simd_dot(fromMiddle, fromMiddle) <= reach * reach else { continue }
            let along = (simd_dot(point - capsule.low, axis) / max(simd_dot(axis, axis), 1e-6)).clamped(0...1)
            let towards = capsule.low + axis * along - point
            let distance = simd_length(towards)
            guard distance >= 1e-4, distance <= r * 6 else { continue }
            kept *= 1 - (max(simd_dot(normal, towards / distance), 0) * min(r * r / (distance * distance), 1)).clamped(0...1) * 0.8
        }
        return kept
    }

    static func lightKept(_ capsules: [SceneOccluder3D], at point: F3, towards direction: F3, reach: Float) -> Float {
        var kept: Float = 1
        for capsule in capsules {
            let axis = capsule.high - capsule.low, r = capsule.radius, fromLow = point - capsule.low
            let span = simd_length(axis) * 0.5 + r * 12
            let fromMiddle = point - (capsule.low + capsule.high) * 0.5
            guard simd_dot(fromMiddle, fromMiddle) <= span * span else { continue }
            let axisAxis = simd_dot(axis, axis), axisRay = simd_dot(axis, direction), axisPoint = simd_dot(axis, fromLow), rayPoint = simd_dot(direction, fromLow)
            let denominator = axisAxis - axisRay * axisRay
            let along = denominator > 1e-6 ? ((axisPoint - rayPoint * axisRay) / denominator).clamped(0...1) : 0
            let fromAxis = point - (capsule.low + axis * along)
            let b = simd_dot(fromAxis, direction), h = b * b - (simd_dot(fromAxis, fromAxis) - r * r)
            let t = -b - max(h, 0).squareRoot()
            guard t > 0, t <= reach else { continue }
            let step = (2.5 * 3 * ((max(0, r * r - h)).squareRoot() - r) / t).clamped(0...1)
            kept *= step * step * (3 - 2 * step)
        }
        return kept
    }
}

struct SceneShadowFit3D {
    var matrix = M3D.identity
    var texel: Float = 0
    var bias: Float = 0.0015

    static func reach(fogFar: Float?, ortho: Bool, distance: Float) -> Float {
        min(fogFar ?? (ortho ? distance * 4 + 100 : distance * 3 + 20), distance * 3 + 40)
    }

    init(direction dir: F3, inverseViewProj inv: M4, reach: Float, size: Float = Float(SceneShadowSettings3D.mapSize)) {
        let rotation = M3D.lookAt(eye: -dir, target: .zero)
        var lo = F3(repeating: .greatestFiniteMagnitude), hi = F3(repeating: -.greatestFiniteMagnitude)
        for (x, y) in [(Float(-1), Float(-1)), (1, -1), (-1, 1), (1, 1), (0, 0), (0, -1), (0, 1)] {
            let a = inv * F4(x, y, 0, 1), b = inv * F4(x, y, 1, 1)
            guard abs(a.w) > 1e-9, abs(b.w) > 1e-9 else { continue }
            let o = F3(a.x, a.y, a.z) / a.w, f = F3(b.x, b.y, b.z) / b.w
            let span = simd_length(f - o)
            guard span > 1e-6, span.isFinite else { continue }
            let d = (f - o) / span
            var t = min(reach, span)
            if d.y < -1e-4, o.y > 0 { t = min(t, -o.y / d.y) }
            for lift in [Float(-0.5), 4] {
                let p = rotation * F4(o + d * max(0, t) + F3(0, lift, 0), 1)
                lo = simd_min(lo, F3(p.x, p.y, p.z))
                hi = simd_max(hi, F3(p.x, p.y, p.z))
            }
        }
        guard lo.x <= hi.x, lo.y <= hi.y else { return }
        let raw = max(hi.x - lo.x, hi.y - lo.y) * 0.5 + 1
        let extent = min(4096, pow(1.15, (log(max(raw, 1)) / log(1.15)).rounded(.up)))
        texel = extent * 2 / size
        let cx = ((lo.x + hi.x) / 2 / texel).rounded() * texel, cy = ((lo.y + hi.y) / 2 / texel).rounded() * texel
        var view = rotation
        view.columns.3.x -= cx
        view.columns.3.y -= cy
        let near = -(hi.z + 80), far = -(lo.z - 2)
        matrix = M3D.ortho(halfWidth: extent, halfHeight: extent, near: near, far: far) * view
        bias = texel * 0.6 / max(far - near, 1)
    }
}
