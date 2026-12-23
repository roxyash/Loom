import Foundation
import LoomCore
import LoomSIMD

public final class SceneDriver3D {
    public static let maxScenes = 4
    static let longestStep = 0.1
    static let longestSlice = 1.0 / 30

    let scene = Scene3DModel()
    let simulation: SceneSimulation3D
    public let isMain: Bool
    private let raster = SceneRaster3D()
    private let tick: ((Double) -> Void)?
    private let handle: ((String, [Value]) -> Void)?
    private let refresh: (() -> Void)?
    private weak var container: Element?
    private var spec = Value.null
    private var camera = SceneCamera3D()
    private var view = SceneView3D()
    private var linear = false
    private var paused = false
    private var ticking = true
    private var size = CGSize.zero
    private var stirred = false
    private var lastTick = 0.0
    private var unseen = 0.0
    private var needsUpdate = true
    public private(set) var needsDraw = true
    public private(set) var drawMs = 0.0
    public private(set) var hoverPaused = false

    public init(trust: LoomTrust, materials: [String: LoomShaderProgram] = [:], document: Document? = nil, isMain: Bool = true,
                tick: ((Double) -> Void)? = nil, handle: ((String, [Value]) -> Void)? = nil, refresh: (() -> Void)? = nil) {
        self.isMain = isMain
        self.tick = tick
        self.handle = handle
        self.refresh = refresh
        simulation = SceneSimulation3D(scene: scene, trust: trust, document: document, isMain: isMain)
        simulation.longestSlice = Self.longestSlice
        scene.trust = trust
        scene.portableMaterials = materials
        scene.limits = SceneLimits.forTrust(trust)
        simulation.host = self
    }

    public static func materials(in document: Document) -> [String: LoomShaderProgram] {
        var out: [String: LoomShaderProgram] = [:]
        for info in LoomShaderCode.shaders(in: document.meta) {
            if let program = LoomShaderCode.program(info), program.kind == .material { out[info.name] = program }
        }
        return out
    }

    public static func applies(to document: Document) -> Bool {
        document.nodes.contains { node in node.props.contains { $0.key == .scene3d } }
    }

    public var wantsClock: Bool {
        scene.hasTerrainWork || !paused && (tick != nil && ticking || simulation.fixedTicking || isLively)
    }

    private var isLively: Bool { scene.moving || scene.tweening || scene.animatingModels || scene.swaying || stirred || simulation.physicsAwake || !simulation.followSettled }

    public var pixels: [UInt8] { raster.pixels }
    public var width: Int { raster.width }
    public var height: Int { raster.height }

    public func sync(_ element: Element) {
        if container !== element {
            container = element
            scene.structureDirty = true
            needsDraw = true
        }
        var changed = element.style.scene3d != spec
        if changed { configure(element.style.scene3d) }
        if scene.sync(element) { (needsUpdate, needsDraw, changed) = (true, true, true) }
        if scene.hasPendingModels, scene.refreshPendingModels() { (needsUpdate, needsDraw, changed) = (true, true, true) }
        syncBodies()
        if changed, !scene.swayNodes.isEmpty { stirred = true }
        if element.frame.size != size {
            size = element.frame.size
            needsDraw = true
        }
    }

    private func syncBodies() {
        simulation.sync()
        if scene.batchesDirty { scene.rebuildBatches() }
    }

    private func configure(_ value: Value) {
        spec = value
        let fields = value.asRecord
        camera = SceneCamera3D(fields?["camera"])
        simulation.configure(value, camera: camera)
        view.background = Scene3DModel.color(fields?["background"], 0)
        view.fogColor = Scene3DModel.rgb(fields?["fogColor"].map { Scene3DModel.color($0, 0xFFFF_FFFF) } ?? view.background)
        view.fog = nil
        if let fog = fields?["fog"]?.asList, fog.count == 2 { view.fog = (Scene3DModel.float(fog[0], 10), Scene3DModel.float(fog[1], 40)) }
        view.triangles = scene.limits.triangles
        view.shadows = SceneShadows3D(fields)
        linear = fields?["linear"]?.isTruthy ?? false
        paused = fields?["paused"]?.isTruthy ?? false
        let ticked = ticking
        ticking = fields?["ticks"]?.isTruthy ?? true
        if ticking, !ticked { lastTick = scene.time }
        hoverPaused = fields?["hoverPaused"]?.isTruthy ?? false
        needsDraw = true
    }

    public func advance(_ elapsed: Double) {
        if scene.hasTerrainWork { mesh() }
        guard !paused else { return }
        let step = min(max(elapsed.isFinite ? elapsed : 0, 0), Self.longestStep)
        needsDraw = needsDraw || isLively
        scene.time += step
        unseen += step
        if step > 0 { stirred = false }
        simulation.advance(step)
        scene.update(dt: Float(step))
        simulation.placeStaticTweens()
        needsUpdate = false
        needsDraw = needsDraw || isLively
        runTick()
        simulation.dispatchModelEvents()
        simulation.dispatchPhysicsEvents()
        if scene.batchesDirty { scene.rebuildBatches() }
    }

