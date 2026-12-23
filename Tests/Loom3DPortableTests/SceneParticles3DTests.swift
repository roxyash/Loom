@testable import Loom3D
import LoomCompiler
@testable import LoomCore
import LoomSIMD
import XCTest

final class SceneParticles3DTests: XCTestCase {
    private static let block = SceneGlyph3D(coverage: [UInt8](repeating: 255, count: SceneGlyph3D.width * SceneGlyph3D.height))

    private final class Stage {
        let runtime: LoomRuntime
        let driver: SceneDriver3D
        var asked: [UnicodeScalar] = []
        private var container: Element?

        init(_ source: String, trust: LoomTrust = .app) throws {
            runtime = LoomRuntime(document: try LoomCompiler.compile(source), trust: trust)
            driver = SceneDriver3D(trust: trust)
            driver.glyph = { [unowned self] scalar in
                asked.append(scalar)
                return SceneParticles3DTests.block
            }
            sync()
        }

        func sync() {
            _ = runtime.flush()
            if runtime.root.kind == .scene3D { container = runtime.root }
            runtime.root.forEachDescendant { if $0.kind == .scene3D { self.container = $0 } }
            container?.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
            if let container { driver.sync(container) }
        }

        func set(_ name: String, _ value: Value) {
            runtime.set(name, value)
            sync()
        }

        @discardableResult
        func draw() -> Bool { driver.draw(width: 100, height: 100) }

        func pixel(_ x: Int, _ y: Int) -> SIMD4<UInt8> {
            let at = (y * driver.width + x) * 4
            return SIMD4(driver.pixels[at], driver.pixels[at + 1], driver.pixels[at + 2], driver.pixels[at + 3])
        }

        var painted: Int { (0..<100 * 100).count { pixel($0 % 100, $0 / 100) != SIMD4(0, 0, 0, 255) } }
    }

    private let blue = SIMD4<UInt8>(0, 0, 255, 255), black = SIMD4<UInt8>(0, 0, 0, 255)
    private let still = "Particles3D(count: 1, area: 0.1, life: 60, size: 1, lit: false, color: \"#ff0000\", glyphs: \"o\")"

    private func scene(_ nodes: String, _ arguments: String = "", states: String = "") -> String {
        states + "\nScene3D(camera: .ortho(size: 4, position: [0, 0, 10], target: [0, 0, 0]), background: \"#000000\"\(arguments)) { \(nodes) }.frame(width: 100, height: 100)"
    }

    private func card(_ centre: F3, _ across: F3, _ along: F3) -> ParticleCard3D {
        ParticleCard3D(centre: centre, across: across, along: along, color: F3(1, 1, 1), code: 42, isNarrow: false)
    }

    func testAParticleIsDrawnAtItsPlaceInItsSizeAndColor() throws {
        let stage = try Stage(scene(still + ".position([1, 1, 0])"))
        XCTAssertTrue(stage.draw())
        let system = try XCTUnwrap(stage.driver.scene.particleNodes.first?.particles)
        let flight = ParticleFlight3D(ParticlesGPU(system, count: 1, centre: F3(1, 1, 0), windVelocity: .zero, heights: nil), heights: nil, time: 0, eye: F3(0, 0, 10), right: F3(1, 0, 0), up: F3(0, 1, 0))
        var card: ParticleCard3D?
        flight.forEachCard(0) { card = $0 }
        let centre = try XCTUnwrap(card?.centre), left = (centre.x - 0.5 + 2) * 25, top = (2 - centre.y - 0.5) * 25
        for (dx, dy, inside) in [(12, 12, true), (2, 2, true), (23, 23, true), (-2, 12, false), (27, 12, false), (12, -2, false), (12, 27, false)] {
            let pixel = stage.pixel(Int(left) + dx, Int(top) + dy)
            if inside {
                let up = 1 - (Float(Int(top) + dy) + 0.5 - top) / 25
                XCTAssertEqual(Float(pixel.x), min(255, 255 * (0.7 + 0.4 * up)), accuracy: 2, "\(dx) \(dy)")
                XCTAssertEqual([pixel.y, pixel.z, pixel.w], [0, 0, 255])
            } else {
                XCTAssertEqual(pixel, black, "\(dx) \(dy)")
            }
        }
    }

