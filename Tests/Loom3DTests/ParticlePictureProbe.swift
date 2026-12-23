import AppKit
import Metal
import XCTest
@testable import Loom3D
import LoomCompiler
@testable import LoomCore
import LoomUI

final class ParticlePictureProbe: XCTestCase {
    func testPictures() throws {
        Loom3D.install()
        let docs = [
            "rain": #"""
            import weather from "loom:weather"
            Scene3D(camera: .perspective(fov: 45, position: [0, 3, 8], target: [0, 1, 0]), background: "#1b2333", fog: [10, 30], paused: true) {
                Light(.ambient, intensity: 0.5)
                Light(.directional, intensity: 0.8, direction: [-0.3, -1, -0.4])
                Mesh(.plane).size([60, 1, 60]).color("#3d4a5c")
                Mesh(.box).size([1.6, 1.6, 1.6]).position([-1.2, 0.8, 0]).color("#e5484d")
                Mesh(.sphere).size(1.6).position([1.4, 0.8, 0.6]).color("#ffb224")
                weather.Rain(intensity: 0.7)
            }.frame(width: 480, height: 320)
            """#,
            "snow": #"""
            import weather from "loom:weather"
            Scene3D(camera: .perspective(fov: 45, position: [0, 3, 8], target: [0, 1, 0]), background: "#2a3a55", paused: true) {
                Light(.ambient, intensity: 0.5)
                Light(.directional, intensity: 0.5, direction: [-0.3, -1, -0.4])
                Mesh(.plane).size([60, 1, 60]).color("#7f8ea6")
                Mesh(.sphere).size([2, 3, 2]).position([-1.4, 1.5, 0]).color("#2f7d4f")
                Mesh(.box).size([1.6, 2.4, 1.6]).position([1.6, 1.2, -1]).color("#2f7d4f")
                weather.Snow()
                weather.Fireflies(at: [0, 0.8, 2])
            }.frame(width: 480, height: 320)
            """#,
            "rain-none": #"""
            import weather from "loom:weather"
            Scene3D(camera: .perspective(fov: 45, position: [0, 3, 8], target: [0, 1, 0]), background: "#1b2333", fog: [10, 30], paused: true) {
                Light(.ambient, intensity: 0.5)
                Light(.directional, intensity: 0.8, direction: [-0.3, -1, -0.4])
                Mesh(.plane).size([60, 1, 60]).color("#3d4a5c")
                Mesh(.box).size([1.6, 1.6, 1.6]).position([-1.2, 0.8, 0]).color("#e5484d")
                Mesh(.sphere).size(1.6).position([1.4, 0.8, 0.6]).color("#ffb224")
            }.frame(width: 480, height: 320)
            """#,
            "snow-none": #"""
            import weather from "loom:weather"
            Scene3D(camera: .perspective(fov: 45, position: [0, 3, 8], target: [0, 1, 0]), background: "#2a3a55", paused: true) {
                Light(.ambient, intensity: 0.5)
                Light(.directional, intensity: 0.5, direction: [-0.3, -1, -0.4])
                Mesh(.plane).size([60, 1, 60]).color("#7f8ea6")
                Mesh(.sphere).size([2, 3, 2]).position([-1.4, 1.5, 0]).color("#2f7d4f")
                Mesh(.box).size([1.6, 2.4, 1.6]).position([1.6, 1.2, -1]).color("#2f7d4f")
            }.frame(width: 480, height: 320)
            """#,
        ]
        let out = FileManager.default.temporaryDirectory
        for name in ["rain", "snow", "rain-none", "snow-none"] {
            let source = try XCTUnwrap(docs[name])
            let view = LoomView(document: try LoomCompiler.compile(source), frame: NSRect(x: 0, y: 0, width: 480, height: 320), trust: .app)
            view.startSources()
            view.updateNow()
            let plugin = try XCTUnwrap(view.plugin(LoomScenePlugin.self)), renderer = try XCTUnwrap(plugin.renderer)
            _ = renderer.metal.glyphResources(wait: true)
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 960, height: 640, mipmapped: false)
            d.usage = [.renderTarget, .shaderRead]
            d.storageMode = .shared
            let target = try XCTUnwrap(renderer.metal.device.makeTexture(descriptor: d))
            for _ in 0..<2 {
                plugin.render(dt: 0, snapshot: target)
                renderer.waitIdle()
            }
            var metal = [UInt8](repeating: 0, count: 960 * 640 * 4)
            target.getBytes(&metal, bytesPerRow: 960 * 4, from: MTLRegionMake2D(0, 0, 960, 640), mipmapLevel: 0)
            var element: Element?
            if view.runtime.root.kind == .scene3D { element = view.runtime.root }
            view.runtime.root.forEachDescendant { if $0.kind == .scene3D { element = $0 } }
            let driver = SceneDriver3D(trust: .app)
            driver.glyph = { GlyphAtlas3D.draw([$0.value]).flatMap { SceneGlyph3D(coverage: $0[0]) } }
            driver.sync(try XCTUnwrap(element))
            XCTAssertTrue(driver.draw(width: 960, height: 640))
            var cpu = driver.pixels
            for i in stride(from: 0, to: cpu.count, by: 4) { cpu.swapAt(i, i + 2) }
            Ascii3DTests.writePNG(metal, width: 960, height: 640, to: out.appendingPathComponent(name + "-metal.png"))
            Ascii3DTests.writePNG(cpu, width: 960, height: 640, to: out.appendingPathComponent(name + "-cpu.png"))
            let worst = (0..<960 * 640).map { p in (0..<3).map { abs(Int(metal[p * 4 + $0]) - Int(cpu[p * 4 + $0])) }.max()! }
            print("PROBE", name, renderer.metal.device.name, "metal time", plugin.scene.time, "cpu time", driver.scene.time, "differ >0:", worst.count { $0 > 0 }, ">8:", worst.count { $0 > 8 }, ">16:", worst.count { $0 > 16 }, ">32:", worst.count { $0 > 32 })
            for kind in ["metal", "cpu"] {
                let text = try Data(contentsOf: out.appendingPathComponent(name + "-" + kind + ".png")).base64EncodedString()
                var at = text.startIndex, line = 0
                while at < text.endIndex {
                    let end = text.index(at, offsetBy: 4000, limitedBy: text.endIndex) ?? text.endIndex
                    print("PICTURE", name + "-" + kind, line, text[at..<end])
                    (at, line) = (end, line + 1)
                }
            }
        }
    }
}
