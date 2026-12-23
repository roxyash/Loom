import LoomSIMD

final class SceneParticles3D {
    private let glyph: (UnicodeScalar) -> SceneGlyph3D?
    private let heights = ParticleHeights3D()
    private var ranks = ParticleRanks3D()
    private var known: Set<UInt8> = []
    private(set) var glyphs = [SceneGlyph3D?](repeating: nil, count: 256)

    init(glyph: @escaping (UnicodeScalar) -> SceneGlyph3D?) {
        self.glyph = glyph
    }

    var bytes: Int { glyphs.reduce(0) { $0 + ($1?.bytes ?? 0) } }

    func forEachCard(_ scene: Scene3DModel, _ view: SceneView3D, _ body: (ParticleCard3D, _ isLit: Bool) -> Void) {
        ranks.rank(scene, camera: view.eye, planes: M3D.frustumPlanes(view.viewProj))
        let reach = ranks.collisionReach
        if let reach { _ = heights.update(scene: scene, center: SIMD2(scene.particleCentre.x, scene.particleCentre.z), extent: reach) }
        ranks.forEachSystem(in: scene, heights: reach == nil ? nil : heights) { spec, system in
            load(spec.glyphs, scene.glyphCodes.scalars)
            if spec.hasSplashes { load(spec.splashGlyphs, scene.glyphCodes.scalars) }
            let flight = ParticleFlight3D(system, heights: heights, time: scene.time, eye: view.eye, right: view.right, up: view.up)
            for index in 0..<flight.count {
                flight.forEachCard(index) { body($0, spec.lit) }
            }
        }
    }

    private func load(_ codes: [UInt8], _ extended: [UInt32]) {
        for code in codes where known.insert(code).inserted {
            let index = Int(code) - GlyphCodes3D.firstExtended
            guard code != 127, index < extended.count, let scalar = UnicodeScalar(index < 0 ? UInt32(code) : extended[index]) else { continue }
            glyphs[Int(code)] = glyph(scalar)
        }
    }
}
