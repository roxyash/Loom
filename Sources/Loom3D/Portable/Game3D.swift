import Foundation
import LoomSIMD
import LoomCore
import LoomGame

extension SceneSimulation3D {
    func applyGameConfig(_ r: LoomRecord?) {
        var rig = game.rig
        rig.smoothing = camera.smoothing
        rig.deadZone = .zero
        rig.lookAhead = .zero
        rig.lookAheadSmoothing = 0.3
        rig.boundsMin = nil
        rig.boundsMax = nil
        rig.viewHalf = .zero
        rig.shakeAmplitude = F3(repeating: 0.25)
        rig.shakeDecay = 1.6
        var rigged = false
        if case let .record(cr)? = r?["camera"], cr["case"]?.asString == "follow" {
            if let d = Scene3DModel.vecOrNil(cr["deadZone"]) { rig.deadZone = simd_abs(d); rigged = true }
            if let d = Scene3DModel.vecOrNil(cr["lookAhead"]) {
                rig.lookAhead = d
                rigged = true
            } else if let n = cr["lookAhead"]?.asDouble, n.isFinite {
                rig.lookAhead = F3(repeating: Float(max(0, min(n, 10))))
                rigged = true
            }
            rig.lookAheadSmoothing = max(0, min(5, Scene3DModel.float(cr["lookAheadSmoothing"], 0.3)))
            if let b = cr["bounds"]?.asList, b.count == 2, let lo = Scene3DModel.vecOrNil(b[0]), let hi = Scene3DModel.vecOrNil(b[1]) {
                rig.boundsMin = simd_min(lo, hi)
                rig.boundsMax = simd_max(lo, hi)
                rigged = true
            }
            if let s = cr["shake"]?.asDouble, s.isFinite { rig.shakeAmplitude = F3(repeating: Float(max(0, min(s, 100)))) }
            rig.shakeDecay = max(0.01, min(20, Scene3DModel.float(cr["shakeDecay"], 1.6)))
        }
        rig.seed(seed)
        let trustBudget = LoomTickBudget.defaultMs(trust)
        let asked = r?["tickBudget"]?.asDouble ?? trustBudget
        game.budget.budgetMs = max(0.0001, min(trustBudget, asked.isFinite ? asked : trustBudget))
        game.rig = rig
        game.rigged = rigged
        if let ph = physics { applyTiming(ph, r) }
    }

    func applyTiming(_ ph: ScenePhysics, _ r: LoomRecord?) {
        if let names = r?["layers"]?.asList, ph.layerNames.isEmpty {
            ph.layerNames = names.prefix(27).compactMap { $0.asString }
        }
        let timeScale = r?["timeScale"]?.asDouble ?? 1
        ph.setTiming(timeScale: trust == .untrusted ? min(1, timeScale) : timeScale, tickHz: r?["tickHz"]?.asDouble, ticking: game.fixedTicking, cap: scene.limits.ticksPerSecond)
        if game.fixedTicking, ph.fixedTick == nil {
            ph.fixedTick = { [weak self, weak ph] in
                guard let self, let ph, let host, !game.budget.frozen else { return }
                let start = workNanoseconds()
                let changed = host.handleFixedTick([.double(Double(min(ph.tickEvery, ph.clock.hz)) / Double(ph.clock.hz))])
                if game.budget.record(Double(workNanoseconds() - start) / 1e6) {
                    NSLog("Loom3D: " + game.budget.diagnostic)
                    if handlers.contains("budget3d") { ph.notes.append(("budget3d", [.string(game.budget.diagnostic)])) }
                }
                if changed { scene.update() }
            }
        }
    }

    func followRig(_ want: F3, node n: Node3D, dt: Double) -> F3 {
        var velocity = F3.zero
        if let ph = physics, n.body >= 0, ph.world.isValid(n.body) {
            velocity = ph.world.linearVelocity(n.body)
        } else if let last = game.lastTarget, dt > 0 {
            velocity = (want - last) / Float(dt)
        }
        game.lastTarget = want
        if !game.rig.started { game.rig.reset(to: want) }
        if dt > 0 { game.rig.step(target: want, velocity: velocity, dt: Float(dt)) }
        followSettled = game.rig.settled
        return game.rig.position + game.rig.shakeOffset
    }

    func shakeOnly(dt: Double) -> F3 {
        guard game.rig.trauma > 0 || game.rig.shakeOffset != .zero else { return .zero }
        if dt > 0 { game.rig.stepShake(Float(dt)) }
        if game.rig.trauma > 0 { followSettled = false }
        return game.rig.shakeOffset
    }

    func layerMask(_ ph: ScenePhysics, _ args: [Value], _ i: Int) -> UInt32 {
        guard i < args.count, args[i] != .null else { return .max }
        return ph.layerBits(args[i]) ?? .max
    }

    func queryGame(_ name: String, _ args: [Value]) -> Value? {
        func num(_ i: Int) -> Float? { args.clampedFloat(at: i, limit: 1e6) }
        switch name {
        case "g3d.fixedTime":
            guard let ph = physics else { return .double(0) }
            return .double((ph.clock.time * 10_000).rounded() / 10_000)
        case "g3d.navPath":
            guard let x1 = num(0), let y1 = num(1), let z1 = num(2), let x2 = num(3), let y2 = num(4), let z2 = num(5),
                  let path = game.navPath(scene, F3(x1, y1, z1), F3(x2, y2, z2)) else { return .null }
            return .list(path.map { .list([Scene3DModel.rounded($0.x), Scene3DModel.rounded($0.y), Scene3DModel.rounded($0.z)]) })
        case "g3d.navNearest":
            guard let x = num(0), let y = num(1), let z = num(2), let hit = game.navMesh(scene)?.nearest(F3(x, y, z)) else { return .null }
            return .list([Scene3DModel.rounded(hit.point.x), Scene3DModel.rounded(hit.point.y), Scene3DModel.rounded(hit.point.z)])
        default:
            return game.queryNav(name, args, scene: scene, trust: trust, now: uptime())
        }
    }

    func performGame(_ name: String, _ args: [Value]) -> Bool {
        func num(_ i: Int) -> Float? { args.clampedFloat(at: i, limit: 1e6) }
        switch name {
        case "g3d.cameraShake":
            game.rig.shake(max(0, min(1, num(0) ?? 0.5)))
            followSettled = false
            showChange()
        case "g3d.navigate":
            guard let id = args.first?.asString, let x = num(1), let y = num(2), let z = num(3),
                  let ph = physics, let n = scene.node(id), n.body >= 0, ph.characters[n.body] != nil else { return true }
            let from = ph.world.transform(n.body).p
            guard let path = game.navPath(scene, from, F3(x, y, z)) else {
                if ph.navAgents.removeValue(forKey: n.body) != nil { ph.walkCharacter(n.body, .zero) }
                return true
            }
            guard ph.navAgents[n.body] != nil || ph.navAgents.count < ScenePhysics.maxNavAgents else { return true }
            ph.navAgents[n.body] = P3NavAgent(path: path, index: 0, speed: max(0.01, min(50, num(4) ?? 3)), id: id)
            ph.world.wake(n.body)
            ph.kicked = true
            physicsAwake = true
            host?.scheduleScene()
        default:
            return false
        }
        return true
    }
}
