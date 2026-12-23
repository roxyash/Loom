import Foundation
import LoomCore
import LoomSIMD

final class SceneSprites3D {
    var glyph: ((UnicodeScalar) -> SceneGlyph3D?)?
    var pictures: [String: ScenePictureState3D] = [:]
    private let heights = ParticleHeights3D()
    private var ranks = ParticleRanks3D()
    private var glyphs: [UInt32: SceneGlyph3D?] = [:]
    private let sprites = RasterSprites3D()

    var bytes: Int {
        var total = sprites.bytes + glyphs.values.reduce(0) { $0 + ($1?.bytes ?? 0) }
        for case let .ready(picture) in pictures.values { total += picture.bytes }
        return total
    }

    static func hasWork(_ scene: Scene3DModel) -> Bool { !scene.particleNodes.isEmpty || !scene.emitterNodes.isEmpty }

    func picture(of node: Node3D) -> ScenePictureState3D {
        guard let name = node.emitter?.spec.image, !name.isEmpty else { return .missing }
        return pictures[name] ?? .missing
    }

    func isLively(_ scene: Scene3DModel, linear: Bool) -> Bool {
        if !linear, glyph != nil, scene.particlesActive { return true }
        return scene.emitterNodes.contains { node in
            guard node.shown, node.emitter?.isActive == true else { return false }
            if case .missing = picture(of: node) { return false }
            return true
        }
    }

    func refresh(_ scene: Scene3DModel, _ source: (String, ScenePicture3D?) -> ScenePictureState3D) -> Bool {
        guard !scene.emitterNodes.isEmpty || !pictures.isEmpty else { return false }
        var wanted: [String: ScenePictureState3D] = [:], changed = false
        for node in scene.emitterNodes {
            guard let name = node.emitter?.spec.image, !name.isEmpty, wanted[name] == nil else { continue }
            let known = pictures[name], next: ScenePictureState3D
            if case let .ready(picture)? = known { next = source(name, picture) } else { next = source(name, nil) }
            switch (known, next) {
            case let (.ready(old)?, .ready(new)): changed = changed || old !== new
            case (.ready?, _), (_, .ready): changed = true
            default: break
            }
            wanted[name] = next
        }
        pictures = wanted
        return changed
    }

    func draw(_ scene: Scene3DModel, _ view: SceneView3D, width: Int, height: Int) -> RasterSprites3D? {
        sprites.begin(viewProj: view.viewProj, width: width, height: height, linear: view.linear)
        if !view.linear, let glyph, !scene.particleNodes.isEmpty { addParticles(scene, view, glyph) }
        for node in scene.emitterNodes where node.shown {
            guard let emitter = node.emitter, !emitter.particles.isEmpty, case let .ready(picture) = picture(of: node) else { continue }
            let spec = emitter.spec, image = sprites.add(picture: picture)
            for particle in emitter.particles {
                let instance = spec.instance(particle)
                guard let quad = EmitterQuad3D(instance, facing: spec.facing, right: view.right, up: view.up) else { continue }
                sprites.add(quad, instance, picture: image, adds: spec.blend == .additive)
            }
        }
        return sprites.isEmpty ? nil : sprites
    }

    private func addParticles(_ scene: Scene3DModel, _ view: SceneView3D, _ glyph: (UnicodeScalar) -> SceneGlyph3D?) {
        ranks.rank(scene, camera: view.eye, planes: M3D.frustumPlanes(view.viewProj))
        guard !ranks.draws.isEmpty else { return }
        let reach = ranks.collisionReach
        if let reach { _ = heights.update(scene: scene, center: SIMD2(scene.particleCentre.x, scene.particleCentre.z), extent: reach) }
        var indices = [Int?](repeating: nil, count: 256)
        ranks.forEachSystem(in: scene, heights: reach == nil ? nil : heights) { _, spec, system, count in
            for code in spec.glyphs + (spec.hasSplashes ? spec.splashGlyphs : []) where indices[Int(code)] == nil {
                indices[Int(code)] = self.glyph(code, scene.glyphCodes.scalars, glyph).map { self.sprites.add(glyph: $0) }
            }
            let flight = ParticleFlight3D(system, heights: heights, time: scene.time, eye: view.eye, right: view.right, up: view.up)
            for index in 0..<count {
                flight.forEachCard(index) { card in
                    if let glyph = indices[Int(card.code)] { sprites.add(card, glyph: glyph, lit: spec.lit) }
                }
            }
        }
    }

    private func glyph(_ code: UInt8, _ extended: [UInt32], _ make: (UnicodeScalar) -> SceneGlyph3D?) -> SceneGlyph3D? {
        let index = Int(code) - GlyphCodes3D.firstExtended
        guard code > 32, code != 127, index < extended.count else { return nil }
        let value = index < 0 ? UInt32(code) : extended[index]
        if let known = glyphs[value] { return known }
        let made = UnicodeScalar(value).flatMap(make)
        glyphs[value] = .some(made)
        return made
    }

    func release() {
        glyphs = [:]
        pictures = [:]
        sprites.release()
    }
}
