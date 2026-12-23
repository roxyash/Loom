import Foundation
import Loom3DPhysics
import LoomCore
import LoomSIMD

extension SceneSimulation3D {
    func showChange() {
        host?.sceneNeedsDraw()
        host?.scheduleScene()
    }

    func query(_ name: String, _ args: [Value]) -> Value {
        if let result = queryGame(name, args) { return result }
        if let result = queryCustom(name, args) { return result }
        func num(_ i: Int) -> Float? { args.finiteFloat(at: i) }
        switch name {
        case "g3d.height", "g3d.normal":
            guard let x = num(0), let z = num(1), let node = scene.terrainNode(args.count > 2 ? args[2].asString : nil),
                  let hit = scene.terrainSurface(node, x: x, z: z) else { return .null }
            if name == "g3d.height" { return .double(Double(hit.point.y)) }
            return .list([.double(Double(hit.normal.x)), .double(Double(hit.normal.y)), .double(Double(hit.normal.z))])
        case "g3d.time":
            return .double((scene.time * 10000).rounded() / 10000)
        case "g3d.keys":
            return .list((host?.sceneKeys ?? []).map(Value.string))
        case "g3d.position":
            guard let id = args.first?.asString, let n = scene.node(id) else { return .null }
            let p = n.worldPosition
            return .list([Scene3DModel.rounded(p.x), Scene3DModel.rounded(p.y), Scene3DModel.rounded(p.z)])
        case "g3d.jointPosition":
            guard args.count >= 2, let id = args[0].asString, let joint = args[1].asString,
                  let n = scene.node(id), let p = n.jointWorldPosition(named: joint) else { return .null }
            return .list([Scene3DModel.rounded(p.x), Scene3DModel.rounded(p.y), Scene3DModel.rounded(p.z)])
        case "g3d.clips":
            guard let id = args.first?.asString, let n = scene.node(id), let asset = n.modelAsset else { return .list([]) }
            return .list(asset.clips.map { .string($0.name) })
        case "g3d.joints":
            guard let id = args.first?.asString, let n = scene.node(id), let skel = n.modelAsset?.skeleton else { return .list([]) }
            return .list(skel.joints.map { .string($0.name) })
        case "g3d.hit":
            guard args.count >= 2, let id = args[0].asString, let tag = args[1].asString else { return .null }
            return scene.hit(id, tag: tag, margin: num(2) ?? 0).map { .string($0) } ?? .null
        case "g3d.pick":
            guard let x = num(0), let y = num(1), let (o, d) = host?.sceneRay(through: CGPoint(x: CGFloat(x), y: CGFloat(y))), let hit = scene.pick(origin: o, direction: d) else { return .null }
            if args.count > 2 && args[2].isTruthy {
                return .record(LoomRecord(["id": .string(hit.id), "x": .double(Double(hit.point.x)),
                                           "y": .double(Double(hit.point.y)), "z": .double(Double(hit.point.z))]))
            }
            return .string(hit.id)
        case "g3d.velocity":
            guard let ph = physics, let id = args.first?.asString, let n = scene.node(id), n.body >= 0 else { return .null }
            let v = ph.world.linearVelocity(n.body)
            return .list([Scene3DModel.rounded(v.x), Scene3DModel.rounded(v.y), Scene3DModel.rounded(v.z)])
        case "g3d.raycast":
            guard let ph = physics, let x1 = num(0), let y1 = num(1), let z1 = num(2), let x2 = num(3), let y2 = num(4), let z2 = num(5) else { return .null }
            let start = F3(x1, y1, z1), end = F3(x2, y2, z2)
            let mask = layerMask(ph, args, 6)
            let rigid = ph.world.rayCastClosest(from: start, to: end, mask: mask)
            var nearest = rigid?.fraction ?? 1
            var id = rigid.flatMap { ph.owner($0.body) }.map { scene.idOf($0) } ?? ""
            var normal = rigid?.normal ?? .zero
            for model in ph.deformables where model.body.category & mask != 0 {
                if let hit = model.body.raycast(from: start, to: end), hit.fraction < nearest {
                    (nearest, id, normal) = (hit.fraction, model.node.id, hit.normal)
                }
            }
            guard nearest < 1 else { return .null }
            let point = start + nearest * (end - start)
            return .record(["id": .string(id), "x": Scene3DModel.rounded(point.x), "y": Scene3DModel.rounded(point.y), "z": Scene3DModel.rounded(point.z),
                            "nx": Scene3DModel.rounded(normal.x), "ny": Scene3DModel.rounded(normal.y), "nz": Scene3DModel.rounded(normal.z)])
        case "g3d.vehicle":
            guard let ph = physics, let id = args.first?.asString, let n = scene.node(id), n.body >= 0, let car = ph.vehicles[n.body] else { return .null }
            let forward = simd_act(ph.world.rotation(n.body), ScenePhysics.vehicleForward)
            return .record(["speed": Scene3DModel.rounded(simd_dot(ph.world.linearVelocity(n.body), forward)), "wheels": .int(car.wheels.count),
                            "contacts": .int(car.wheels.filter(\.contact).count), "steer": Scene3DModel.rounded(car.steerAngle * 180 / .pi)])
        case "g3d.grounded":
            guard let ph = physics, let id = args.first?.asString, let n = scene.node(id), n.body >= 0, let c = ph.characters[n.body] else { return .null }
            return .bool(c.grounded)
        case "g3d.shapeCast":
            guard let ph = physics, let r = num(0), let x1 = num(1), let y1 = num(2), let z1 = num(3), let x2 = num(4), let y2 = num(5), let z2 = num(6) else { return .null }
            let start = F3(x1, y1, z1), end = F3(x2, y2, z2)
            guard simd_length(end - start) > 0, simd_length(end - start) < 10_000 else { return .null }
            guard let hit = ph.world.shapeCast(.sphere(radius: min(max(r, 0.001), 100)), from: P3Transform(p: start), translation: end - start, mask: layerMask(ph, args, 7)) else { return .null }
            let center = start + hit.fraction * (end - start)
            return .record(["id": .string(ph.owner(hit.body).map { scene.idOf($0) } ?? ""), "x": Scene3DModel.rounded(center.x), "y": Scene3DModel.rounded(center.y), "z": Scene3DModel.rounded(center.z),
                            "nx": Scene3DModel.rounded(hit.normal.x), "ny": Scene3DModel.rounded(hit.normal.y), "nz": Scene3DModel.rounded(hit.normal.z), "fraction": Scene3DModel.rounded(hit.fraction)])
        case "g3d.pointQuery", "g3d.regionQuery":
            guard let ph = physics, let x = num(0), let y = num(1), let z = num(2) else { return .null }
            let a = F3(x, y, z)
            let b = F3(num(3) ?? x, num(4) ?? y, num(5) ?? z)
            let lo = simd_min(a, b), hi = simd_max(a, b)
            var shapes: [Int32] = []
            let pose = P3Transform(p: (lo + hi) * 0.5)
            ph.world.overlap(.box(halfExtents: simd_max((hi - lo) * 0.5, F3(repeating: 0.0001))), at: pose, &shapes)
            var ids = Set<String>()
            for shape in shapes.prefix(256) {
                if let n = ph.owner(ph.world.bodyOwningShape(shape)), !n.id.isEmpty { ids.insert(n.id) }
            }
            for model in ph.deformables {
                let r = F3(repeating: model.body.radius)
                if !model.node.id.isEmpty && !any(model.mesh.hi + r .< lo) && !any(model.mesh.lo - r .> hi) { ids.insert(model.node.id) }
            }
            let sorted = ids.sorted()
            if name == "g3d.pointQuery" { return sorted.first.map(Value.string) ?? .null }
            return .list(sorted.prefix(64).map(Value.string))
        default:
            return .null
        }
    }

