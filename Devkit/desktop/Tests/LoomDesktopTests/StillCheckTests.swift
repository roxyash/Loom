#if os(Linux) || os(Windows)
@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
import XCTest

final class StillCheckTests: XCTestCase {
    private let rest = Array(repeating: ["--wait", "0.1"], count: 5).flatMap { $0 }

    private let grid = """
    VStack(spacing: 4) {
        HStack(spacing: 4) {
            ZStack { Circle().gradient(colors: ["#ff0000", "#0000ff"], angle: 90).frame(width: 30, height: 30); Text("Ag") }.frame(width: 40, height: 40).background(.surface).cornerRadius(8).clip()
            ZStack { Image("photo").frame(width: 30, height: 30); Text("12").color(.accent) }.frame(width: 40, height: 40).border(.accent, 2)
        }
        HStack(spacing: 4) {
            ZStack { Rect().fill("#00ff00").frame(width: 12, height: 12) }.frame(width: 40, height: 40)
            ZStack { Image("sticker").frame(width: 20, height: 20) }.frame(width: 40, height: 40)
        }
    }
    """

    private func run(_ name: String, _ source: String, _ steps: [String], file: StaticString = #filePath, line: UInt = #line, _ act: @escaping (Screen, Int) -> Void = { _, _ in }) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let page = folder.appendingPathComponent("page.loom"), shot = folder.appendingPathComponent("shot.png")
        try source.write(to: page, atomically: true, encoding: .utf8)
        let options = try Options([page.path, "--size", "240x200", "--scale", "1", "--shot", shot.path] + rest + steps + rest)
        let screen = try Screen(options), photo = loom_image_create()
        let pixel: [UInt8] = [255, 0, 0, 255]
        _ = loom_image_show(photo, 1, 1, pixel, pixel.count)
        var frames = 0
        screen.images.host = { [unowned screen] name, _ in
            guard name == "sticker" else { return name == "photo" ? HostPicture(id: photo) : nil }
            frames += 1
            act(screen, frames)
            return HostPicture(id: photo, next: 1.0 / 60)
        }
        let before = (loom_stage_checked(false), loom_stage_checked(true))
        XCTAssertTrue(try Desktop.run(screen, options), file: file, line: line)
        let parts = loom_stage_checked(false) - before.0, wrong = loom_stage_checked(true) - before.1
        print("still scene \(name): \(frames) frames, \(parts) parts, \(wrong) wrong")
        XCTAssertGreaterThan(parts, 0, name, file: file, line: line)
        XCTAssertEqual(wrong, 0, name, file: file, line: line)
    }

