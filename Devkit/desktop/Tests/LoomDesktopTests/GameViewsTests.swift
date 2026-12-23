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

    func testSpritesAndTilesAreDrawnFromPicturesThatAreGivenBack() throws {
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
        XCTAssertTrue(screen.clock.frames.isEmpty)
        XCTAssertNil(screen.clock.next)
        run(screen, 0.5)
        XCTAssertEqual(pictures.count, 2)
        set(screen, "side", .bool(true))
        XCTAssertEqual(pictures.count, 2)
        screen.frame(size, scale: 2, time: time)
        XCTAssertEqual(pictures.count, 2)
        set(screen, "shown", .bool(false))
        XCTAssertEqual(pictures.count, 0)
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

    func testAtlasPicturesAreEnlargedToWholePixelsAndTilesMeetOnThem() {
        XCTAssertEqual(GamePictures.factor(width: 16, height: 8, pixelsPerPixel: 1), 1)
        XCTAssertEqual(GamePictures.factor(width: 16, height: 8, pixelsPerPixel: 3), 4)
        XCTAssertEqual(GamePictures.factor(width: 16, height: 8, pixelsPerPixel: 4), 4)
        XCTAssertEqual(GamePictures.factor(width: 512, height: 512, pixelsPerPixel: 16), 4)
        XCTAssertEqual(GamePictures.factor(width: 16, height: 8, pixelsPerPixel: .nan), 1)
        var canvas = Canvas()
        canvas.scale = 2
        canvas.t = Affine(a: 1.3, d: 1.3, tx: 0.37, ty: 0.11)
        let left = GamePictures.snapped(CGRect(x: 0, y: 0, width: 8, height: 8), canvas), right = GamePictures.snapped(CGRect(x: 8, y: 0, width: 8, height: 8), canvas)
        XCTAssertEqual(left.maxX, right.minX)
        for rect in [left, right] {
            let area = canvas.t.area(rect)
            for edge in [area.left, area.right, area.top, area.bottom] { XCTAssertEqual(edge * 2, (edge * 2).rounded(), accuracy: 1e-9) }
        }
        canvas.t = Affine.rotation(0.3)
        XCTAssertEqual(GamePictures.snapped(CGRect(x: 0.2, y: 0, width: 8, height: 8), canvas), CGRect(x: 0.2, y: 0, width: 8, height: 8))
    }
}
#endif
