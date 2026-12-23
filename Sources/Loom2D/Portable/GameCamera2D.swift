import Foundation
import LoomCore
import LoomGame
import LoomSIMD
import LoomUI

public struct LoomGameCamera: Equatable {
    public let zoom: CGFloat
    public let offset: CGPoint
}

extension LoomPhysicsSimulation {
    public func camera(of container: Element) -> LoomGameCamera? {
        guard let world = worlds.first(where: { $0.container === container }), let shown = world.cameraView else { return nil }
        let zoom = CGFloat(shown.zoom)
        return LoomGameCamera(zoom: zoom, offset: CGPoint(x: shown.size.width / 2 - shown.center.x * zoom, y: shown.size.height / 2 - shown.center.y * zoom))
    }

    func applyCameraConfig(_ v: Value?) {
        let g = game
        guard let v, v != .null else {
            if g.camera != nil { cameraRemoved() }
            g.camera = nil
            return
        }
        var rig = g.rig
        let cam = P2Camera(v, worldSize: g.worldSize, rig: &rig)
        rig.seed(config.seed)
        if g.camera?.target != cam.target || g.camera?.fixed != cam.fixed { g.cameraShown = CGPoint(x: CGFloat.nan, y: CGFloat.nan) }
        let restart = g.camera == nil || g.camera?.target != cam.target
        let moved = g.camera?.fixed != cam.fixed
        g.camera = cam
        g.rig = rig
        placeCamera(snap: restart || moved && config.paused, aim: moved)
    }

    func placeCamera(snap: Bool, aim: Bool) {
        guard let cam = game.camera else { return }
        game.rig.fit(viewHalf: cam.viewHalf(containerSize))
        guard snap || aim, let p = cameraTargetPoint() else { return }
        let target = SIMD3(Float(p.x), Float(p.y), 0)
        if snap { game.rig.reset(to: target) } else { game.rig.aim(at: target) }
    }

    func resizeCamera() {
        guard let cam = game.camera else { return }
        let centred = cam.target.isEmpty
        placeCamera(snap: game.rig.viewHalf == .zero || centred && config.paused, aim: centred)
    }

    var cameraView: P2CameraView? {
        guard let cam = game.camera, !game.cameraShown.x.isNaN else { return nil }
        return P2CameraView(center: game.cameraShown, size: containerSize, zoom: cam.zoom)
    }

    func cameraTargetPoint() -> CGPoint? {
        guard let cam = game.camera else { return nil }
        if let f = cam.fixed { return CGPoint(x: CGFloat(f.x), y: CGFloat(f.y)) }
        guard !cam.target.isEmpty else { return CGPoint(x: containerSize.width / 2, y: containerSize.height / 2) }
        if let i = body(named: cam.target) {
            let p = world.position(bodies[i].id) * config.scale
            return CGPoint(x: CGFloat(p.x), y: CGFloat(p.y))
        }
        if let e = host?.element(withId: cam.target), let c = container {
            var o = CGPoint(x: e.frame.midX + e.style.offsetX, y: e.frame.midY + e.style.offsetY)
            var p = e.parent
            while let x = p, x !== c { o.x += x.frame.minX; o.y += x.frame.minY; p = x.parent }
            return o
        }
        return nil
    }

    func stepCamera(_ h: Float) {
        guard let cam = game.camera else { return }
        game.rig.viewHalf = cam.viewHalf(containerSize)
        guard let p = cameraTargetPoint() else { return }
        var v = SIMD3<Float>(0, 0, 0)
        if !cam.target.isEmpty, let i = body(named: cam.target) {
            let bv = world.linearVelocity(bodies[i].id) * config.scale
            v = SIMD3(bv.x, bv.y, 0)
        }
        game.rig.step(target: SIMD3(Float(p.x), Float(p.y), 0), velocity: v, dt: h)
    }

    func cameraCenter(_ alpha: Float) -> CGPoint? {
        guard game.camera != nil, game.rig.started else { return nil }
        let c = game.rig.interpolated(alpha)
        return CGPoint(x: CGFloat(c.x), y: CGFloat(c.y))
    }

    func applyCamera(_ alpha: Float) {
        guard let cam = game.camera, showsCamera() else { return }
        if !game.rig.started, let p = cameraTargetPoint() {
            game.rig.viewHalf = cam.viewHalf(containerSize)
            game.rig.reset(to: SIMD3(Float(p.x), Float(p.y), 0))
        }
        guard let center = cameraCenter(alpha) else { return }
        let z = CGFloat(cam.zoom)
        let snapped = cam.snapped(center, scale: pixelScale())
        guard snapped != game.cameraShown || z != game.cameraZoomShown || containerSize != game.cameraSizeShown else { return }
        game.cameraShown = snapped
        game.cameraSizeShown = containerSize
        game.cameraZoomShown = z
        cameraMoved(P2CameraView(center: snapped, size: containerSize, zoom: cam.zoom))
    }

    func shownPoint(_ p: V2) -> V2 { cameraView?.shown(p) ?? p }

    func visibleRect() -> CGRect { cameraView?.visible ?? CGRect(origin: .zero, size: containerSize) }
}
