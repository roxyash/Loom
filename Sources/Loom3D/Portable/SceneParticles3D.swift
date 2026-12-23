import LoomSIMD

final class SceneParticles3D {
    private let glyph: (UnicodeScalar) -> SceneGlyph3D?
    private let heights = ParticleHeights3D()
    private let sprites = RasterSprites3D()
    private var ranks = ParticleRanks3D()
    private var known: Set<UInt8> = []

    init(glyph: @escaping (UnicodeScalar) -> SceneGlyph3D?) {
        self.glyph = glyph
    }

    var bytes: Int { sprites.bytes }

    func draw(_ scene: Scene3DModel, _ view: SceneView3D, width: Int, height: Int) -> RasterSprites3D? {
        sprites.begin(viewProj: view.viewProj, width: width, height: height)
        ranks.rank(scene, camera: view.eye, planes: M3D.frustumPlanes(view.viewProj))
        let reach = ranks.collisionReach
        if let reach { _ = heights.update(scene: scene, center: SIMD2(scene.particleCentre.x, scene.particleCentre.z), extent: reach) }
        ranks.forEachSystem(in: scene, heights: reach == nil ? nil : heights) { spec, system in
            learn(spec.glyphs, scene.glyphCodes.scalars)
            if spec.hasSplashes { learn(spec.splashGlyphs, scene.glyphCodes.scalars) }
            let flight = ParticleFlight3D(system, heights: heights, time: scene.time, eye: view.eye, right: view.right, up: view.up)
            for index in 0..<flight.count {
                flight.forEachCard(index) { sprites.add($0, isLit: spec.lit) }
            }
        }
        return sprites.sprites.isEmpty ? nil : sprites
    }

    private func learn(_ codes: [UInt8], _ extended: [UInt32]) {
        for code in codes where known.insert(code).inserted {
            let index = Int(code) - GlyphCodes3D.firstExtended
            guard code != 127, index < extended.count, let scalar = UnicodeScalar(index < 0 ? UInt32(code) : extended[index]) else { continue }
            sprites.glyphs[Int(code)] = glyph(scalar)
        }
    }
}
