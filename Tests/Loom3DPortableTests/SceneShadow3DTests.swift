@testable import Loom3D
@testable import LoomCore
import LoomSIMD
import XCTest

final class SceneShadow3DTests: XCTestCase {
    private static let white: UInt32 = 0xFFFF_FFFF
    private static let slanted = simd_normalize(F3(1, -1, 0))
    private static let lit = 231, shaded = 114

    private func light(_ kind: Node3D.LightKind, intensity: Float = 1, direction: F3 = F3(0, -1, 0)) -> Node3D {
        let node = Node3D(Element(node: 0, kind: .rect, scope: .empty))
        (node.kind, node.lightKind, node.intensity, node.direction) = (.light, kind, intensity, direction)
        return node
    }

    private func view(sun: F3 = slanted, shadows: Bool = true, strength: Float = 0.65, ambient: Float = 1) -> SceneView3D {
        var camera = SceneCamera3D(), view = SceneView3D()
        (camera.ortho, camera.size) = (true, 4)
        view.eye = F3(0, 10, 0.001)
        view.viewProj = camera.projection(distance: 10, aspect: 1, fov: camera.fov) * M3D.lookAt(eye: view.eye, target: .zero)
        view.lighting = SceneLighting3D([light(.directional, direction: sun), light(.ambient, intensity: 0.2)])
        if shadows { view.shadow = SceneShadowFit3D(direction: sun, inverseViewProj: view.viewProj.inverse, reach: 50) }
        (view.shadowStrength, view.shadowAmbient) = (strength, ambient)
        return view
    }

    private func surface(receives: Bool = true) -> RasterSurface3D {
        var surface = RasterSurface3D(material: 1, roughness: 128, metalness: 0)
        surface.receives = receives
        return surface
    }

    private func draw(_ view: SceneView3D, side: Int = 64, casts: Bool = true, receives: Bool = true, plate: MeshData? = Primitives.box(), plateTurn: F3 = .zero, groundTurn: F3 = .zero) -> SceneRaster3D {
        let raster = SceneRaster3D()
        XCTAssertTrue(raster.begin(view, width: side, height: side))
        raster.add(Primitives.plane(), M3D.trs(.zero, groundTurn, F3(4, 1, 4)), color: Self.white, surface(receives: receives), view)
        if let plate { raster.add(plate, M3D.trs(F3(-1, 1, 0), plateTurn, F3(1, 0.1, 1)), color: Self.white, surface(), view, casts: casts) }
        raster.finish()
        return raster
    }

    private func red(_ raster: SceneRaster3D, _ x: Int, _ y: Int) -> Int { Int(raster.pixels[(y * raster.width + x) * 4]) }

    func testAPlateShadesTheGroundAlongTheSun() {
        let raster = draw(view())
        XCTAssertEqual(red(raster, 34, 32), Self.shaded, accuracy: 1)
        XCTAssertEqual(red(raster, 52, 32), Self.lit, accuracy: 1)
        XCTAssertEqual(red(raster, 34, 50), Self.lit, accuracy: 1)
        XCTAssertEqual(red(raster, 34, 14), Self.lit, accuracy: 1)
        XCTAssertEqual(red(draw(view(shadows: false)), 34, 32), Self.lit, accuracy: 1)
        XCTAssertEqual(red(draw(view(sun: simd_normalize(F3(-1, -1, 0)))), 34, 32), Self.lit, accuracy: 1)
    }

    func testStrengthIsTheShareOfSunTakenAndAmbientTheShareOfSkyKept() {
        XCTAssertEqual(red(draw(view(strength: 1)), 34, 32), 51, accuracy: 1)
        XCTAssertEqual(red(draw(view(strength: 0)), 34, 32), Self.lit, accuracy: 1)
        let dim = draw(view(ambient: 0.5))
        XCTAssertEqual(red(dim, 34, 32), 89, accuracy: 1)
        XCTAssertEqual(red(dim, 52, 32), Self.lit, accuracy: 1)
    }

    func testCastingAndReceivingCanBeTurnedOff() {
        XCTAssertEqual(red(draw(view(), casts: false), 34, 32), Self.lit, accuracy: 1)
        XCTAssertEqual(red(draw(view(), receives: false), 34, 32), Self.lit, accuracy: 1)
    }

    func testOnlyFacesTurnedToTheSunCast() {
        XCTAssertEqual(red(draw(view(), plate: Primitives.plane()), 34, 32), Self.shaded, accuracy: 1)
        XCTAssertEqual(red(draw(view(), plate: Primitives.plane(), plateTurn: F3(180, 0, 0)), 34, 32), Self.lit, accuracy: 1)
    }