    private func row(_ card: ParticleCard3D) -> (depth: [SIMD4<Float>], red: [Int]) {
        let sprites = RasterSprites3D(), side = 8
        sprites.glyphs[42] = Self.block
        sprites.begin(viewProj: M3D.ortho(halfWidth: 1, halfHeight: 1, near: 0, far: 10), width: side, height: side)
        sprites.add(card, isLit: false)
        var depth = [SIMD4<Float>](repeating: SIMD4(repeating: 1), count: side * RasterLane3D.bandHeight)
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        SpriteLane3D().draw(sprites, RasterLight3D(), band: 0, top: 0, bottom: side, width: side, &depth, &pixels, 0) { _, _, _ in SIMD4(0, 0, 0, 255) }
        let last = (side - 1) * side
        return (Array(depth[last..<last + side]), (0..<side).map { Int(pixels[(last + $0) * 4]) })
    }

    func testAnEdgeThroughAPixelBlendsItsFourSamples() {
        let free = SIMD4<Float>(repeating: 1), taken = SIMD4<Float>(repeating: 0.5)
        let whole = row(card(F3(-0.375, 0, -5), F3(1.25, 0, 0), F3(0, 2, 0)))
        XCTAssertEqual(whole.depth, [taken, taken, taken, taken, taken, free, free, free])
        XCTAssertGreaterThan(whole.red[4], 170)
        XCTAssertEqual(Array(whole.red[5...]), [0, 0, 0])
        let halved = row(card(F3(-0.3125, 0, -5), F3(1.375, 0, 0), F3(0, 2, 0)))
        XCTAssertEqual(halved.depth[5], SIMD4(0.5, 1, 0.5, 1))
        XCTAssertEqual(halved.red[5] * 2, halved.red[4], accuracy: 2)
        XCTAssertEqual(halved.red[6], 0)
    }

    func testNearerObjectsHideParticlesAndFartherOnesDoNot() throws {
        for (depth, shows) in [(2.0, false), (-2.0, true)] {
            let stage = try Stage(scene(still + "; Mesh(.box).size([4, 4, 0.1]).position([0, 0, \(depth)]).material(.unlit(\"#0000ff\"))"))
            stage.draw()
            XCTAssertEqual(stage.pixel(50, 50) != blue, shows)
            XCTAssertEqual(stage.pixel(5, 5), blue)
        }
    }

    func testLitParticlesTakeTheLightAndFogOfTheScene() throws {
        let lit = still.replacingOccurrences(of: "lit: false, ", with: "")
        let dim = try Stage(scene("Light(.ambient, intensity: 0.4); " + lit)), foggy = try Stage(scene(still, ", fog: [0, 1], fogColor: \"#00ff00\""))
        dim.draw()
        foggy.draw()
        XCTAssertEqual(Int(dim.pixel(50, 50).x), Int(255 * 0.4 * 0.9), accuracy: 14)
        XCTAssertEqual(foggy.pixel(50, 50), SIMD4(0, 255, 0, 255))
    }

    func testParticlesWantTheClockOnlyWhileTheyCanMove() throws {
        let stage = try Stage(scene("Particles3D(count: amount)", ", paused: held", states: "state amount = 5\nstate held = false"))
        XCTAssertTrue(stage.draw())
        XCTAssertTrue(stage.driver.wantsClock)
        stage.driver.advance(1 / 60)
        XCTAssertTrue(stage.draw())
        stage.set("held", .bool(true))
        XCTAssertFalse(stage.driver.wantsClock)
        stage.draw()
        XCTAssertFalse(stage.draw())
        stage.set("held", .bool(false))
        stage.set("amount", .int(0))
        stage.draw()
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertFalse(stage.draw())
    }