    private func runTick() {
        guard ticking, let tick else { return }
        let rate = scene.limits.ticksPerSecond, passed = scene.time - lastTick
        guard rate <= 0 || passed >= 1 / rate * 0.999 else { return }
        lastTick = scene.time
        tick((min(passed, 0.25) * 10_000).rounded() / 10_000)
    }

    private func mesh() {
        let ready = scene.prepareTerrainHeights()
        syncBodies()
        guard ready else { return }
        scene.buildTerrainChunks()
        (needsUpdate, needsDraw) = (true, true)
    }

    public func finishTerrain(within seconds: Double) {
        let deadline = Date().addingTimeInterval(seconds)
        while scene.hasTerrainWork, Date() < deadline {
            mesh()
            if scene.hasTerrainWork { Thread.sleep(forTimeInterval: 0.001) }
        }
    }

    @discardableResult
    public func draw(width: Int, height: Int) -> Bool {
        guard size.width >= 1, size.height >= 1 else { return false }
        if width == raster.width, height == raster.height, !raster.pixels.isEmpty, !needsDraw { return false }
        let start = DispatchTime.now().uptimeNanoseconds
        if needsUpdate { scene.update() }
        needsUpdate = false
        view.lighting = SceneLighting3D(scene.authoredNodes)
        look(after: unseen)
        unseen = 0
        needsDraw = false
        guard raster.draw(scene, view, width: width, height: height) else { return false }
        drawMs = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6
        return true
    }

    private func look(after elapsed: Double) {
        let look = simulation.look(after: elapsed), position = look.eye, target = look.target
        let turn = M3D.lookAt(eye: position, target: target, up: look.up)
        let distance = max(0.1, simd_length(position - target))
        view.viewProj = camera.projection(distance: distance, aspect: Float(max(1, size.width)) / Float(max(1, size.height)), fov: look.fov) * turn
        view.shadow = view.shadows.active(view.lighting, linear: linear)
            ? SceneShadows3D.fit(direction: view.lighting.direction, viewProj: view.viewProj, distance: distance, ortho: camera.ortho, fogFar: view.fog?.far)
            : nil
        view.eye = position
        view.right = F3(turn.columns.0.x, turn.columns.1.x, turn.columns.2.x)
        view.up = F3(turn.columns.0.y, turn.columns.1.y, turn.columns.2.y)
        scene.viewPlanes = M3D.frustumPlanes(view.viewProj)
    }

    public func release() {
        raster.release()
        needsDraw = true
    }

    public var bufferBytes: Int { raster.bytes }

    private static func arguments(_ id: String, _ point: F3) -> [Value] {
        [.string(id), Scene3DModel.rounded(point.x), Scene3DModel.rounded(point.y), Scene3DModel.rounded(point.z)]
    }

    public func tapArguments(at point: CGPoint) -> [Value]? {
        guard let (origin, direction) = SceneCamera3D.ray(through: point, in: size, viewProj: view.viewProj) else { return nil }
        if let hit = scene.pick(origin: origin, direction: direction) { return Self.arguments(hit.id, hit.point) }
        guard abs(direction.y) > 1e-5, -origin.y / direction.y > 0 else { return nil }
        let ground = origin - direction * (origin.y / direction.y)
        return Self.arguments("", F3(ground.x, 0, ground.z))
    }

    public static let nothingHovered = arguments("", .zero)

    public func hoverArguments(at point: CGPoint) -> [Value] {
        guard let (origin, direction) = SceneCamera3D.ray(through: point, in: size, viewProj: view.viewProj),
              let hit = scene.pick(origin: origin, direction: direction, hovering: true), !hit.id.isEmpty else { return Self.nothingHovered }
        return Self.arguments(hit.id, hit.point)
    }

    public func perform(_ name: String, _ arguments: [Value]) { simulation.perform(name, arguments) }

    public func query(_ name: String, _ arguments: [Value]) -> Value { simulation.query(name, arguments) }

    public func holds(_ id: String) -> Bool { scene.node(id) != nil }

    public var holdsBody: Bool { simulation.physics?.grabbed != nil }

    public func grabBody(at point: CGPoint) -> Bool {
        guard !paused, let physics = simulation.physics, let ray = sceneRay(through: point),
              physics.beginGrab(origin: ray.origin, direction: ray.direction) else { return false }
        simulation.physicsAwake = true
        return true
    }

    public func dragBody(to point: CGPoint) {
        guard holdsBody, let ray = sceneRay(through: point) else { return }
        simulation.physics?.moveGrab(origin: ray.origin, direction: ray.direction)
    }

    public func releaseBody() { simulation.physics?.endGrab() }
}

extension SceneDriver3D: SceneSimulationHost {
    var sceneKeys: [String] { [] }

    func sceneRay(through point: CGPoint) -> (origin: F3, direction: F3)? {
        SceneCamera3D.ray(through: point, in: size, viewProj: view.viewProj)
    }

    func sceneNeedsDraw() { (needsUpdate, needsDraw) = (true, true) }

    func scheduleScene() {}

    func handleScene(_ name: String, _ arguments: [Value]) { handle?(name, arguments) }

    func handleFixedTick(_ arguments: [Value]) -> Bool {
        let outer = needsUpdate
        needsUpdate = false
        handle?("fixedTick", arguments)
        refresh?()
        defer { needsUpdate = needsUpdate || outer }
        return needsUpdate
    }
}