    func testPhysicsBesideAndAroundPartsThatRest() throws {
        let world = """
        Physics(gravity: [0, 900]) {
            VStack(spacing: 0) { Rect().fill("#ff00ff").frame(width: 20, height: 20).body(.breakable, breakImpulse: 0.005).id("a") }.frame(width: 40, height: 40)
            ZStack { Text("b") }.frame(width: 30, height: 20).background(.accent).offset(x: 60, y: 0).body(.dynamic, restitution: 0.5).id("b")
        }.frame(width: 120, height: 100).id("world")
        """
        try run("physics beside", "HStack { \(grid); \(world) }", ["--wait", "1.5"])
        try run("physics reset", "import p2d\nHStack { \(grid.replacingOccurrences(of: "Rect().fill(\"#00ff00\")", with: "Rect().fill(\"#00ff00\").id(\"flip\").onTap { p2d.reset() }")); \(world) }", ["--wait", "1", "--tap", "flip", "--wait", "1"])
        try run("physics paused", "state still = true\nHStack { \(grid.replacingOccurrences(of: "Rect().fill(\"#00ff00\")", with: "Rect().fill(\"#00ff00\").id(\"flip\").onTap { still = false }")); \(world.replacingOccurrences(of: "[0, 900]", with: "[0, 900], paused: still")) }", ["--tap", "flip", "--wait", "1"])
    }

    func testASceneBesidePartsThatRest() throws {
        let scene = "Scene3D(camera: .ortho(size: 4, position: [0, 0, 10], target: [0, 0, 0])) { Light(.ambient, intensity: 1); Mesh(.box).color(on ? \"#00ff00\" : \"#ff0000\").id(\"m\") }.frame(width: 80, height: 80)"
        let flip = grid.replacingOccurrences(of: "Rect().fill(\"#00ff00\")", with: "Rect().fill(\"#00ff00\").id(\"flip\").onTap { on = true }")
        try run("scene beside", "state on = false\nHStack { \(flip); \(scene) }", ["--tap", "flip"])
        try run("scene inside", "state on = false\nHStack { \(flip); VStack { ZStack { \(scene) }; Text(\"below\") } }", ["--tap", "flip"])
    }

    func testAMenuOverPartsThatRest() throws {
        let menu = grid + ".onMenu { ui.menu(\"picked\", [\"One\", \"Two\"]) }"
        try run("menu", "import ui\non picked(id) { emit(\"pick\", id) }\nZStack { \(menu) }.frame(width: 240, height: 200)", ["--menu", "100,70"])
        try run("menu closed", "import ui\non picked(id) { emit(\"pick\", id) }\nZStack { \(menu) }.frame(width: 240, height: 200)", ["--menu", "100,70"] + rest + ["--key", "escape"])
    }

    func testAnAnimationThatStartsAfterRest() throws {
        for (name, change) in [("scale", ".scale(on ? 0.5 : 1)"), ("size", ".frame(width: on ? 60 : 40, height: 40)"), ("opacity", ".opacity(on ? 0.3 : 1)"), ("offset", ".offset(x: on ? 12 : 0)"), ("color", ".background(on ? \"#00ff00\" : \"#0000ff\")"), ("corner", ".background(.accent).cornerRadius(on ? 20 : 2)"), ("blur", ".blur(on ? 4 : 0)"), ("rotation", ".rotation(on ? 45 : 0)")] {
            for motion in [".animation(duration: 0.3)", ".animation(duration: 0.3, curve: \"linear\")", ""] {
                let part = "ZStack { Image(\"photo\").frame(width: 20, height: 20); Text(\"Ag\") }.frame(width: 40, height: 40)\(change)\(motion).id(\"flip\").onTap { on = !on }"
                try run("\(name) \(motion)", "state on = false\nHStack { \(grid); VStack { \(part); Text(\"under\") } }", ["--tap", "flip"] + rest + ["--tap", "flip"])
            }
        }
    }

    func testAPictureThatIsStretchedByAnAnimation() throws {
        try run("stretched picture", """
        state on = false
        HStack { \(grid); VStack { Image("photo").frame(width: on ? 90 : 30, height: on ? 90 : 30).animation(duration: 0.4).id("flip").onTap { on = !on }; Text("under") } }
        """, ["--tap", "flip"] + rest + ["--tap", "flip"])
    }

    func testReducedMotion() throws {
        let source = "state on = false\nHStack { \(grid); ZStack { Text(\"Ag\") }.frame(width: 40, height: 40).background(.accent).scale(on ? 0.5 : 1).animation(duration: 0.3).id(\"flip\").onTap { on = !on } }"
        LoomStandardLibrary.reduceMotionOverride = true
        defer { LoomStandardLibrary.reduceMotionOverride = nil }
        try run("reduced motion", source, ["--tap", "flip"] + rest + ["--tap", "flip"])
        try run("reduced motion later", source, ["--tap", "flip"]) { _, frame in
            if frame == 6 { LoomStandardLibrary.reduceMotionOverride = false }
        }
    }

    func testThemeSelectionHoverAndScroll() throws {
        try run("theme", grid, []) { screen, frame in
            if frame == 12 { DispatchQueue.main.async { screen.repaint(dark: true) } }
            if frame == 20 { DispatchQueue.main.async { screen.repaint(dark: false) } }
        }
        try run("selection", "HStack { \(grid); ZStack { Text(\"some words\").selectable() }.frame(width: 90, height: 40) }", ["--select", "150,100,150,100,2"])
        try run("hover", "HStack { \(grid); ZStack { Text(\"over\") }.frame(width: 90, height: 60).hoverColor(\"#00ff00\").onTap {} }", ["--hover", "170,100"] + rest + ["--hover", "5,5"])
        let rows = (0..<12).map { "ZStack { Text(\"row \($0)\") }.frame(width: 90, height: 24).background(.surface).cornerRadius(6)" }.joined(separator: "; ")
        try run("scroll", "HStack { \(grid); ScrollView { VStack { \(rows) } }.frame(width: 90, height: 120) }", ["--scroll", "170,100,0,-30"] + rest + ["--scroll", "170,100,0,12"])
    }

    func testShadowsThatReachOutsideTheirViews() throws {
        let glow = ".background(\"#ffffff\").shadow(color: \"#ff0000\", radius: 24, y: 0, opacity: 1)"
        for (left, right) in [(glow, ""), ("", glow), (glow, glow)] {
            let still = "ZStack { Image(\"photo\").frame(width: 20, height: 20) }.frame(width: 40, height: 40)\(left)"
            let other = "ZStack { Rect().fill(on ? \"#00ff00\" : \"#0000ff\").frame(width: on ? 30 : 10, height: 10) }.frame(width: 40, height: 40)\(right).id(\"flip\").onTap { on = !on }"
            try run("shadow \(left.count) \(right.count)", "state on = false\nHStack(spacing: 4) { \(still); \(other); \(still); \(grid) }", ["--tap", "flip"] + rest + ["--tap", "flip"])
            try run("shadow under \(left.count) \(right.count)", "state on = false\nHStack { \(grid); ZStack { \(other); \(still) } }", ["--tap", "flip"])
        }
    }

    func testBarsAboveGroupsAndFades() throws {
        for (name, over) in [("fade", ".opacity(0.5)"), ("blend", ".blend(\"multiply\")"), ("blur", ".blur(3)"), ("mask", ".mask(\"shimmer\")"), ("glass", ".glass()"), ("shadow", ".shadow(radius: 6)"), ("turn", ".rotation(20)")] {
            try run("over \(name)", "ZStack { \(grid); ZStack { Text(\"bar\") }.frame(width: 120, height: 30).background(.accent)\(over) }", [])
            try run("inside \(name)", "ZStack { \(grid)\(over); \(grid) }", [])
        }
    }
}
#endif
