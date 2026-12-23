import Foundation
import LoomCore
import LoomGame
import LoomSIMD

struct SceneLook3D {
    var eye: F3
    var target: F3
    var up = F3(0, 1, 0)
    var fov: Float
}

final class SceneSimulation3D {
    let scene: Scene3DModel
    let game = Scene3DGame()
    let handlers: Set<String>
    private let animationEventParameters: Int
    weak var host: SceneSimulationHost?
    var trust: LoomTrust
    var physics: ScenePhysics?
    var physicsAwake = false
    var camera = SceneCamera3D()
    var cameraOverride: (eye: F3, target: F3, up: F3, fov: Float?)?
    var gravity = F3(0, -9.81, 0)
    var seed: UInt64 = 1
    var longestSlice = Double.infinity
    var workNanoseconds: () -> UInt64 = LoomTraceClock.uptimeNanoseconds
    var uptime: () -> Double = LoomTraceClock.uptime
    private var fields: [LoomPhysicsField] = []
    private var configuration = Value.null
    private var fieldSpec = Value.null
    private(set) var followTarget: F3?
    var followSettled = true

    init(scene: Scene3DModel, trust: LoomTrust, document: Document?, isMain: Bool) {
        self.scene = scene
        self.trust = trust
        let declared = document?.handlers ?? []
        handlers = Set(declared.map(\.name))
        animationEventParameters = declared.first { $0.name == "animationEvent" }?.parameters ?? 1
        game.fixedTicking = isMain && handlers.contains("fixedTick")
    }

    var fixedTicking: Bool { game.fixedTicking }

    func configure(_ value: Value, camera next: SceneCamera3D) {
        configuration = value
        let r = value.asRecord
        if next.follow != camera.follow {
            followTarget = nil
            game.rig = LoomCameraRig()
            game.lastTarget = nil
        }
        camera = next
        let spec = r?["fields"] ?? .null
        let fieldsChanged = spec != fieldSpec
        fieldSpec = spec
        fields = LoomPhysicsField.parse(r?["fields"], dimensions: 3)
        gravity = Scene3DModel.vec(r?["gravity"], F3(0, -9.81, 0))
        seed = 1
        if let given = r?["seed"]?.asDouble, given.isFinite { seed = UInt64(max(1, min(abs(given), 9_007_199_254_740_991))) }
        scene.wind = Scene3DModel.wind(spec)
        if let physics {
            physics.fields = fields
            physics.seed = seed
            if fieldsChanged { physics.wakeAll() }
            physics.setGravity(gravity)
            physics.resume()
            physicsAwake = physicsAwake || !physics.sleeping
        }
        applyGameConfig(r)
    }

    func sync() {
        guard scene.bodiesChanged || (fixedTicking && physics == nil) else { return }
        scene.bodiesChanged = false
        if physics == nil {
            guard scene.hasBodies || fixedTicking else { return }
            let made = ScenePhysics(trust: trust, gravity: gravity, handlers: handlers)
            physics = made
            applyTiming(made, configuration.asRecord)
        }
        guard let physics else { return }
        physics.fields = fields
        physics.seed = seed
        scene.update()
        physics.sync(scene)
        physicsAwake = !physics.sleeping
    }

    func advance(_ step: Double) {
        guard let physics, physicsAwake || physics.followers > 0 || fixedTicking || !physics.navAgents.isEmpty else { return }
        let slices = max(1, (step / longestSlice).rounded(.up))
        for slice in 0..<Int(slices) { _ = physics.advance(step / slices, keepsEvents: slice > 0) }
    }

    func placeStaticTweens() {
        if let physics, physics.staticTweens > 0 { physics.placeStaticTweens() }
    }

    func dispatchModelEvents() {
        guard !scene.modelEvents.isEmpty else { return }
        let queued = scene.modelEvents
        scene.modelEvents.removeAll(keepingCapacity: true)
        guard handlers.contains("animationEvent") else { return }
        for event in queued {
            let args: [Value] = [.string(event.name), .string(event.id), .string(event.clip)]
            host?.handleScene("animationEvent", Array(args.prefix(max(1, animationEventParameters))))
        }
    }

    func dispatchPhysicsEvents() {
        guard let ph = physics else { return }
        guard !ph.contacts.isEmpty || !ph.sensors.isEmpty || !ph.notes.isEmpty else { return settle(ph) }
        let contacts = ph.contacts, sensors = ph.sensors, notes = ph.notes
        ph.contacts.removeAll(keepingCapacity: true)
        ph.sensors.removeAll(keepingCapacity: true)
        ph.notes.removeAll(keepingCapacity: true)
        func id(_ node: Node3D?) -> String { node.map { scene.idOf($0) } ?? "" }
        var events: [(String, [Value])] = []
        for contact in contacts {
            let a = id(contact.a), b = id(contact.b)
            if a.isEmpty && b.isEmpty { continue }
            events.append(("collide3d", [.string(a), .string(b), Scene3DModel.rounded(contact.speed)]))
        }
        for (sensor, other) in sensors { events.append(("sensor3d", [.string(id(sensor)), .string(id(other))])) }
        for (name, args) in events + notes { host?.handleScene(name, args) }
        settle(ph)
    }

    private func settle(_ ph: ScenePhysics) {
        guard let live = physics, live === ph else { return }
        let awake = !live.sleeping
        if physicsAwake && !awake, handlers.contains("settle3d") {
            physicsAwake = false
            host?.handleScene("settle3d", [])
            physicsAwake = !live.sleeping
            return
        }
        physicsAwake = awake
    }

    func look(after dt: Double) -> SceneLook3D {
        var target = camera.target, position = camera.position
        followSettled = true
        if !camera.follow.isEmpty {
            if let node = scene.node(camera.follow) {
                let want = node.worldPosition
                followTarget = game.rigged ? followRig(want, node: node, dt: dt) : follow(want, dt: dt)
                target = followTarget ?? want
            }
            position = target + camera.offset
            target += camera.target
        }
        if !(game.rigged && !camera.follow.isEmpty) {
            let shake = shakeOnly(dt: dt)
            position += shake
            target += shake
        }
        if let cameraOverride {
            return SceneLook3D(eye: cameraOverride.eye, target: cameraOverride.target, up: cameraOverride.up, fov: cameraOverride.fov ?? camera.fov)
        }
        return SceneLook3D(eye: position, target: target, fov: camera.fov)
    }

    private func follow(_ want: F3, dt: Double) -> F3 {
        guard let current = followTarget, camera.smoothing > 0 else { return want }
        guard dt > 0 else {
            followSettled = simd_length(want - current) < 0.002
            return current
        }
        let next = current + (want - current) * Float(1 - exp(-dt / Double(camera.smoothing)))
        followSettled = simd_length(want - next) < 0.002
        return followSettled ? want : next
    }

    func detach() {
        physics?.removeAll()
        physics = nil
    }
}
