@testable import Loom3D
import LoomCompiler
@testable import LoomCore
import LoomSIMD
import XCTest

final class SceneSprites3DTests: XCTestCase {
    private static let block = SceneGlyph3D(coverage: [UInt8](repeating: 255, count: SceneGlyph3D.width * SceneGlyph3D.height))

    private final class Stage {
        let runtime: LoomRuntime
        let driver: SceneDriver3D
        var picture: ScenePictureState3D?
        var asked: [String] = []
        private var container: Element?

        init(_ source: String, trust: LoomTrust = .app, picture: ScenePictureState3D? = nil) throws {
            runtime = LoomRuntime(document: try LoomCompiler.compile(source), trust: trust)
            driver = SceneDriver3D(trust: trust)
            self.picture = picture
            driver.glyphs = { _ in SceneSprites3DTests.block }
            driver.pictures = { [unowned self] name, _ in
                asked.append(name)
                return self.picture ?? .missing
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

        @discardableResult
        func draw() -> Bool { driver.draw(width: 100, height: 100) }

        func run(_ seconds: Double) {
            for _ in 0..<Int((seconds * 60).rounded()) { driver.advance(1 / 60) }
        }

        func pixel(_ x: Int, _ y: Int) -> SIMD4<UInt8> {
            let at = (y * driver.width + x) * 4
            return SIMD4(driver.pixels[at], driver.pixels[at + 1], driver.pixels[at + 2], driver.pixels[at + 3])
        }

        func painted(_ background: SIMD4<UInt8>) -> Int {
            (0..<100 * 100).count { pixel($0 % 100, $0 / 100) != background }
        }
    }

    private let blue = SIMD4<UInt8>(0, 0, 255, 255), black = SIMD4<UInt8>(0, 0, 0, 255)

    private func scene(_ nodes: String, _ arguments: String = "", background: String = "#000000", states: String = "") -> String {
        states + "\nScene3D(camera: .ortho(size: 4, position: [0, 0, 10], target: [0, 0, 0]), background: \"\(background)\"\(arguments)) { \(nodes) }.frame(width: 100, height: 100)"
    }

    private func picture(_ color: SIMD4<UInt8>, side: Int = 4, id: UInt32 = 1) -> ScenePictureState3D {
        .ready(ScenePicture3D(id: id, width: side, height: side, premultipliedBGRA: (0..<side * side).flatMap { _ in [color.z, color.y, color.x, color.w] })!)
    }

    private let still = "Particles3D(count: 1, area: 0.1, life: 60, size: 1, lit: false, color: \"#ff0000\", glyphs: \"o\")"

    private func star(_ more: String = "", color: String = "#ffffff") -> String {
        "Emitter3D(image: \"star\", rate: 1, life: 30, velocity: 0, size: 0.5, warmUp: 1.5, color: \"\(color)\"\(more))"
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

    func testNearerObjectsHideParticlesAndFartherOnesDoNot() throws {
        for (depth, shows) in [(2.0, false), (-2.0, true)] {
            let stage = try Stage(scene(still + "; Mesh(.box).size([4, 4, 0.1]).position([0, 0, \(depth)]).material(.unlit(\"#0000ff\"))"))
            stage.draw()
            XCTAssertEqual(stage.pixel(50, 50) != blue, shows)
            let sparks = try Stage(scene(star() + "; Mesh(.box).size([4, 4, 0.1]).position([0, 0, \(depth)]).material(.unlit(\"#0000ff\"))"), picture: picture(SIMD4(255, 0, 0, 255)))
            sparks.draw()
            XCTAssertEqual(sparks.pixel(50, 50), shows ? SIMD4(255, 0, 0, 255) : blue)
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

    func testAnEmitterBlendsItsPictureOverTheScene() throws {
        let half = picture(SIMD4(128, 0, 0, 128))
        let over = try Stage(scene(star(), background: "#0000ff"), picture: half)
        XCTAssertTrue(over.draw())
        XCTAssertEqual(over.pixel(50, 50), SIMD4(128, 0, 127, 255))
        XCTAssertEqual(over.pixel(30, 50), blue)
        XCTAssertEqual(over.pixel(39, 50), SIMD4(128, 0, 127, 255))
        XCTAssertEqual(over.pixel(35, 50), blue)
        let added = try Stage(scene(star(", blend: \"additive\""), background: "#0000ff"), picture: half)
        added.draw()
        XCTAssertEqual(added.pixel(50, 50), SIMD4(128, 0, 255, 255))
    }

    func testTintsIntensityAndOpacityAreAppliedInLinearLight() throws {
        let white = picture(SIMD4(255, 255, 255, 255))
        func center(_ more: String, _ color: String, _ arguments: String = "") throws -> SIMD4<UInt8> {
            let stage = try Stage(scene(star(more, color: color), arguments), picture: white)
            stage.draw()
            return stage.pixel(50, 50)
        }
        XCTAssertEqual(try center("", "#804020"), SIMD4(128, 64, 32, 255))
        let brighter = try center(", intensity: 2", "#804020")
        for (channel, byte) in [(0, 128.0), (1, 64), (2, 32)] {
            let light = pow((byte / 255 + 0.055) / 1.055, 2.4) * 2
            XCTAssertEqual(Double(brighter[channel]), (1.055 * pow(light, 1 / 2.4) - 0.055) * 255, accuracy: 1)
        }
        XCTAssertEqual(Int(try center(", opacityCurve: [[0, 0.5], [1, 0.5]]", "#ffffff").x), 128, accuracy: 1)
        XCTAssertEqual(Int(try center(", opacityCurve: [[0, 0.5], [1, 0.5]]", "#ffffff", ", linear: true").x), 188, accuracy: 1)
    }

    func testAPictureSheetShowsTheCellOfTheTime() throws {
        var pixels: [UInt8] = []
        for _ in 0..<8 { for x in 0..<16 { pixels += x < 8 ? [0, 0, 255, 255] : [0, 255, 0, 255] } }
        let sheet = ScenePictureState3D.ready(try XCTUnwrap(ScenePicture3D(id: 1, width: 16, height: 8, premultipliedBGRA: pixels)))
        let stage = try Stage(scene(star(", frames: [2, 1], fps: 1")), picture: sheet)
        stage.draw()
        XCTAssertEqual(stage.pixel(50, 50).x, stage.pixel(50, 50).y)
        stage.run(0.5)
        stage.draw()
        XCTAssertEqual(stage.pixel(50, 50), SIMD4(0, 255, 0, 255))
    }

    func testParticlesWantTheClockOnlyWhileTheyCanMove() throws {
        let stage = try Stage(scene("Particles3D(count: amount)", ", paused: held", states: "state amount = 5\nstate held = false"))
        XCTAssertTrue(stage.draw())
        XCTAssertTrue(stage.driver.wantsClock)
        stage.driver.advance(1 / 60)
        XCTAssertTrue(stage.draw())
        stage.runtime.set("held", .bool(true))
        stage.sync()
        XCTAssertFalse(stage.driver.wantsClock)
        stage.draw()
        XCTAssertFalse(stage.draw())
        stage.runtime.set("held", .bool(false))
        stage.runtime.set("amount", .int(0))
        stage.sync()
        stage.draw()
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertFalse(stage.draw())
    }

    func testAnEmitterRestsWhenItsLastParticleIsGone() throws {
        let source = scene("Emitter3D(image: \"star\", rate: births, life: 0.5, velocity: 0, size: 0.5)", states: "state births = 20")
        let stage = try Stage(source, picture: picture(SIMD4(255, 0, 0, 255)))
        stage.draw()
        XCTAssertTrue(stage.driver.wantsClock)
        stage.run(0.3)
        stage.draw()
        XCTAssertEqual(stage.pixel(50, 50), SIMD4(255, 0, 0, 255))
        stage.runtime.set("births", .int(0))
        stage.sync()
        XCTAssertTrue(stage.driver.wantsClock)
        var frames = 0
        while stage.driver.wantsClock, frames < 100 {
            stage.driver.advance(1 / 60)
            XCTAssertTrue(stage.draw())
            frames += 1
        }
        XCTAssertEqual(frames, 30, accuracy: 3)
        XCTAssertEqual(stage.pixel(50, 50), black)
        XCTAssertFalse(stage.draw())
    }

    func testPausedEmittersShowTheirWarmCloudOnce() throws {
        let stage = try Stage(scene(star(), ", paused: true"), picture: picture(SIMD4(255, 0, 0, 255)))
        XCTAssertTrue(stage.draw())
        XCTAssertEqual(stage.pixel(50, 50), SIMD4(255, 0, 0, 255))
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertFalse(stage.draw())
    }

    func testAPictureThatArrivesLateIsDrawnAndAMissingOneRests() throws {
        let late = try Stage(scene(star(), ", paused: true"), picture: .loading)
        late.draw()
        XCTAssertEqual(late.pixel(50, 50), black)
        XCTAssertFalse(late.draw())
        late.picture = picture(SIMD4(255, 0, 0, 255))
        XCTAssertTrue(late.draw())
        XCTAssertEqual(late.pixel(50, 50), SIMD4(255, 0, 0, 255))
        XCTAssertFalse(late.draw())
        let missing = try Stage(scene(star()))
        missing.draw()
        XCTAssertFalse(missing.driver.wantsClock)
        XCTAssertEqual(missing.painted(black), 0)
    }

    func testOnlyAppDocumentsAskForPictures() throws {
        for trust in [LoomTrust.untrusted, .user] {
            let stage = try Stage(scene(star()), trust: trust, picture: picture(SIMD4(255, 0, 0, 255)))
            stage.draw()
            XCTAssertEqual(stage.asked, [])
            XCTAssertEqual(stage.painted(black), 0)
            XCTAssertFalse(stage.driver.wantsClock)
        }
    }

    func testTheTrustLevelBoundsTheParticlesDrawn() throws {
        let nodes = "for i in range(60) { Particles3D(count: 500, life: 60, size: 0.01, area: 1).position([0, 0, 0 - i * 0.1]) }"
        for (trust, limit) in [(LoomTrust.untrusted, 3000), (.user, 8000), (.app, 20000)] {
            let stage = try Stage(scene(nodes), trust: trust)
            stage.sync()
            stage.driver.scene.update()
            let scene = stage.driver.scene
            var view = SceneView3D(), ranks = ParticleRanks3D(), systems = 0, total = 0
            view.eye = F3(0, 0, 10)
            view.viewProj = M3D.ortho(halfWidth: 2, halfHeight: 2, near: 0.1, far: 100) * M3D.lookAt(eye: view.eye, target: .zero)
            ranks.rank(scene, camera: view.eye, planes: M3D.frustumPlanes(view.viewProj))
            ranks.forEachSystem(in: scene, heights: nil) { _, _, _, count in (systems, total) = (systems + 1, total + count) }
            XCTAssertEqual(ranks.draws.count, 48)
            XCTAssertEqual(total, limit)
            XCTAssertEqual(systems, limit / 500)
            XCTAssertEqual(ranks.draws.map(\.rank), ranks.draws.map(\.rank).sorted())
        }
    }

    func testHugeParticlesStopAtTheOverdrawLimit() throws {
        let sprites = RasterSprites3D(), image = sprites.add(glyph: try XCTUnwrap(Self.block))
        sprites.begin(viewProj: M3D.ortho(halfWidth: 1, halfHeight: 1, near: 0, far: 10), width: 2048, height: 2048, linear: false)
        let card = ParticleCard3D(centre: F3(0, 0, -5), across: F3(9, 0, 0), along: F3(0, 9, 0), color: F3(1, 1, 1), code: 42, isNarrow: false)
        for _ in 0..<100 { sprites.add(card, glyph: image, lit: false) }
        XCTAssertEqual(sprites.sprites.count, RasterSprites3D.maxOverdraw)
    }

    func testASceneWithoutParticlesKeepsNoSpritesAndALinearOneDrawsNoGlyphs() throws {
        let plain = try Stage(scene("Mesh(.box)"))
        plain.draw()
        XCTAssertNil(plain.driver.sprites)
        XCTAssertEqual(plain.asked, [])
        let linear = try Stage(scene(still, ", linear: true"))
        linear.draw()
        XCTAssertEqual(linear.painted(black), 0)
        XCTAssertFalse(linear.driver.wantsClock)
        let gone = try Stage(scene("if shown { \(still) }", states: "state shown = true"))
        gone.draw()
        XCTAssertNotNil(gone.driver.sprites)
        gone.runtime.set("shown", .bool(false))
        gone.sync()
        gone.draw()
        XCTAssertNil(gone.driver.sprites)
        XCTAssertEqual(gone.painted(black), 0)
        XCTAssertFalse(gone.driver.wantsClock)
    }

    func testAParticleCrossingTheNearPlaneIsCutThere() throws {
        let sprites = RasterSprites3D(), image = sprites.add(glyph: try XCTUnwrap(Self.block))
        let camera = M3D.perspective(fovY: .pi / 3, aspect: 1, near: 1, far: 100)
        sprites.begin(viewProj: camera, width: 100, height: 100, linear: false)
        let flat = ParticleCard3D(centre: F3(0, -0.2, 0), across: F3(1, 0, 0), along: F3(0, 0, -20), color: F3(1, 1, 1), code: 42, isNarrow: false)
        sprites.add(flat, glyph: image, lit: false)
        let sprite = try XCTUnwrap(sprites.sprites.first)
        XCTAssertGreaterThan(sprite.minY, 49)
        XCTAssertLessThan(sprite.maxY, 70)
        let behind = ParticleCard3D(centre: F3(0, 0, 5), across: F3(1, 0, 0), along: F3(0, 1, 0), color: F3(1, 1, 1), code: 42, isNarrow: false)
        sprites.add(behind, glyph: image, lit: false)
        XCTAssertEqual(sprites.sprites.count, 1)
    }

    func testTheSameTimeDrawsTheSamePictureAndReleaseGivesItsBuffersBack() throws {
        let source = scene("Particles3D(count: 400, area: 4, life: 60, size: 0.3, color: \"#ff8800\"); " + star(", area: [3, 3, 3], blend: \"additive\"", color: "#3060ff"))
        let a = try Stage(source, picture: picture(SIMD4(200, 200, 200, 200))), b = try Stage(source, picture: picture(SIMD4(200, 200, 200, 200)))
        XCTAssertTrue(a.driver.draw(width: 400, height: 400))
        XCTAssertTrue(b.driver.draw(width: 400, height: 400))
        XCTAssertEqual(a.driver.pixels, b.driver.pixels)
        XCTAssertGreaterThan(a.driver.bufferBytes, 400 * 400 * 4)
        a.driver.release()
        XCTAssertLessThan(a.driver.bufferBytes, 1000)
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