    func testTheTrustLevelBoundsTheParticlesDrawn() throws {
        let nodes = "for i in range(60) { Particles3D(count: 500, life: 60, size: 0.01, area: 1).position([0, 0, 0 - i * 0.1]) }"
        for (trust, limit) in [(LoomTrust.untrusted, 3000), (.user, 8000), (.app, 20000)] {
            let stage = try Stage(scene(nodes), trust: trust)
            stage.driver.scene.update()
            let scene = stage.driver.scene
            var view = SceneView3D(), ranks = ParticleRanks3D(), systems = 0, total = 0
            view.eye = F3(0, 0, 10)
            view.viewProj = M3D.ortho(halfWidth: 2, halfHeight: 2, near: 0.1, far: 100) * M3D.lookAt(eye: view.eye, target: .zero)
            ranks.rank(scene, camera: view.eye, planes: M3D.frustumPlanes(view.viewProj))
            ranks.forEachSystem(in: scene, heights: nil) { (systems, total) = (systems + 1, total + Int($1.counts.y)) }
            XCTAssertEqual(ranks.draws.count, 48)
            XCTAssertEqual(total, limit)
            XCTAssertEqual(systems, limit / 500)
            XCTAssertEqual(ranks.draws.map(\.rank), ranks.draws.map(\.rank).sorted())
        }
    }

    func testHugeParticlesStopAtTheOverdrawLimit() {
        let sprites = RasterSprites3D()
        sprites.glyphs[42] = Self.block
        sprites.begin(viewProj: M3D.ortho(halfWidth: 1, halfHeight: 1, near: 0, far: 10), width: 2048, height: 2048)
        for _ in 0..<100 { sprites.add(card(F3(0, 0, -5), F3(9, 0, 0), F3(0, 9, 0)), isLit: false) }
        XCTAssertEqual(sprites.sprites.count, RasterSprites3D.maxOverdraw)
    }

    func testASceneThatDrawsNoParticlesKeepsNothingForThem() throws {
        let plain = try Stage(scene("Mesh(.box)"))
        plain.draw()
        XCTAssertFalse(plain.driver.keepsParticles)
        let linear = try Stage(scene(still, ", linear: true"))
        linear.draw()
        XCTAssertFalse(linear.driver.keepsParticles)
        XCTAssertEqual(linear.painted, 0)
        XCTAssertEqual(linear.asked, [])
        XCTAssertFalse(linear.driver.wantsClock)
        let changing = try Stage(scene("Mesh(.box); if shown { \(still) }", states: "state shown = true"))
        changing.draw()
        XCTAssertTrue(changing.driver.keepsParticles)
        XCTAssertGreaterThan(changing.driver.bufferBytes, plain.driver.bufferBytes)
        changing.set("shown", .bool(false))
        changing.draw()
        XCTAssertFalse(changing.driver.keepsParticles)
        XCTAssertFalse(changing.driver.wantsClock)
        XCTAssertEqual(changing.driver.pixels, plain.driver.pixels)
    }

    func testEveryGlyphIsAskedForOnce() throws {
        let stage = try Stage(scene("Particles3D(count: 9, life: 60, glyphs: \"*+●\")"))
        for _ in 0..<3 {
            stage.draw()
            stage.driver.advance(1 / 60)
        }
        XCTAssertEqual(stage.asked, ["*", "+", "●"])
    }

    func testAParticleCrossingTheNearPlaneIsCutThere() throws {
        let sprites = RasterSprites3D()
        sprites.glyphs[42] = Self.block
        sprites.begin(viewProj: M3D.perspective(fovY: .pi / 3, aspect: 1, near: 1, far: 100), width: 100, height: 100)
        sprites.add(card(F3(0, -0.2, 0), F3(1, 0, 0), F3(0, 0, -20)), isLit: false)
        let quad = try XCTUnwrap(sprites.sprites.first).quad
        XCTAssertGreaterThan(quad.minY, 49)
        XCTAssertLessThan(quad.maxY, 70)
        sprites.add(card(F3(0, 0, 5), F3(1, 0, 0), F3(0, 1, 0)), isLit: false)
        XCTAssertEqual(sprites.sprites.count, 1)
    }

