import Foundation
import LoomCompiler
import LoomCore
import LoomGame
import LoomSIMD
import LoomUI
import XCTest
@testable import Loom2D

final class GameViewsTests: XCTestCase {
    private typealias Host = PhysicsSimulationTests.Host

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
    spritesheet hero(image: "heroArt", frame: 8, clips: ["idle": ["frames": [0]], "run": ["frames": [1, 2], "fps": 10, "events": ["1": "step"]], "jump": ["frames": [3]], "fall": ["frames": [3]], "wave": ["frames": [3, 0], "fps": 10, "loop": false]])
    tilemap level(tileset: "tiles", tile: 8, legend: ["#": 0, "=": 1, "^": 1], collision: ["#": .solid, "=": .oneWay], triggers: ["^": "spikes"], markers: ["@": "spawn"], data: \"\"\"
    .@..........
    ......===..^
    ############
    \"\"\")

    """

    private func cell(_ host: Host, _ id: String) throws -> LoomSheetCell {
        try XCTUnwrap(host.physics.sprite(of: try XCTUnwrap(host.element(withId: id))))
    }

    func testASpritePlaysItsClipAndReportsItsEvents() throws {
        let host = try Host(Self.art + """
        state shown = "run"
        state rate = 1
        state last = ""
        on spriteEvent(name, id, clip) { last = name }
        on spriteEnd(id, clip) { last = clip }
        Physics(bounds: false) {
            Sprite("hero", clip: shown, speed: rate).id("s")
        }.frame(width: 100, height: 100)
        """)
        XCTAssertEqual(try cell(host, "s"), LoomSheetCell(atlas: try cell(host, "s").atlas, x: 8, y: 0, width: 8, height: 8))
        XCTAssertNotNil(host.physics.atlasPicture(try cell(host, "s").atlas))
        XCTAssertFalse(host.frames.isEmpty)
        host.run(0.15)
        XCTAssertEqual(try cell(host, "s").x, 16)
        XCTAssertEqual(host.events.filter { $0.hasPrefix("spriteEvent") }, ["spriteEvent step s run"])
        host.run(0.1)
        XCTAssertEqual(try cell(host, "s").x, 8)
        host.set("rate", .int(0))
        host.run(0.1)
        XCTAssertTrue(host.frames.isEmpty)
        host.run(1)
        XCTAssertEqual(try cell(host, "s").x, 8)
        host.set("rate", .int(1))
        host.set("shown", .string("wave"))
        XCTAssertEqual(try cell(host, "s").x, 24)
        host.run(0.5)
        XCTAssertEqual(try cell(host, "s").x, 0)
        XCTAssertEqual(host.events.filter { $0.hasPrefix("spriteEnd") }, ["spriteEnd s wave"])
        XCTAssertTrue(host.frames.isEmpty)
        host.physics.perform("p2d.play", [.string("s"), .string("run"), .bool(true)])
        XCTAssertEqual(try cell(host, "s").x, 8)
        XCTAssertFalse(host.frames.isEmpty)
    }

    func testASpriteWithoutAClipFollowsItsPlatformerOnTiles() throws {
        let host = try Host(Self.art + """
        state landed = 0
        on land(id, speed) { landed += 1 }
        Physics(gravity: [0, 900], layers: ["hero", "ground"], world: [96, 24]) {
            Tilemap("level", layer: "ground").id("map")
            Sprite("hero").offset(x: 8, y: 0).body(.platformer, layer: "hero", collidesWith: ["ground"], speed: 80, jumpHeight: 24, keys: false).id("hero")
        }.frame(width: 200, height: 100)
        """)
        XCTAssertEqual(try cell(host, "hero").x, 0)
        host.run(1)
        XCTAssertEqual(host.runtime.value(of: "landed"), .int(1))
        XCTAssertEqual(try host.place("hero").y, 12, accuracy: 0.5)
        XCTAssertEqual(try cell(host, "hero").x, 0)
        XCTAssertFalse(try cell(host, "hero").flipsAcross)
        host.physics.perform("p2d.input", [.string("hero"), .double(-1), .bool(false)])
        host.run(0.05)
        XCTAssertTrue(try cell(host, "hero").flipsAcross)
        XCTAssertTrue([8, 16].contains(try cell(host, "hero").x))
        XCTAssertLessThan(try host.place("hero").x, 12)
        host.physics.perform("p2d.input", [.string("hero"), .double(0), .bool(true)])
        host.run(0.1)
        XCTAssertEqual(try cell(host, "hero").x, 24)
        XCTAssertLessThan(try host.place("hero").y, 11)
    }

    func testTilesCollideAnswerQueriesAndChange() throws {
        let host = try Host(Self.art + """
        state entered = ""
        on sensor(a, b) { entered = a }
        Physics(gravity: [0, 900], bounds: false) {
            Tilemap("level").id("map")
            Rect().frame(width: 6, height: 6).offset(x: 17, y: 2).body(.dynamic).id("box")
            Rect().frame(width: 4, height: 4).offset(x: 90, y: 0).body(.dynamic).id("probe")
        }.frame(width: 200, height: 100)
        """)
        host.run(1.5)
        XCTAssertEqual(try host.place("box").y, 13, accuracy: 0.5)
        XCTAssertTrue(host.events.contains("sensor spikes probe"), "\(host.events)")
        XCTAssertEqual(host.physics.query("p2d.tile", [.double(20), .double(20)]), .int(1))
        XCTAssertEqual(host.physics.query("p2d.tile", [.double(52), .double(12)]), .int(2))
        XCTAssertEqual(host.physics.query("p2d.tile", [.double(20), .double(4)]), .int(0))
        guard case let .list(found) = host.physics.query("p2d.objects", [.string("spawn")]), case let .record(spawn)? = found.first else { return XCTFail("no spawn") }
        XCTAssertEqual([spawn["x"]?.asDouble, spawn["y"]?.asDouble], [8, 0])
        guard case let .list(route) = host.physics.query("p2d.path", [.double(4), .double(4), .double(92), .double(4)]) else { return XCTFail("no route") }
        XCTAssertEqual(route.last, .list([.double(92), .double(4)]))
        XCTAssertGreaterThanOrEqual(route.count, 2)
        host.physics.perform("p2d.setTile", [.double(20), .double(20), .double(0)])
        XCTAssertEqual(host.physics.query("p2d.tile", [.double(20), .double(20)]), .int(0))
        host.run(1)
        XCTAssertGreaterThan(try host.place("box").y, 40)
    }

    private static let marks = """
    import p2d
    pixels marks(palette: ["r": "#ff0000", "g": "#00ff00", "b": "#0000ff"], size: [4, 4], data: "rb.. g... .... ....")
    pixels tall(palette: ["r": "#ff0000", "g": "#00ff00"], size: [2, 4], data: "rr rr gg gg")

    """

    private func map(_ host: Host, _ id: String = "map") throws -> LoomShownTilemap {
        try XCTUnwrap(host.physics.tilemap(of: try XCTUnwrap(host.element(withId: id))))
    }

    private func rows(_ picture: LoomSheetPicture?) -> [String] {
        guard let picture else { return [] }
        return (0..<picture.height).map { y in
            String((0..<picture.width).map { x in
                let at = (y * picture.width + x) * 4
                return Array(picture.rgba[at..<at + 3]).firstIndex { $0 > 0 }.map { ["r", "g", "b"][$0] } ?? "."
            })
        }
    }

    func testTilesAreComposedIntoBlocksWithTheirFlips() throws {
        let host = try Host(Self.marks + """
        tilemap board(tiled: \"\"\"
        {"width":5,"height":1,"tilewidth":4,"tileheight":4,"orientation":"orthogonal",
         "tilesets":[{"firstgid":1,"image":"marks","imagewidth":4,"imageheight":4,"tilewidth":4,"tileheight":4,"columns":1,"tilecount":1}],
         "layers":[{"type":"tilelayer","name":"ground","width":5,"height":1,"opacity":0.5,"data":[1,2147483649,1073741825,536870913,2684354561]},
                   {"type":"tilelayer","name":"hidden","width":5,"height":1,"visible":false,"data":[1,1,1,1,1]}]}
        \"\"\")
        Physics(bounds: false) { Tilemap("board", scale: 2, collide: false).id("map") }.frame(width: 100, height: 100)
        """)
        let map = try map(host)
        XCTAssertEqual(map.atlases.count, 1)
        XCTAssertEqual(map.scale, 2)
        let blocks = map.blocks(near: CGRect(x: 0, y: 0, width: 40, height: 8), side: 16)
        XCTAssertEqual(blocks, [LoomTileBlock(column: 0, row: 0, side: 16)])
        XCTAssertEqual(map.frame(of: blocks[0]), CGRect(x: 0, y: 0, width: 128, height: 128))
        let drawn = map.picture(of: blocks[0], halvings: 0, sheet: host.physics.atlasPicture)
        XCTAssertTrue(drawn.isWhole)
        XCTAssertEqual(rows(drawn.picture).prefix(5).map { $0.prefix(20) }, [
            "rb....br....rg....gr",
            "g......g....b......b",
            "........g...........",
            "........rb..........",
            "....................",
        ])
        XCTAssertEqual(drawn.picture.map { Array($0.rgba[0..<4]) }, [128, 0, 0, 128])
        let late = map.picture(of: blocks[0], halvings: 0) { _ in nil }
        XCTAssertNil(late.picture)
        XCTAssertFalse(late.isWhole)
        XCTAssertEqual(map.blocks(near: CGRect(x: 30, y: 2, width: 2, height: 2), side: 1).map(\.column), [3, 4])
        XCTAssertEqual(map.blocks(near: CGRect(x: 25, y: 2, width: 2, height: 2), side: 1).map(\.column), [2, 3])
        XCTAssertTrue(map.blocks(near: CGRect(x: 400, y: 40, width: 20, height: 20), side: 16).isEmpty)
        XCTAssertTrue(host.frames.isEmpty)
    }

    func testALevelLooksTheSameFromBlocksOfEverySide() throws {
        let cells = (0..<18 * 18).map { $0 % 5 == 0 ? "2" : $0 % 3 == 0 ? "1" : "0" }.joined(separator: ",")
        let host = try Host(Self.marks + """
        tilemap board(tiled: \"\"\"
        {"width":18,"height":18,"tilewidth":2,"tileheight":2,"orientation":"orthogonal",
         "tilesets":[{"firstgid":1,"image":"marks","imagewidth":4,"imageheight":4,"tilewidth":2,"tileheight":2,"columns":2,"tilecount":1},
                     {"firstgid":2,"image":"tall","imagewidth":2,"imageheight":4,"tilewidth":2,"tileheight":4,"columns":1,"tilecount":1}],
         "layers":[{"type":"tilelayer","name":"ground","width":18,"height":18,"data":[\(cells)]}]}
        \"\"\")
        Physics(bounds: false) { Tilemap("board", collide: false).id("map") }.frame(width: 100, height: 100)
        """)
        let map = try map(host), all = CGRect(x: 0, y: 0, width: 36, height: 36)
        func level(_ side: Int, _ halvings: Int = 0) -> [String] {
            let edge = 32 * 2 >> halvings
            var drawn = [[Character]](repeating: [Character](repeating: ".", count: edge), count: edge)
            for block in map.blocks(near: all, side: side) {
                let part = rows(map.picture(of: block, halvings: halvings, sheet: host.physics.atlasPicture).picture), step = side * 2 >> halvings
                for (y, line) in part.enumerated() { for (x, c) in line.enumerated() where c != "." { drawn[block.row * step + y][block.column * step + x] = c } }
            }
            return drawn.map { String($0) }
        }
        let whole = level(16)
        XCTAssertEqual(whole[29].prefix(12), "rr....gg..rr")
        XCTAssertEqual(whole[31].dropFirst(4).prefix(2), "..")
        XCTAssertGreaterThan(Set(whole).count, 4)
        for side in [8, 4, 2, 1] { XCTAssertEqual(level(side), whole, "\(side)") }
        XCTAssertEqual(level(16, 1), stride(from: 1, to: 64, by: 2).map { y in String(whole[y].enumerated().filter { $0.offset % 2 == 1 }.map(\.element)) })
    }

    func testAPictureOfACellKeepsItsTurnAndStaysInsideItsSheet() throws {
        let sheet = try XCTUnwrap(LoomSheetPicture(width: 3, height: 2, rgba: (0..<6).flatMap { [UInt8($0 * 10), 0, 0, 255] }))
        func reds(_ cell: LoomSheetCell, _ halvings: Int = 0) -> [UInt8]? {
            LoomSheetPicture(cell, of: sheet, halvings: halvings).map { p in stride(from: 0, to: p.rgba.count, by: 4).map { p.rgba[$0] } }
        }
        XCTAssertEqual(reds(LoomSheetCell(atlas: "", x: 1, y: 0, width: 2, height: 2)), [10, 20, 40, 50])
        XCTAssertEqual(reds(LoomSheetCell(atlas: "", x: 1, y: 0, width: 2, height: 2, flipsAcross: true)), [20, 10, 50, 40])
        XCTAssertEqual(reds(LoomSheetCell(atlas: "", x: 1, y: 0, width: 2, height: 2, flipsDown: true)), [40, 50, 10, 20])
        XCTAssertEqual(reds(LoomSheetCell(atlas: "", x: 0, y: 0, width: 3, height: 2, swapsAxes: true)), [0, 30, 10, 40, 20, 50])
        XCTAssertEqual(reds(LoomSheetCell(atlas: "", x: 1, y: 0, width: 2, height: 2), 1), [50])
        XCTAssertEqual(reds(LoomSheetCell(atlas: "", x: 0, y: 0, width: 1, height: 1), 3)?.count, 1)
        XCTAssertNil(reds(LoomSheetCell(atlas: "", x: 2, y: 0, width: 2, height: 2)))
        XCTAssertNil(reds(LoomSheetCell(atlas: "", x: 0, y: 0, width: 0, height: 0)))
        XCTAssertNil(LoomSheetPicture(width: 2, height: 2, rgba: [0, 0, 0, 0]))
    }

    func testAChangedTileRenewsOnlyItsBlockAndAsksForARedraw() throws {
        let host = try Host(Self.art + """
        state only = null
        tilemap wide(tileset: "tiles", tile: 8, legend: ["#": 0], collision: ["#": .solid], data: "########################################")
        Physics(bounds: false) {
            Tilemap("wide", draw: only).id("map")
            Sprite("hero", clip: "idle").id("s")
        }.frame(width: 400, height: 100)
        """)
        let map = try map(host), blocks = map.blocks(near: CGRect(x: 0, y: 0, width: 320, height: 8), side: 8)
        XCTAssertEqual(blocks.count, 5)
        XCTAssertTrue(host.frames.isEmpty)
        XCTAssertEqual(host.redraws, 0)
        let before = blocks.map(map.edition)
        host.physics.perform("p2d.setTile", [.double(130), .double(4), .double(2)])
        XCTAssertEqual(zip(before, blocks.map(map.edition)).map { $0 == $1 }, [true, true, false, false, true])
        XCTAssertTrue(host.frames.isEmpty)
        XCTAssertEqual(host.redraws, 1)
        host.physics.perform("p2d.setTile", [.double(130), .double(4), .double(2)])
        XCTAssertEqual(host.redraws, 1)
        host.set("only", .list([.string("none")]))
        XCTAssertTrue(zip(before, blocks.map(map.edition)).allSatisfy { $0 != $1 })
        XCTAssertNil(try self.map(host).picture(of: blocks[0], halvings: 0, sheet: host.physics.atlasPicture).picture)
        XCTAssertEqual(host.redraws, 1)
        host.physics.perform("p2d.play", [.string("s"), .string("jump")])
        XCTAssertEqual(host.redraws, 2)
        XCTAssertTrue(host.frames.isEmpty)
    }

    func testASpriteDoesNotKeepItsViewOrItsWorldAlive() throws {
        weak var sprite: Element?
        weak var world: LoomPhysicsSimulation?
        func open(_ leaves: Bool) throws {
            let host = try Host(Self.art + """
            state shown = true
            Physics(bounds: false) { if shown { Sprite("hero", clip: "run").body(.dynamic).id("s") } }.frame(width: 100, height: 100)
            """)
            (sprite, world) = (host.element(withId: "s"), host.physics)
            host.run(0.1)
            XCTAssertNotNil(sprite)
            guard leaves else { return }
            host.set("shown", .bool(false))
            host.run(0.1)
            XCTAssertNil(sprite)
            XCTAssertNotNil(world)
        }
        for leaves in [true, false] {
            try open(leaves)
            XCTAssertNil(sprite)
            XCTAssertNil(world)
        }
    }

    func testTheCameraFollowsItsTargetInsideTheWorldAndRests() throws {
        let host = try Host("""
        import p2d
        state zoom = 1
        ZStack(align: .topLeading) {
            Physics(gravity: [0, 0], world: [1000, 400], camera: .follow("hero", smoothing: 0, zoom: zoom)) {
                Rect().frame(width: 20, height: 20).offset(x: 40, y: 190).body(.dynamic).id("hero")
            }.frame(width: 200, height: 100).id("world")
        }
        """)
        let world = try XCTUnwrap(host.element(withId: "world"))
        func seen() -> [Double] {
            guard case let .record(r) = host.physics.query("p2d.camera", []) else { return [] }
            return ["x", "y", "w", "h"].map { r[$0]?.asDouble ?? .nan }
        }
        XCTAssertEqual(host.physics.camera(of: world), LoomGameCamera(zoom: 1, offset: CGPoint(x: 0, y: -150)))
        XCTAssertEqual(seen(), [0, 150, 200, 100])
        host.run(2)
        XCTAssertTrue(host.frames.isEmpty)
        host.physics.perform("p2d.place", [.string("hero"), .double(500), .double(200)])
        host.run(0.5)
        XCTAssertEqual(host.physics.camera(of: world), LoomGameCamera(zoom: 1, offset: CGPoint(x: -400, y: -150)))
        host.physics.perform("p2d.place", [.string("hero"), .double(990), .double(390)])
        host.run(0.5)
        XCTAssertEqual(host.physics.camera(of: world), LoomGameCamera(zoom: 1, offset: CGPoint(x: -800, y: -300)))
        host.set("zoom", .int(2))
        host.run(2)
        XCTAssertEqual(host.physics.camera(of: world), LoomGameCamera(zoom: 2, offset: CGPoint(x: -1800, y: -700)))
        XCTAssertEqual(seen(), [900, 350, 100, 50])
        XCTAssertTrue(host.frames.isEmpty)
        host.physics.perform("p2d.cameraShake", [.double(1)])
        XCTAssertFalse(host.frames.isEmpty)
        host.run(0.1)
        XCTAssertNotEqual(host.physics.camera(of: world), LoomGameCamera(zoom: 2, offset: CGPoint(x: -1800, y: -700)))
        host.run(5)
        XCTAssertEqual(host.physics.camera(of: world), LoomGameCamera(zoom: 2, offset: CGPoint(x: -1800, y: -700)))
        XCTAssertTrue(host.frames.isEmpty)
    }

    func testViewsThatLeaveGiveBackWhatTheyHeld() throws {
        let host = try Host(Self.art + """
        state shown = true
        Physics(bounds: false) {
            if shown {
                Tilemap("level").id("map")
                Sprite("hero", playing: false).id("s")
            }
        }.frame(width: 200, height: 100)
        """)
        XCTAssertEqual(host.physics.game.pixelAtlases.count, 2)
        XCTAssertEqual(host.physics.game.sprites.count, 1)
        XCTAssertEqual(host.physics.game.tilemaps.count, 1)
        XCTAssertGreaterThan(host.physics.world.bodyCount, 0)
        XCTAssertTrue(host.frames.isEmpty)
        host.set("shown", .bool(false))
        XCTAssertTrue(host.physics.game.pixelAtlases.isEmpty)
        XCTAssertTrue(host.physics.game.sprites.isEmpty)
        XCTAssertTrue(host.physics.game.tilemaps.isEmpty)
        XCTAssertTrue(host.physics.game.tileBodies.isEmpty)
        XCTAssertEqual(host.physics.world.bodyCount, 0)
        let plain = try Host("Physics { Rect().frame(width: 10, height: 10).body(.dynamic) }.frame(width: 100, height: 100)")
        XCTAssertFalse(LoomPhysicsSimulation.usesGame(plain.runtime.document))
        XCTAssertTrue(plain.physics.game.pixelAtlases.isEmpty)
    }
}
