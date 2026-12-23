import CLoomHost
@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class StillCellTests: XCTestCase {
    private static let size = CGSize(width: 330, height: 260)

    private func open(_ tile: String, modifiers: String = "", keeps: Bool) throws -> Screen {
        let source = """
        state wide = 0
        state tone = 0
        ZStack(alignment: .topLeading) {
            ScrollView {
                LazyGrid(columns: wide % 2 == 0 ? 4 : 3, spacing: 2.5) {
                    for it in range(300) key it { ZStack(alignment: .bottomTrailing) { \(tile) }.frame(width: "100%").aspect(1)\(modifiers) }
                }
            }.fillWidth().fillHeight()
            Rect().fill(.accent).frame(width: 20, height: 20).onTap { wide = wide + 1 }
            Rect().fill(.text).frame(width: 20, height: 20).offset(x: 30, y: 0).onTap { tone = tone + 1 }
        }.background(.background)
        """
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: Self.size, state: [:])
        screen.painter.keepsCells = keeps
        return screen
    }

    private func shot(_ screen: Screen, _ steps: [String], scale: Double = 1) throws -> Data {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Desktop.run(screen, Options(["cells.loom", "--shot", file.path, "--scale", "\(scale)"] + steps)))
        return try Data(contentsOf: file)
    }

    private static let tiles = [
        "Rect().fill(hsl(it * 40, 50, 60)).fillWidth().fillHeight()\nText(\"\\(it)\").font(size: 11).color(.white).padding(h: 6, v: 2).background(\"#00000080\").cornerRadius(8).margin(5)",
        "Rect().fill(tone % 2 == 0 ? hsl(it * 40, 50, 60) : .accent).fillWidth().fillHeight()\nif it % 4 == tone { Rect().fill(\"#00000040\").fillWidth().fillHeight() }\nText(\"n \\(it + tone)\").font(size: 13)",
        "ZStack { Rect().fill(.surface).fillWidth().fillHeight()\nCircle().fill(.accent).frame(width: 90, height: 30) }.clip()\nif it % 3 == tone % 3 { Text(\"on\").font(size: 9) }",
    ]

    private static let paths: [[String]] = [
        ["--scroll", "160,200,0,-37"],
        ["--scroll", "160,200,0,-1200.5", "--scroll", "160,200,0,433.25"],
        ["--scroll", "160,200,0,-90", "--click", "10,10", "--scroll", "160,200,0,-61"],
        ["--scroll", "160,200,0,-90", "--click", "40,10", "--scroll", "160,200,0,-13", "--click", "40,10"],
    ]

    private func settle(_ screen: Screen, at time: Double) {
        for step in 0..<3 { screen.frame(Self.size, scale: 1, time: time + Double(step) / 1000) }
    }

    func testKeptCellsLookLikeCellsPaintedAgain() throws {
        for tile in Self.tiles {
            for path in Self.paths {
                for scale in [1, 1.25, 2] {
                    let path = path + ["--hover", "1,1", "--hover", "2,2"], screen = try open(tile, keeps: true), before = loom_record_count()
                    let kept = try shot(screen, path, scale: scale)
                    XCTAssertGreaterThan(screen.painter.cellsPainted, 0)
                    XCTAssertGreaterThanOrEqual(loom_record_count(), before)
                    XCTAssertEqual(kept, try shot(try open(tile, keeps: false), path, scale: scale), "\(tile) \(path) at \(scale)")
                }
            }
        }
    }

    func testAScrolledGridPaintsItsCellsOnce() throws {
        let before = loom_record_count(), screen = try open(Self.tiles[0], keeps: true)
        screen.frame(Self.size, scale: 1, time: 0)
        XCTAssertEqual(screen.painter.cellsPainted, 0)
        settle(screen, at: 0.01)
        XCTAssertGreaterThan(loom_record_count(), before)
        let painted = screen.painter.cellsPainted
        for step in 1...4 {
            screen.scroll(CGPoint(x: 160, y: 200), dx: 0, dy: -1.5, precise: true)
            screen.frame(Self.size, scale: 1, time: Double(step) / 60)
        }
        XCTAssertEqual(screen.painter.cellsPainted, painted)
    }

    func testMovingOrHiddenPartsAreNotKept() throws {
        for part in ["Spinner()", "Image(\"x\").contentMode(\"viewport 0 0 60 60\").frame(width: 9, height: 9)", "Text(\"a\").opacity(0.5)", "Rect().frame(width: 9, height: 9).rotation(4)", "Rect().frame(width: 9, height: 9).hoverColor(.accent).onTap {}", "Rect().frame(width: 9, height: 9).animation(.snappy)"] {
            let before = loom_record_count(), screen = try open(part, keeps: true)
            settle(screen, at: 0)
            XCTAssertEqual(loom_record_count(), before, part)
        }
    }

    func testKeptCellsAskForTheSamePhotosAndShowNewPixels() throws {
        func requests(keeps: Bool) throws -> [String] {
            let screen = try open("Image(\"p\\(it)\").contentMode(\"fill\").fillWidth().fillHeight().clip()", keeps: keeps)
            let id = loom_image_create()
            defer { loom_image_close(id) }
            XCTAssertTrue(loom_image_show(id, 1, 1, [9, 9, 9, 255], 4))
            var names: Set<String> = []
            screen.images.host = { name, _ in
                names.insert(name)
                return HostPicture(id: id)
            }
            for step in 0..<12 {
                screen.scroll(CGPoint(x: 160, y: 200), dx: 0, dy: -17, precise: true)
                screen.frame(Self.size, scale: 1, time: Double(step) / 60)
            }
            settle(screen, at: 0.9)
            let painted = screen.painter.cellsPainted
            screen.frame(Self.size, scale: 1, time: 1)
            XCTAssertEqual(screen.painter.cellsPainted, painted)
            XCTAssertTrue(loom_image_show(id, 1, 1, [1, 2, 3, 255], 4))
            screen.frame(Self.size, scale: 1, time: 1.1)
            XCTAssertEqual(screen.painter.cellsPainted > painted, keeps)
            return names.sorted()
        }
        XCTAssertEqual(try requests(keeps: true), try requests(keeps: false))
    }

    func testAPhotoThatIsNotReadyIsPaintedAgainUntilItIs() throws {
        let screen = try open("Image(\"p\\(it)\").contentMode(\"fill\").fillWidth().fillHeight()", keeps: true), before = loom_record_count()
        let id = loom_image_create()
        defer { loom_image_close(id) }
        screen.images.host = { _, _ in HostPicture(id: id) }
        settle(screen, at: 0)
        let painted = screen.painter.cellsPainted
        settle(screen, at: 0.05)
        XCTAssertEqual(screen.painter.cellsPainted, painted)
        XCTAssertEqual(loom_record_count(), before)
        XCTAssertTrue(loom_image_show(id, 1, 1, [1, 2, 3, 255], 4))
        settle(screen, at: 0.1)
        XCTAssertGreaterThan(loom_record_count(), before)
    }

    func testKeptCellsAreFreedWithTheirScreen() throws {
        let before = loom_record_count()
        try autoreleasepool {
            let screen = try open(Self.tiles[0], keeps: true)
            settle(screen, at: 0)
            XCTAssertGreaterThan(loom_record_count(), before)
        }
        XCTAssertEqual(loom_record_count(), before)
    }
}

#if !canImport(ObjectiveC)
private func autoreleasepool(_ body: () throws -> Void) rethrows { try body() }
#endif
