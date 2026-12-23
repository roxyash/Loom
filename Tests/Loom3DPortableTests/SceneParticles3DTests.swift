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

    private func placed(_ x: Float, _ y: Float) throws -> String {
        let system = ParticlesSpec3D(.record(LoomRecord(["count": .int(1), "area": .double(0.1), "life": .int(60)])))
        let flight = ParticleFlight3D(ParticlesGPU(system, count: 1, centre: .zero, windVelocity: .zero, heights: nil), heights: nil, time: 0, eye: F3(0, 0, 10), right: F3(1, 0, 0), up: F3(0, 1, 0))
        var card: ParticleCard3D?
        flight.forEachCard(0) { card = $0 }
        let centre = try XCTUnwrap(card?.centre)
        return still + ".position([\(x - centre.x), \(y - centre.y), 0])"
    }

    func testAParticleIsDrawnAtItsPlaceInItsSizeAndColor() throws {
        let stage = try Stage(scene(try placed(0.5, 0.5)))
        XCTAssertTrue(stage.draw())
        for x in [50, 62, 74] {
            for y in [25, 37, 49] {
                let pixel = stage.pixel(x, y), up = (49.5 - Float(y)) / 25
                XCTAssertEqual(Float(pixel.x), min(255, 255 * (0.7 + 0.4 * up)), accuracy: 2, "\(x) \(y)")
                XCTAssertEqual([pixel.y, pixel.z, pixel.w], [0, 0, 255])
            }
        }
        for (x, y) in [(49, 37), (75, 37), (62, 24), (62, 50)] { XCTAssertEqual(stage.pixel(x, y), black, "\(x) \(y)") }
    }

    func testAnEdgeThroughAPixelCoversHalfOfItsSamples() throws {
        let stage = try Stage(scene(try placed(0.52, 0.5)))
        stage.draw()
        XCTAssertEqual(Int(stage.pixel(50, 37).x) * 2, Int(stage.pixel(51, 37).x), accuracy: 2)
        XCTAssertEqual(Int(stage.pixel(75, 37).x) * 2, Int(stage.pixel(74, 37).x), accuracy: 2)
        XCTAssertEqual(stage.pixel(49, 37), black)
        XCTAssertEqual(stage.pixel(76, 37), black)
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

    func testHugeParticlesStopAtTheOverdrawLimit() throws {
        let stage = try Stage(scene("Particles3D(count: 100, area: 0.1, life: 60, size: 5)"))
        stage.driver.scene.update()
        var view = SceneView3D(), frame = RasterFrame3D()
        view.eye = F3(0, 0, 10)
        view.viewProj = M3D.ortho(halfWidth: 1, halfHeight: 1, near: 0.1, far: 100) * M3D.lookAt(eye: view.eye, target: .zero)
        frame.begin(view, width: 2048, height: 2048)
        frame.addCards(SceneParticles3D { _ in Self.block }, stage.driver.scene, view)
        XCTAssertEqual(frame.triangles.count, 31 * 2)
        XCTAssertEqual(frame.vertices.count, 31 * 4)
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

    func testEndlessPlacesAreLeftOut() throws {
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