    func testALitSurfaceDoesNotShadeItself() {
        for sun in [F3(0, -1, 0), Self.slanted, simd_normalize(F3(-0.4, -1, -0.3)), simd_normalize(F3(3, -1, 2))] {
            for turn in [F3(0, 0, 0), F3(0, 0, 20), F3(30, 0, -45), F3(-50, 0, 10)] {
                let plain = draw(view(sun: sun, shadows: false), plate: nil, groundTurn: turn)
                XCTAssertEqual(draw(view(sun: sun), plate: nil, groundTurn: turn).pixels, plain.pixels, "\(sun) \(turn)")
            }
        }
    }

    func testTheEdgeOfAShadowIsSoft() {
        let raster = draw(view(), side: 512)
        let row = (300...350).map { red(raster, $0, 256) }
        XCTAssertEqual(row.first, Self.shaded)
        XCTAssertEqual(row.last, Self.lit)
        XCTAssertEqual(row, row.sorted())
        XCTAssertGreaterThanOrEqual(Set(row).count, 4)
    }

    func testTheMapIsLitOutsideItsSquareAndBehindItsFarPlane() {
        let map = RasterShadow3D()
        var fit = SceneShadowFit3D(direction: F3(0, -1, 0), inverseViewProj: M3D.identity, reach: 1)
        fit.matrix = M3D.ortho(halfWidth: 4, halfHeight: 4, near: 0, far: 10) * M3D.lookAt(eye: F3(0, 10, 0), target: .zero)
        (fit.texel, fit.bias) = (8 / 1024, 0.0001)
        map.begin(fit, towardsSun: F3(0, 1, 0))
        for corner in [F3(-1, 5, -1), F3(-1, 5, 1), F3(1, 5, 1), F3(1, 5, -1)] { map.append(corner) }
        map.add([0, 1, 2, 0, 2, 3], base: 0, culls: false)
        map.finish()
        XCTAssertEqual(map.triangles, 2)
        let up = F3(0, 1, 0)
        XCTAssertEqual(map.light(at: F3(0, 0, 0), normal: up), 0)
        XCTAssertEqual(map.light(at: F3(0.5, 4.9, -0.5), normal: up), 0)
        XCTAssertEqual(map.light(at: F3(0, 6, 0), normal: up), 1)
        XCTAssertEqual(map.light(at: F3(2, 0, 0), normal: up), 1)
        XCTAssertEqual(map.light(at: F3(5, 0, 0), normal: up), 1)
        XCTAssertEqual(map.light(at: F3(0, -1, 0), normal: up), 1)
        XCTAssertEqual(map.light(at: F3(.nan, 0, 0), normal: up), 1)
        XCTAssertEqual(map.light(at: F3(1, 0, 0), normal: up), 0.5, accuracy: 0.26)
        map.begin(fit, towardsSun: up)
        map.finish()
        XCTAssertEqual(map.light(at: F3(0, 0, 0), normal: up), 1)
    }

    func testBrokenCastersAreSafe() {
        let lit = draw(view(), plate: nil)
        for place in [F3(.nan, 1, 0), F3(.infinity, 1, 0), F3(0, 1e30, 0)] {
            let raster = SceneRaster3D(), view = view()
            XCTAssertTrue(raster.begin(view, width: 64, height: 64))
            raster.add(Primitives.plane(), M3D.trs(.zero, .zero, F3(4, 1, 4)), color: Self.white, surface(), view)
            raster.add(Primitives.box(), M3D.trs(place, .zero, F3(1, 1, 1)), color: Self.white, surface(), view)
            var broken = Primitives.plane()
            broken.indices = [0, 1, 9, 0, 1]
            raster.add(broken, M3D.trs(F3(0, 1, 0), .zero, F3(1e-30, 1, 1e-30)), color: Self.white, surface(), view)
            raster.finish()
            XCTAssertEqual(raster.pixels, lit.pixels, "\(place)")
        }
    }

