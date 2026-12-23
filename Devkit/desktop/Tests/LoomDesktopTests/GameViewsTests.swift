#if os(Linux) || os(Windows)
@testable import LoomDesktop
@testable import Loom2D
import LoomCompiler
import LoomCore
import XCTest

final class GameViewsTests: XCTestCase {
    private let size = CGSize(width: 320, height: 240)
    private var time = 0.0

    private static let art = """
    import p2d
    pixels tiles(palette: ["g": "#5bbf4a", "d": "#7a4b2a"], size: [16, 8], data: \"\"\"
    gggggggg dddddddd
    gggggggg dddddddd
    dddddddd dddddddd
    dddddddd dddddddd
    dddddddd dddddddd
    dddddddd dddddddd
    dddddddd dddddddd
    dddddddd dddddddd
    \"\"\")
    pixels heroArt(palette: ["r": "#e53935", "k": "#222222"], size: [32, 8], data: \"\"\"
    ..kkkk.. ..kkkk.. ..kkkk.. ..kkkk..
    ..rrrr.. ..rrrr.. ..rrrr.. ..rrrr..
    .rrrrrr. .rrrrrr. .rrrrrr. rrrrrrrr
    .rrrrrr. .rrrrrr. .rrrrrr. .rrrrrr.
    ..rrrr.. ..rrrr.. ..rrrr.. ..rrrr..
    ..r..r.. .r...r.. ..r.r... ..r..r..
    ..r..r.. r....r.. ..r.r... .r....r.
    .kk..kk. kk...kk. .kk.kk.. kk....kk
    \"\"\")
    spritesheet hero(image: "heroArt", frame: 8, clips: ["idle": ["frames": [0]], "run": ["frames": [1, 2], "fps": 10], "jump": ["frames": [3]], "fall": ["frames": [3]]])
    tilemap level(tileset: "tiles", tile: 8, legend: ["#": 0, "=": 1], collision: ["#": .solid, "=": .oneWay], data: \"\"\"
    ............
    ......===...
    ############
    \"\"\")

    """

