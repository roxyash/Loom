import Foundation
import LoomSIMD

extension RasterCards3D {
    func addGrass(_ fields: [(Node3D, GlyphGrass3D)], _ scene: Scene3DModel, _ view: SceneView3D, _ frame: inout RasterFrame3D, mask: SceneGlyph3D) {
        var pushers: [F3] = []
        for p in scene.grassPushers {
            guard let node = scene.node(p.id), node.shown else { continue }
            let at = node.worldPosition
            pushers.append(F3(at.x, at.z, p.radius))
        }
        var available = max(65_536, frame.width * frame.height * 16)
        for (i, field) in fields.enumerated() {
            let share = available / (fields.count - i)
            let set = frame.asciiSets?.index(field.0) ?? 0
            available -= add(field.0, field.1, scene, view, pushers: pushers, half: frame.half, mask: mask, budget: share, asciiSet: set)
        }
    }

    private static func coprimeStep(_ count: Int) -> Int {
        var step = max(1, Int(Double(count) * ((5.0.squareRoot() - 1) / 2)))
        while step > 1 {
            var a = count, b = step
            while b != 0 { (a, b) = (b, a % b) }
            if a == 1 { break }
            step -= 1
        }
        return step
    }

    private static func bend(_ pushers: [F3], at root: F3) -> F3 {
        var bend = F3.zero
        for p in pushers {
            let d = SIMD2(root.x - p.x, root.z - p.y), distance = simd_length(d)
            guard distance < p.z, distance >= 1e-3 else { continue }
            let f = 1 - distance / p.z
            bend += F3(d.x / distance, 1, d.y / distance) * (f * f)
        }
        return bend
    }

    private func add(_ node: Node3D, _ grass: GlyphGrass3D, _ scene: Scene3DModel, _ view: SceneView3D, pushers: [F3], half: SIMD2<Float>, mask: SceneGlyph3D, budget: Int, asciiSet: UInt8) -> Int {
        let step = Self.coprimeStep(grass.cards.count)
        var area = budget, index = 0
        let matrix = node.instance, axis = matrix.columns.1
        let scale = simd_length(F3(axis.x, axis.y, axis.z)), color = Scene3DModel.rgb(node.color)
        let live = grass.live, start = count, phases = view.phases
        let time = Float(scene.time.truncatingRemainder(dividingBy: ScenePhases3D.clockWrap))
        let clock = scene.time * Double(live.rate) * 2 * .pi + phases.gustTurns * Double(live.wind) * 1.5
        let cycle = Float(clock.truncatingRemainder(dividingBy: 2 * .pi))
        var surface = RasterSurface3D(material: 1, roughness: 0, metalness: 0)
        (surface.receives, surface.asciiStyle, surface.asciiSet) = (node.receiveShadow, node.asciiStyle & 7, asciiSet)
        let look = add(surface)
        for _ in grass.cards.indices {
            let card = grass.cards[index]
            index += step
            if index >= grass.cards.count { index -= grass.cards.count }
            guard let glyph = glyph(Int(card.glyph & 255), weight: grass.weight, codes: scene.glyphCodes, mask: mask) else { continue }
            let at = matrix * F4(card.x, card.y, card.z, 1), root = F3(at.x, at.y, at.z)
            let toEye = view.eye - root, h = card.height * scale
            let facing = simd_length(toEye) > 1e-4 ? simd_normalize(toEye) : F3(0, 0, 1)
            let side = simd_cross(F3(0, 1, 0), facing)
            let right = simd_length(side) > 1e-3 ? simd_normalize(side) : F3(1, 0, 0)
            let up = simd_normalize(simd_cross(facing, right))
            let phase = Float(card.glyph >> 24) / 255 * 6.2831
            let sway = sin(Float(phases.sway) + root.x * 0.7 + root.z * 0.4 + phase) * 0.12 * grass.sway * Float(phases.gust)
            let push = Self.bend(pushers, at: root)
            var wave: Float = 0
            if live.enabled {
                let motion = simd_length(SIMD2(push.x, push.z)) + push.y
                wave = sin(cycle + live.wind * 1.5 * phases.gustWave(root, time) + live.motion * motion * 3 + phase)
            }
            let bent = F3(push.x, -min(push.y, 1) * 0.45, push.z)
            let rise = (up * (1 + 0.08 * wave) + right * sway + bent) * h
            let across = right * (0.625 * h), tint = color * Scene3DModel.rgb(card.color) * (1 + 0.12 * wave)
            guard let blade = RasterCard3D(origin: root + rise - across * 0.5, across: across, down: -rise, tint: F4(tint, 1),
                                           surface: look, glyph: glyph, projection: view.viewProj, half: half) else { continue }
            add(blade, within: &area)
            if area == 0 { break }
        }
        if count > start, grass.sway > 0 || live.rate > 0 { animating = true }
        return budget - area
    }
}
