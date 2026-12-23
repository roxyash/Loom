#if os(Linux) || os(Windows)
@testable import LoomDesktop
import Foundation
import Loom3D
import LoomCompiler
import LoomCore
import XCTest

final class SceneParticleTests: XCTestCase {
    private let size = CGSize(width: 200, height: 200)

    private func scene(_ nodes: String, _ arguments: String = "") -> String {
        "Scene3D(camera: .ortho(size: 4, position: [0, 0, 10], target: [0, 0, 0]), background: \"#000000\"\(arguments)) { \(nodes) }.frame(width: 200, height: 200)"
    }

    private func open(_ source: String) throws -> Screen {
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.clock.uptime = { 0 }
        return screen
    }

    private func painted(_ screen: Screen) throws -> Int {
        let picture = try XCTUnwrap(screen.scenes?.picture(0))
        return stride(from: 0, to: picture.pixels.count, by: 4).count { picture.pixels[$0] > 40 }
    }

    func testTheGlyphsOfParticlesComeFromTheMonospacedFont() throws {
        func inked(_ glyphs: String) throws -> Int {
            let screen = try open(scene("Particles3D(count: 1, area: 0.1, life: 60, size: 3, lit: false, glyphs: \"\(glyphs)\")"))
            screen.frame(size, scale: 1, time: 0)
            return try painted(screen)
        }
        let dot = try inked("."), star = try inked("*"), full = try inked("#")
        XCTAssertGreaterThan(dot, 50)
        XCTAssertGreaterThan(star, dot * 2)
        XCTAssertGreaterThan(full, star)
        XCTAssertGreaterThan(try inked("●"), dot)
        XCTAssertNil(SceneArt.glyph(" "))
    }

    func testParticlesMoveInTheWindowUntilTheyArePaused() throws {
        let screen = try open("state held = false\n" + scene("Particles3D(count: 40, area: 4, velocity: [0, -2, 0], life: 3, size: 0.4, lit: false)", ", paused: held"))
        screen.frame(size, scale: 1, time: 0)
        let scenes = try XCTUnwrap(screen.scenes), first = scenes.picture(0)?.pixels
        XCTAssertTrue(scenes.isRunning)
        XCTAssertNotNil(screen.clock.next)
        for step in 1...4 { screen.frame(size, scale: 1, time: Double(step) / 30) }
        XCTAssertNotEqual(scenes.picture(0)?.pixels, first)
        screen.runtime.set("held", .bool(true))
        for step in 5...6 { screen.frame(size, scale: 1, time: Double(step) / 30) }
        XCTAssertFalse(scenes.isRunning)
        XCTAssertNil(screen.clock.next)
    }

    func testAnEmitterDrawsThePictureOfTheThemeInTheShot() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let red = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg=="
        try XCTUnwrap(Data(base64Encoded: red)).write(to: folder.appendingPathComponent("spark.png"))
        try Data("{\"spark\": \"spark.png\"}".utf8).write(to: folder.appendingPathComponent("media.json"))
        func shot(_ body: String) throws -> Data {
            let page = folder.appendingPathComponent("page.loom"), file = folder.appendingPathComponent("page.png")
            try Data(body.utf8).write(to: page)
            let options = try Options([page.path, "--media", folder.appendingPathComponent("media.json").path, "--size", "200x200", "--scale", "1", "--wait", "0.05", "--shot", file.path])
            XCTAssertTrue(try Desktop.run(Screen(options), options))
            return try Data(contentsOf: file)
        }
        let emitter = "Emitter3D(image: \"spark\", rate: 1, life: 60, velocity: 0, size: 1, warmUp: 1.5)"
        XCTAssertEqual(try shot(scene(emitter)), try shot(scene("Mesh(.box).size([2, 2, 0.1]).material(.unlit(\"#ff0000\"))")))
        XCTAssertEqual(try shot(scene(emitter.replacingOccurrences(of: "spark", with: "none"))), try shot(scene("")))
    }

    func testTheWeatherModuleDrawsRain() throws {
        let screen = try open("import weather from \"loom:weather\"\n" + scene("Light(.ambient, intensity: 1); weather.Rain(intensity: 0.5)"))
        screen.frame(size, scale: 1, time: 0)
        XCTAssertGreaterThan(try painted(screen), 100)
        XCTAssertGreaterThan(try XCTUnwrap(screen.scenes).bufferBytes, 200 * 200 * 4)
    }
}
#endif