    func testTheMapFollowsTheCameraInWholeTexels() {
        var camera = SceneCamera3D()
        camera.fov = 50
        for shift in [Float(0), 0.013, 0.4, 7.77] {
            let eye = F3(shift, 6, 10 + shift), target = F3(shift, 0, shift)
            let viewProj = camera.projection(distance: simd_length(eye - target), aspect: 1.5, fov: camera.fov) * M3D.lookAt(eye: eye, target: target)
            let fit = SceneShadowFit3D(direction: simd_normalize(F3(-0.4, -1, -0.3)), inverseViewProj: viewProj.inverse, reach: SceneShadowFit3D.reach(fogFar: nil, ortho: false, distance: simd_length(eye - target)))
            let origin = fit.matrix * F4(0, 0, 0, 1), texels = F3(origin.x, origin.y, 0) * Float(SceneShadowSettings3D.mapSize) / 2
            XCTAssertEqual(texels.x, texels.x.rounded(), accuracy: 0.01, "\(shift)")
            XCTAssertEqual(texels.y, texels.y.rounded(), accuracy: 0.01, "\(shift)")
            XCTAssertGreaterThan(fit.texel, 0)
            for corner in [F3(shift - 3, 0, shift - 3), F3(shift + 3, 2, shift + 3)] {
                let placed = fit.matrix * F4(corner, 1)
                XCTAssertLessThan(max(abs(placed.x), abs(placed.y)), 1, "\(shift)")
                XCTAssertTrue((0...1).contains(placed.z), "\(shift)")
            }
        }
        XCTAssertEqual(SceneShadowFit3D.reach(fogFar: 12, ortho: false, distance: 10), 12)
        XCTAssertEqual(SceneShadowFit3D.reach(fogFar: 500, ortho: false, distance: 10), 70)
        XCTAssertEqual(SceneShadowFit3D.reach(fogFar: nil, ortho: false, distance: 10), 50)
        XCTAssertEqual(SceneShadowFit3D.reach(fogFar: nil, ortho: true, distance: 10), 70)
    }

    func testSettingsHaveTheDefaultsAndLimitsOfTheMetalScene() {
        let plain = SceneShadowSettings3D()
        XCTAssertEqual([plain.strength, plain.ambient], [0.65, 1])
        XCTAssertTrue(plain.isOn && plain.contact)
        let set = SceneShadowSettings3D(["shadows": .bool(false), "shadowStrength": .double(3), "shadowAmbient": .double(-1), "contactShadows": .bool(false)])
        XCTAssertEqual([set.strength, set.ambient], [1, 0])
        XCTAssertFalse(set.isOn || set.contact)
    }

    func testACapsuleDarkensTheGroundUnderItAndBlocksAPointLight() {
        let capsule = SceneOccluder3D(low: F3(0, 0.5, 0), high: F3(0, 1.5, 0), radius: 0.5), up = F3(0, 1, 0)
        XCTAssertEqual(SceneOccluder3D.ambientKept([capsule], at: .zero, normal: up), 0.2, accuracy: 1e-5)
        XCTAssertEqual(SceneOccluder3D.ambientKept([capsule], at: F3(0.5, 0, 0), normal: up), 1 - 0.8 * Float(0.5).squareRoot() * 0.5, accuracy: 1e-4)
        XCTAssertEqual(SceneOccluder3D.ambientKept([capsule], at: F3(4, 0, 0), normal: up), 1)
        XCTAssertEqual(SceneOccluder3D.ambientKept([capsule], at: .zero, normal: -up), 1)
        XCTAssertEqual(SceneOccluder3D.ambientKept([capsule, capsule], at: .zero, normal: up), 0.04, accuracy: 1e-5)
        XCTAssertEqual(SceneOccluder3D.lightKept([capsule], at: F3(-2, 1, 0), towards: F3(1, 0, 0), reach: 6), 0)
        XCTAssertEqual(SceneOccluder3D.lightKept([capsule], at: F3(-2, 1, 0), towards: F3(-1, 0, 0), reach: 6), 1)
        XCTAssertEqual(SceneOccluder3D.lightKept([capsule], at: F3(-2, 1, 0), towards: F3(1, 0, 0), reach: 1), 1)
        let grazing = SceneOccluder3D.lightKept([capsule], at: F3(-2, 1, 0.6), towards: F3(1, 0, 0), reach: 6)
        XCTAssertGreaterThan(grazing, 0.05)
        XCTAssertLessThan(grazing, 0.95)
    }

    func testContactShadeIsInTheLightOfTheRaster() {
        var view = view(shadows: false)
        let plain = draw(view, plate: nil)
        view.occluders = [SceneOccluder3D(low: F3(0, 0.5, 0), high: F3(0, 1.5, 0), radius: 0.5)]
        let shaded = draw(view, plate: nil)
        XCTAssertEqual(red(plain, 32, 32), Self.lit, accuracy: 1)
        XCTAssertEqual(red(shaded, 32, 32), Self.lit - 41, accuracy: 2)
        XCTAssertEqual(red(shaded, 4, 4), Self.lit, accuracy: 1)
    }
}