    private func open(_ source: String) throws -> Screen {
        time = 0
        let screen = try Screen(document: try LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.clock.uptime = { 0 }
        screen.frame(size, scale: 1, time: 0)
        return screen
    }

    private func run(_ screen: Screen, _ seconds: Double) {
        for _ in 0..<Int((seconds * 60).rounded()) {
            time += 1.0 / 60
            screen.frame(size, scale: 1, time: time)
        }
    }

    private func set(_ screen: Screen, _ name: String, _ value: Value) {
        screen.runtime.set(name, value)
        screen.frame(size, scale: 1, time: time)
    }

    private func center(_ screen: Screen, _ id: String) throws -> CGPoint {
        let e = try XCTUnwrap(screen.element(withId: id))
        return screen.window(e).apply(CGPoint(x: e.frame.width / 2, y: e.frame.height / 2))
    }

    private func click(_ screen: Screen, _ p: CGPoint) {
        screen.down(p, button: 0, clicks: 1, modifiers: 0)
        screen.up(p, button: 0, clicks: 1, modifiers: 0)
        screen.frame(size, scale: 1, time: time)
    }

    func testTheCameraMovesAndZoomsWhatIsDrawnAndHit() throws {
        let screen = try open("""
        import p2d
        state taps = 0
        state zoom = 1
        ZStack(align: .topLeading) {
            Physics(gravity: [0, 0], bounds: false, camera: .fixed(at: [500, 300], zoom: zoom)) {
                Rect().frame(width: 40, height: 20).offset(x: 480, y: 290).background(.accent).onTap { taps += 1 }.id("door")
                Rect().frame(width: 20, height: 20).offset(x: 540, y: 250).body(.dynamic, drag: true).id("ball")
            }.frame(width: 320, height: 200).offset(x: 0, y: 40).id("world")
        }.frame(width: 320, height: 240)
        """)
        XCTAssertEqual(try center(screen, "door"), CGPoint(x: 160, y: 140))
        XCTAssertEqual(try center(screen, "ball").x, 210, accuracy: 0.001)
        XCTAssertEqual(try center(screen, "ball").y, 100, accuracy: 0.001)
        click(screen, CGPoint(x: 160, y: 140))
        XCTAssertEqual(screen.runtime.value(of: "taps"), .int(1))
        click(screen, CGPoint(x: 185, y: 140))
        XCTAssertEqual(screen.runtime.value(of: "taps"), .int(1))
        set(screen, "zoom", .int(2))
        run(screen, 0.1)
        XCTAssertEqual(try center(screen, "door"), CGPoint(x: 160, y: 140))
        XCTAssertEqual(try center(screen, "ball").x, 260, accuracy: 0.001)
        XCTAssertEqual(try center(screen, "ball").y, 60, accuracy: 0.001)
        click(screen, CGPoint(x: 195, y: 155))
        XCTAssertEqual(screen.runtime.value(of: "taps"), .int(2))
        click(screen, CGPoint(x: 205, y: 155))
        XCTAssertEqual(screen.runtime.value(of: "taps"), .int(2))
        screen.down(CGPoint(x: 260, y: 60), button: 0, clicks: 1, modifiers: 0)
        screen.move(CGPoint(x: 160, y: 60), held: true)
        run(screen, 1)
        XCTAssertEqual(try center(screen, "ball").x, 160, accuracy: 6)
        screen.up(CGPoint(x: 160, y: 60), button: 0, clicks: 1, modifiers: 0)
        XCTAssertNil(screen.gamePictures)
    }

    private func settle(_ screen: Screen) -> Int {
        var frames = 0
        while screen.painter.wake != nil, frames < 200 {
            run(screen, 1.0 / 60)
            frames += 1
        }
        return frames
    }

    private static func field(_ columns: Int, _ rows: Int) -> String {
        "tilemap field(tileset: \"tiles\", tile: 8, legend: [\"#\": 0], data: \"\"\"\n" + Array(repeating: String(repeating: "#", count: columns), count: rows).joined(separator: "\n") + "\n\"\"\")\n"
    }

    func testAPressReachesAZoomedViewOutsideTheFrameOfItsContainer() throws {
        let screen = try open("""
        import p2d
        state taps = 0
        ZStack(align: .topLeading) {
            VStack {
                Physics(gravity: [0, 0], bounds: false, camera: .fixed(at: [40, 30], zoom: 2)) {
                    Rect().frame(width: 30, height: 20).offset(x: 45, y: 20).background(.accent).onTap { taps += 1 }.id("door")
                }.frame(width: 80, height: 60).id("world")
            }
        }.frame(width: 320, height: 240)
        """)
        XCTAssertEqual(try center(screen, "door"), CGPoint(x: 80, y: 30))
        click(screen, CGPoint(x: 100, y: 40))
        XCTAssertEqual(screen.runtime.value(of: "taps"), .int(1))
        click(screen, CGPoint(x: 115, y: 40))
        XCTAssertEqual(screen.runtime.value(of: "taps"), .int(1))
        let door = try XCTUnwrap(screen.element(withId: "door")), world = try XCTUnwrap(screen.element(withId: "world"))
        XCTAssertEqual(Painter.content(world, screen.painter.bodies).apply(CGPoint(x: door.frame.minX + 45, y: door.frame.minY + 20)), Painter.window(door, screen.painter.bodies).apply(.zero))
    }

    func testARestingCameraFollowsTheScaleOfItsWindow() throws {
        let screen = try open("""
        import p2d
        Physics(gravity: [0, 0], bounds: false, camera: .fixed(at: [100.5, 50.5])) {
            Rect().frame(width: 20, height: 20).offset(x: 90, y: 40).id("door")
        }.frame(width: 320, height: 240)
        """)
        XCTAssertEqual(try center(screen, "door").x.truncatingRemainder(dividingBy: 1), 0)
        XCTAssertTrue(screen.clock.frames.isEmpty)
        screen.frame(size, scale: 2, time: time)
        XCTAssertEqual(try center(screen, "door"), CGPoint(x: 159.5, y: 119.5))
        XCTAssertTrue(screen.clock.frames.isEmpty)
    }

    func testPicturesAreKeptWhileTheirViewsAreShownAndGivenBack() throws {
        let screen = try open(Self.art + """
        state shown = true
        state side = false
        ZStack(align: .topLeading) {
            if shown {
                Physics(gravity: [0, 0], bounds: false) {
                    Tilemap("level", scale: 2).id("map")
                    Sprite("hero", clip: "idle", flip: side, scale: 3).offset(x: 20, y: 4).id("hero")
                }.frame(width: 320, height: 240)
            }
        }.frame(width: 320, height: 240)
        """)
        let pictures = try XCTUnwrap(screen.gamePictures)
        XCTAssertEqual(pictures.count, 2)
        XCTAssertEqual(pictures.bytes, (256 * 256 + 24 * 24) * 4)
        XCTAssertTrue(screen.clock.frames.isEmpty)
        XCTAssertNil(screen.clock.next)
        XCTAssertNil(screen.painter.wake)
        run(screen, 0.5)
        XCTAssertEqual(pictures.count, 2)
        for value in [true, false, true] { set(screen, "side", .bool(value)) }
        XCTAssertEqual(pictures.count, 3)
        pictures.spare = 0
        run(screen, 0.1)
        XCTAssertEqual(pictures.count, 2)
        for _ in 0..<2 { screen.frame(size, scale: 2, time: time) }
        XCTAssertEqual(pictures.bytes, (512 * 512 + 48 * 48) * 4)
        XCTAssertNil(screen.painter.wake)
        set(screen, "shown", .bool(false))
        XCTAssertEqual(pictures.count, 0)
        XCTAssertEqual(pictures.bytes, 0)
        XCTAssertTrue(screen.clock.frames.isEmpty)
    }

    func testTilesAreDrawnWhereTheCameraShowsThem() throws {
        let screen = try open(Self.art + """
        state at = 5000
        Physics(gravity: [0, 0], bounds: false, camera: .fixed(at: [at, 12])) {
            Tilemap("level").id("map")
        }.frame(width: 320, height: 240)
        """)
        let pictures = try XCTUnwrap(screen.gamePictures)
        XCTAssertEqual(pictures.count, 0)
        set(screen, "at", .int(48))
        XCTAssertFalse(screen.clock.frames.isEmpty)
        run(screen, 4)
        XCTAssertEqual(pictures.count, 1)
        XCTAssertEqual(try center(screen, "map"), CGPoint(x: 160, y: 120))
        XCTAssertTrue(screen.clock.frames.isEmpty)
        set(screen, "at", .int(5000))
        run(screen, 4)
        XCTAssertEqual(pictures.count, 0)
        XCTAssertTrue(screen.clock.frames.isEmpty)
    }

    func testALargeLevelAppearsInSeveralFramesAndRests() throws {
        let screen = try open(Self.art + Self.field(160, 120) + """
        state seen = 0.25
        Physics(gravity: [0, 0], bounds: false, camera: .fixed(at: [640, 480], zoom: seen)) { Tilemap("field", collide: false) }.frame(width: 320, height: 240)
        """)
        let pictures = try XCTUnwrap(screen.gamePictures)
        XCTAssertGreaterThan(pictures.count, 0)
        XCTAssertLessThan(pictures.count, 80)
        XCTAssertNotNil(screen.painter.wake)
        XCTAssertEqual(settle(screen), 3)
        XCTAssertEqual(pictures.count, 80)
        XCTAssertEqual(pictures.bytes, 80 * 32 * 32 * 4)
        run(screen, 0.5)
        XCTAssertEqual(pictures.count, 80)
        pictures.work = 1
        screen.physicsSimulation?.perform("p2d.setTile", [.double(1), .double(1), .double(2)])
        run(screen, 1.0 / 60)
        XCTAssertEqual(pictures.count, 80)
        XCTAssertNil(screen.painter.wake)
        set(screen, "seen", .double(0.6))
        XCTAssertEqual(pictures.count, 25)
        XCTAssertGreaterThan(settle(screen), 5)
        XCTAssertEqual(pictures.count, 24)
        XCTAssertEqual(pictures.bytes, 24 * 128 * 128 * 4)
    }

    func testPicturesStayWithinTheirLimit() throws {
        let screen = try open(Self.art + Self.field(160, 120) + """
        state at = 160
        Physics(gravity: [0, 0], bounds: false, camera: .fixed(at: [at, 120], smoothing: 0)) { Tilemap("field", collide: false) }.frame(width: 320, height: 240)
        """)
        let pictures = try XCTUnwrap(screen.gamePictures)
        _ = settle(screen)
        XCTAssertEqual(pictures.coarser, 0)
        let block = 128 * 128 * 4
        pictures.limit = 30 * block
        for at in stride(from: 160, through: 1120, by: 40) {
            set(screen, "at", .int(at))
            run(screen, 0.1)
            _ = settle(screen)
            XCTAssertLessThanOrEqual(pictures.bytes, pictures.limit)
        }
        XCTAssertEqual(pictures.coarser, 0)
        XCTAssertGreaterThan(pictures.bytes, 12 * block)
        (pictures.spare, pictures.limit) = (0, 5 * block)
        run(screen, 0.1)
        set(screen, "at", .int(200))
        for _ in 0..<20 { run(screen, 1.0 / 60) }
        XCTAssertNil(screen.painter.wake)
        XCTAssertEqual(pictures.coarser, 1)
        XCTAssertGreaterThanOrEqual(pictures.count, 6)
        XCTAssertLessThanOrEqual(pictures.bytes, pictures.limit)
        pictures.limit = 64 * block
        for _ in 0..<20 { run(screen, 1.0 / 60) }
        XCTAssertEqual(pictures.coarser, 0)
        XCTAssertNil(screen.painter.wake)
    }

    func testAMovingZoomKeepsItsPicturesUntilItRests() throws {
        let screen = try open(Self.art + """
        state seen = 2
        Physics(gravity: [0, 0], bounds: false, camera: .fixed(at: [48, 12], zoom: seen)) { Tilemap("level", collide: false) }.frame(width: 320, height: 240)
        """)
        let pictures = try XCTUnwrap(screen.gamePictures), made = pictures.bytes
        for step in 1...10 {
            set(screen, "seen", .double(2 + Double(step) * 0.15))
            XCTAssertEqual(pictures.bytes, made)
            XCTAssertNotNil(screen.painter.wake)
        }
        XCTAssertEqual(settle(screen), 1)
        XCTAssertGreaterThan(pictures.bytes, made)
        XCTAssertTrue(screen.clock.frames.isEmpty)
    }

    private static let green = "iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEElEQVR42mNg+M+AHQ0tCQDpMD/BHYHcAQAAAABJRU5ErkJggg=="
    private static let wide = "iVBORw0KGgoAAAANSUhEUgAACEAAAAAICAIAAAB8w4/NAAAAYElEQVR42u3ZMQ0AMAzAsPInvSHo3Ry2wiIzAAAAAAAAV94SAAAAAADAGQMDAAAAAADIMTAAAAAAAIAcAwMAAAAAAMgxMAAAAAAAgBwDAwAAAAAAyDEwAAAAAACAnGVgfF3wP8FlHJ+kAAAAAElFTkSuQmCC"
    private static let broken = "iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAABklEQVR42mNg+M+iONbN"

    private func folder(_ source: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, data) in ["green": Self.green, "wide": Self.wide, "broken": Self.broken] { try XCTUnwrap(Data(base64Encoded: data)).write(to: folder.appendingPathComponent(name + ".png")) }
        try Data(#"{"green": "green.png", "wide": "wide.png", "broken": "broken.png"}"#.utf8).write(to: folder.appendingPathComponent("media.json"))
        try Data(source.utf8).write(to: folder.appendingPathComponent("page.loom"))
        return folder
    }

    private func arguments(_ folder: URL) -> [String] {
        [folder.appendingPathComponent("page.loom").path, "--media", folder.appendingPathComponent("media.json").path, "--size", "120x80"]
    }

    private func shot(_ source: String, scale: String = "1") throws -> Data {
        let folder = try folder(source), picture = folder.appendingPathComponent("out.png")
        defer { try? FileManager.default.removeItem(at: folder) }
        let options = try Options(arguments(folder) + ["--scale", scale, "--wait", "0.3", "--wait", "0.3", "--shot", picture.path])
        XCTAssertTrue(try Desktop.run(Screen(options), options))
        return try Data(contentsOf: picture)
    }

    private static let filled = "ZStack { Rect().fill(\"#00ff00\").frame(width: 120, height: 80) }.frame(width: 120, height: 80)"

    func testTilesOfASheetWithGuttersMeetWithoutSeams() throws {
        let line = "r" + String(repeating: "ggggr", count: 2)
        let sheet = [String(repeating: "r", count: 11)] + Array(repeating: line, count: 4) + [String(repeating: "r", count: 11)]
        let cells = (0..<64 * 48).map { $0 % 3 == 0 ? "2" : "1" }.joined(separator: ",")
        for (scale, zoom) in [("1", 1.25), ("1", 1.5), ("1", 2), ("1", 3.3), ("1.25", 1), ("1.5", 1), ("2", 1), ("1.5", 1.7), ("1", 0.53), ("1", 0.61), ("1", 0.7), ("1", 0.83), ("1.25", 0.73)] {
            let level = try shot("""
            import p2d
            pixels gutters(palette: ["r": "#ff0000", "g": "#00ff00"], size: [11, 6], data: "\(sheet.joined(separator: " "))")
            tilemap board(tiled: \"\"\"
            {"width":64,"height":48,"tilewidth":4,"tileheight":4,"orientation":"orthogonal",
             "tilesets":[{"firstgid":1,"image":"gutters","imagewidth":11,"imageheight":6,"tilewidth":4,"tileheight":4,"columns":2,"tilecount":2,"margin":1,"spacing":1}],
             "layers":[{"type":"tilelayer","name":"ground","width":64,"height":48,"data":[\(cells)]}]}
            \"\"\")
            Physics(bounds: false, camera: .fixed(at: [128.3, 95.7], zoom: \(zoom))) { Tilemap("board", collide: false) }.frame(width: 120, height: 80)
            """, scale: scale)
            XCTAssertEqual(level, try shot(Self.filled, scale: scale), "\(scale) \(zoom)")
        }
    }

    func testPixelsOfALargeSheetStaySharp() throws {
        let sheet = Array(repeating: String(repeating: "kkkkgggg", count: 64), count: 8).joined(separator: " ")
        let bars = (0..<4).map { "Rect().fill(\"\($0 % 2 == 0 ? "#000000" : "#00ff00")\").frame(width: 32, height: 80)" }.joined(separator: "; ")
        let art = "import p2d\npixels sheet(palette: [\"k\": \"#000000\", \"g\": \"#00ff00\"], size: [512, 8], data: \"\(sheet)\")\n"
        let expected = try shot("ZStack(align: .topLeading) { HStack(spacing: 0) { \(bars) } }.frame(width: 120, height: 80).clip()")
        XCTAssertEqual(try shot(art + """
        tilemap board(tileset: "sheet", tile: 8, legend: ["#": 1], data: \"\"\"
        ##
        ##
        \"\"\")
        Physics(bounds: false) { Tilemap("board", scale: 8, collide: false) }.frame(width: 120, height: 80).clip()
        """), expected)
        XCTAssertEqual(try shot(art + """
        spritesheet bar(image: "sheet", frame: 8, clips: ["still": ["frames": [0]]])
        ZStack(align: .topLeading) {
            for x in [0, 64] key x { for y in [0, 64] key y { Sprite("bar", clip: "still", scale: 8).offset(x: x, y: y) } }
        }.frame(width: 120, height: 80).clip()
        """), expected)
    }

    func testASheetFromAFileIsDrawnOnceItHasLoaded() throws {
        func level(_ name: String, _ index: Int) -> String {
            "import p2d\ntilemap board(tileset: \"\(name)\", tile: 8, legend: [\"#\": \(index)], columns: \(index + 1), data: \"\"\"\n\(Array(repeating: String(repeating: "#", count: 16), count: 12).joined(separator: "\n"))\n\"\"\")\nPhysics(bounds: false) { Tilemap(\"board\", collide: false) }.frame(width: 120, height: 80)"
        }
        let expected = try shot(Self.filled)
        XCTAssertEqual(try shot(level("green", 0)), expected)
        XCTAssertEqual(try shot(level("wide", 263)), expected)
        XCTAssertNotEqual(try shot(level("wide", 0)), expected)
    }

    func testASheetThatCannotBeReadAsksForNoFrames() throws {
        let folder = try folder("""
        import p2d
        tilemap board(tileset: "broken", tile: 8, columns: 1, legend: ["#": 0], data: "####")
        spritesheet bar(image: "broken", frame: 8, columns: 1, clips: ["still": ["frames": [0]]])
        Physics(bounds: false) { Tilemap("board", collide: false); Sprite("bar", clip: "still") }.frame(width: 120, height: 80)
        """)
        defer { try? FileManager.default.removeItem(at: folder) }
        let options = try Options(arguments(folder) + ["--wait", "0.3", "--wait", "0.3", "--shot", folder.appendingPathComponent("out.png").path]), screen = try Screen(options)
        XCTAssertTrue(try Desktop.run(screen, options))
        XCTAssertNil(screen.painter.wake)
        XCTAssertEqual(screen.gamePictures?.count, 0)
    }

    func testAPlayingSpriteAsksForFramesAndAStillOneDoesNot() throws {
        let screen = try open(Self.art + """
        state rate = 1
        Physics(gravity: [0, 0], bounds: false) {
            Sprite("hero", clip: "run", speed: rate, scale: 4).id("hero")
        }.frame(width: 320, height: 240)
        """)
        let physics = try XCTUnwrap(screen.physicsSimulation), hero = try XCTUnwrap(screen.element(withId: "hero"))
        XCTAssertEqual(hero.frame.size, CGSize(width: 32, height: 32))
        XCTAssertEqual(physics.sprite(of: hero)?.x, 8)
        XCTAssertFalse(screen.clock.frames.isEmpty)
        run(screen, 0.15)
        XCTAssertEqual(physics.sprite(of: hero)?.x, 16)
        set(screen, "rate", .int(0))
        run(screen, 0.1)
        XCTAssertTrue(screen.clock.frames.isEmpty)
        let steps = physics.stats.steps
        run(screen, 0.5)
        XCTAssertEqual(physics.stats.steps, steps)
        XCTAssertEqual(physics.sprite(of: hero)?.x, 16)
        let plain = try open("Rect().frame(width: 10, height: 10)")
        XCTAssertNil(plain.physicsSimulation)
        XCTAssertNil(plain.gamePictures)
    }

    func testPicturesHaveTheDetailOfTheScreen() {
        func detail(_ pixels: Double, _ width: Int, _ height: Int, tiles: Bool = false) -> [Int] {
            let made = GamePictures.detail(pixels, width: width, height: height, tiles: tiles)
            return [made.side, made.factor, made.halvings]
        }
        XCTAssertEqual(detail(1, 16, 8), [1, 1, 0])
        XCTAssertEqual(detail(2.1, 16, 8), [1, 3, 0])
        XCTAssertEqual(detail(3, 16, 8), [1, 3, 0])
        XCTAssertEqual(detail(3000, 16, 8), [1, 128, 0])
        XCTAssertEqual(detail(0.25, 64, 64), [1, 1, 2])
        XCTAssertEqual(detail(1, 4096, 4096), [1, 1, 1])
        for wrong in [Double.nan, .infinity, 0, -1] { XCTAssertEqual(detail(wrong, 16, 8), [1, 1, 0]) }
        XCTAssertEqual(detail(2, 16, 16, tiles: true), [16, 2, 0])
        XCTAssertEqual(detail(3, 16, 16, tiles: true), [8, 3, 0])
        XCTAssertEqual(detail(8, 32, 16, tiles: true), [2, 8, 0])
        XCTAssertEqual(detail(1, 1024, 1024, tiles: true), [1, 1, 0])
        XCTAssertEqual(detail(0.01, 1024, 1024, tiles: true), [8, 1, 4])
        XCTAssertEqual(detail(0.1, 1, 1, tiles: true), [16, 1, 3])
        for tile in [1, 7, 16, 100, 1024] {
            for pixels in [0.01, 0.3, 1, 2.5, 7, 64, 2000] {
                let made = GamePictures.detail(pixels, width: tile, height: 5, tiles: true)
                XCTAssertLessThanOrEqual((made.side * max(tile, 5) * made.factor) >> made.halvings, 2048)
                XCTAssertGreaterThan((made.side * 5) >> made.halvings, 0)
            }
        }
    }
}
#endif
