import AppKit
import Metal
import XCTest
@testable import Loom3D
import LoomCompiler
@testable import LoomCore
import LoomUI

final class ParticlePictureProbe: XCTestCase {
    func testPictures() throws {
        guard let folder = ProcessInfo.processInfo.environment["PROBE_DIR"] else { throw XCTSkip("no folder") }
        Loom3D.install()
        let docs = URL(fileURLWithPath: folder).appendingPathComponent("docs"), out = URL(fileURLWithPath: folder).appendingPathComponent("mac")
        for name in ["rain", "snow", "rain-none", "snow-none"] {
            let source = try String(contentsOf: docs.appendingPathComponent(name + ".loom"), encoding: .utf8)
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
            print("PROBE", name, renderer.metal.device.name, "metal time", plugin.scene.time, "cpu time", driver.scene.time, "differ >0:", worst.count { $0 > 0 }, ">8:", worst.count { $0 > 8 }, ">32:", worst.count { $0 > 32 })
        }
    }
}