    func perform(_ name: String, _ args: [Value]) {
        if performGame(name, args) { return }
        if performCustom(name, args) { return }
        func num(_ i: Int) -> Float? { args.clampedFloat(at: i, limit: 1e6) }
        switch name {
        case "g3d.sculpt":
            guard let id = args.first?.asString, let n = scene.terrainNode(id),
                  let x = num(1), let z = num(2), let radius = num(3), radius > 0, let amount = num(4), amount != 0 else { return }
            let supports = physics?.terrainSupports(n, x: x, z: z, radius: radius, scene: scene) ?? [:]
            let changed = scene.sculpt(n, x: x, z: z, radius: radius, amount: amount)
            guard !changed.isEmpty else { return }
            if n.bodySpec != .null {
                if let terrain = n.terrain, n.body >= 0 {
                    for i in changed.sorted() where i < terrain.colliderShapes.count { physics?.world.refitHeightfield(terrain.colliderShapes[i]) }
                }
                physics?.wakeTerrainSupports(supports, on: n, scene: scene)
                physicsAwake = true
            }
            showChange()
            return
        case "g3d.play":
            guard args.count >= 2, let id = args[0].asString, let clip = args[1].asString,
                  let n = scene.node(id), let player = n.animPlayer else { return }
            let loop = args.count > 2 ? args[2].isTruthy : true
            let blend = num(3) ?? 0
            let speed = num(4)
            player.play(clip: clip, loop: loop, blend: blend, speed: speed)
            scene.animatingModels = scene.animatingModels || player.isActive
            showChange()
            return
        case "g3d.stop":
            guard let id = args.first?.asString, let n = scene.node(id), let player = n.animPlayer else { return }
            player.stop()
            showChange()
            return
        case "g3d.setSpeed":
            guard let id = args.first?.asString, let s = num(1), let n = scene.node(id), let player = n.animPlayer else { return }
            player.setSpeed(s)
            showChange()
            return
        case "g3d.setTime":
            guard let id = args.first?.asString, let t = num(1), let n = scene.node(id), let player = n.animPlayer else { return }
            player.setTime(t)
            showChange()
            return
        default:
            break
        }
        guard let ph = physics else { return }
        func vec(_ from: Int) -> F3? {
            guard let x = num(from), let y = num(from + 1), let z = num(from + 2) else { return nil }
            return F3(x, y, z)
        }
        func target() -> Node3D? {
            guard let id = args.first?.asString, let n = scene.node(id), n.body >= 0 else { return nil }
            return n
        }
        if let id = args.first?.asString, let model = ph.deformables.first(where: { $0.node.id == id }),
           ["g3d.push", "g3d.setVelocity", "g3d.place"].contains(name), let value = vec(1) {
            ph.wakeDeformable(model)
            if name == "g3d.place" {
                model.body.move(by: value - model.body.center)
                model.body.kick(.zero, replacing: true)
            } else {
                model.body.kick(value, replacing: name == "g3d.setVelocity")
            }
            model.draw(alpha: 1)
            physicsAwake = true
            showChange()
            return
        }
        let w = ph.world
        ph.kicked = true
        switch name {
        case "g3d.push":
            guard let n = target(), let v = vec(1) else { return }
            w.setLinearVelocity(n.body, w.linearVelocity(n.body) + v)
        case "g3d.impulse":
            guard let n = target(), let v = vec(1) else { return }
            w.applyLinearImpulse(n.body, v)
        case "g3d.setVelocity":
            guard let n = target(), let v = vec(1) else { return }
            w.setLinearVelocity(n.body, v)
        case "g3d.spin":
            guard let n = target(), let v = vec(1) else { return }
            w.setAngularVelocity(n.body, w.angularVelocity(n.body) + v * (.pi / 180))
        case "g3d.place":
            guard let n = target(), let p = vec(1) else { return }
            w.setTransform(n.body, position: p, rotation: w.rotation(n.body))
            w.setLinearVelocity(n.body, .zero)
            w.setAngularVelocity(n.body, .zero)
            ph.characters[n.body]?.vy = 0
            n.bodyPos = p
            n.bodyAwake = true
        case "g3d.gravity":
            guard let g = vec(0) else { return }
            gravity = g
            ph.setGravity(g)
        case "g3d.walk":
            guard let n = target(), let x = num(1), let z = num(2) else { return }
            ph.navAgents[n.body] = nil
            ph.walkCharacter(n.body, F3(x, 0, z))
        case "g3d.drive":
            guard let n = target(), let throttle = num(1) else { return }
            ph.driveVehicle(n.body, throttle: throttle, steer: num(2) ?? 0, brake: num(3) ?? 0)
        case "g3d.jump":
            guard let n = target() else { return }
            ph.jumpCharacter(n.body, num(1))
        case "g3d.motor":
            guard let n = target(), let speed = num(1) else { return }
            ph.setMotor(n, speed)
        case "g3d.wake":
            ph.wakeAll()
        case "g3d.reset":
            ph.reset(scene)
        default:
            return
        }
        physicsAwake = !ph.sleeping
        showChange()
    }
}