    func testEndlessPlacesAreLeftOut() throws {
        let sprites = RasterSprites3D()
        sprites.glyphs[42] = Self.block
        sprites.begin(viewProj: M3D.perspective(fovY: .pi / 3, aspect: 1, near: 1, far: 100), width: 100, height: 100)
        for place in [F3(.infinity, 0, -5), F3(0, .nan, -5), F3(3e38, -3e38, -3e38)] { sprites.add(card(place, F3(1e38, 0, 0), F3(0, 1e38, 0)), isLit: false) }
        let heights = ParticleHeights3D()
        heights.rebuild(scene: Scene3DModel(), center: .zero, cell: 0.5)
        for place in [Float.infinity, -.infinity, .nan, 1e30, -1e30] { XCTAssertEqual(heights.height(place, place), 0) }
        let far = try Stage(scene("""
        Group { Group { Group { Mesh(.plane).size([900000, 1, 900000]).position([0, 0, 5]) }.scale(900000) }.scale(900000) }.scale(900000)
        Group { Group { Particles3D(count: 50, life: 60, collide: true, splash: true, velocity: [0, -5, 0]) }.position([900000, 900000, 900000]).scale(900000) }.scale(900000)
        \(still)
        """))
        far.driver.advance(1)
        XCTAssertTrue(far.draw())
        XCTAssertGreaterThan(far.painted, 100)
    }

    func testTheSameTimeDrawsTheSamePictureAndReleaseGivesItsBuffersBack() throws {
        let source = scene("Particles3D(count: 400, area: 4, life: 60, size: 0.3, color: \"#ff8800\")")
        let a = try Stage(source), b = try Stage(source)
        XCTAssertTrue(a.driver.draw(width: 400, height: 400))
        XCTAssertTrue(b.driver.draw(width: 400, height: 400))
        XCTAssertEqual(a.driver.pixels, b.driver.pixels)
        XCTAssertGreaterThan(a.driver.bufferBytes, 400 * 400 * 4)
        a.driver.release()
        XCTAssertFalse(a.driver.keepsParticles)
        XCTAssertLessThan(a.driver.bufferBytes, 1000)
        XCTAssertTrue(a.driver.draw(width: 400, height: 400))
        XCTAssertEqual(a.driver.pixels, b.driver.pixels)
    }

    func testAGustEasesInAndMovesTheParticlesAlongTheWind() throws {
        var phases = ScenePhases3D()
        phases.advance(to: 1, windFactor: 1, gust: 1) { _ in .zero }
        phases.advance(to: 1.1, windFactor: 1, gust: 2.5) { _ in .zero }
        XCTAssertEqual(phases.gust, 1 + 1.5 * (1 - exp(-0.1 / 0.6)), accuracy: 1e-9)
        for step in 1...60 { phases.advance(to: 1.1 + Double(step) / 10, windFactor: 1, gust: 2.5) { _ in .zero } }
        XCTAssertEqual(phases.gust, 2.5, accuracy: 0.001)
        let stage = try Stage(scene(still, ", gust: 2.5, fields: [.wind(vector: [3, 0, 0])]"))
        stage.draw()
        XCTAssertEqual(stage.driver.scene.gust, 2.5)
        XCTAssertEqual(stage.driver.scene.sceneWindVelocity, stage.driver.scene.wind)
        XCTAssertGreaterThan(stage.driver.scene.wind.x, 0)
    }

    func testInkFollowsTheCoverageAndItsMips() throws {
        var half = [UInt8](repeating: 0, count: SceneGlyph3D.width * SceneGlyph3D.height)
        for y in 0..<SceneGlyph3D.height { for x in 0..<SceneGlyph3D.width / 2 { half[y * SceneGlyph3D.width + x] = 255 } }
        let glyph = try XCTUnwrap(SceneGlyph3D(coverage: half)), fine = SIMD2<Float>(0.001, 0), low = SIMD2<Float>(0, 0.001)
        XCTAssertEqual(glyph.ink(SIMD2(0.25, 0.5), across: fine, down: low), 1)
        XCTAssertEqual(glyph.ink(SIMD2(0.75, 0.5), across: fine, down: low), 0)
        XCTAssertEqual(glyph.ink(SIMD2(0.5, 0.5), across: SIMD2(4, 0), down: SIMD2(0, 4)), 160 / 255 * 1.25, accuracy: 0.001)
        XCTAssertNil(SceneGlyph3D(coverage: [1, 2, 3]))
    }
}
