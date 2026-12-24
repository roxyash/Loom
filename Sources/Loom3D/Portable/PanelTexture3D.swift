import Foundation
import LoomCore
import LoomSIMD

enum PanelTexture3D {
    static let caps: [LoomTrust: Int] = [.untrusted: 8 << 20, .user: 32 << 20, .app: 64 << 20]
    static let longestSide: CGFloat = 16_384
    static let bytesPerPixel: CGFloat = 8

    static func cap(_ trust: LoomTrust) -> CGFloat { CGFloat(caps[trust] ?? 8 << 20) }

    static func shown(in scene: Scene3DModel) -> [Node3D] { scene.panels.filter { $0.panelMode == 1 && $0.shown } }

    static func scale(backing: CGFloat, sizes: [CGSize], cap: CGFloat) -> CGFloat {
        let area = sizes.reduce(0) { $0 + $1.width * $1.height }
        let scale = backing.isFinite ? min(max(0.25, backing), 8) : 1
        guard area * scale * scale * bytesPerPixel > cap else { return scale }
        return max(0.25, (cap / max(1, area * bytesPerPixel)).squareRoot())
    }

    static func pixels(of size: CGSize, scale: CGFloat, cap: CGFloat) -> (width: Int, height: Int)? {
        let width = (size.width * scale).rounded(.up), height = (size.height * scale).rounded(.up)
        guard width >= 1, width <= longestSide, height >= 1, height <= longestSide, width * height * bytesPerPixel <= cap else { return nil }
        return (Int(width), Int(height))
    }

    static func world(_ node: Node3D, size: CGSize) -> M4 {
        let units = PanelPlacement.units(panelWidth: node.panelWidth, width: size.width)
        var world = node.world
        world.columns.0 *= Float(size.width) * units
        world.columns.1 *= Float(size.height) * units
        return world
    }

    static func bevel(_ node: Node3D, width: CGFloat) -> Float {
        guard node.panelBevel > 0 else { return 0 }
        return min(0.5, node.panelBevel / max(1e-6, Float(width) * PanelPlacement.units(panelWidth: node.panelWidth, width: width)))
    }
}

extension Scene3DModel {
    func panelOccluded(_ centre: F3, distance: Float, eye: F3) -> Bool {
        let offset = centre - eye
        let length = simd_length(offset)
        guard length > 1e-4, let hit = pick(origin: eye, direction: offset / length) else { return false }
        return simd_length(hit.point - eye) < distance - 0.02
    }
}
