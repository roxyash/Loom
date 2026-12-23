@testable import LoomDesktop
import CLoomHost
import XCTest

final class StillTests: XCTestCase {
    private let rest = Array(repeating: ["--wait", "0.1"], count: 4).flatMap { $0 }
    private var asked: [String] = []

    private func host(_ screen: Screen) {
        let pixel: [UInt8] = [255, 0, 0, 255], id = loom_image_create()
        _ = loom_image_show(id, 1, 1, pixel, pixel.count)
        addTeardownBlock { loom_image_close(id) }
        screen.images.host = { [unowned self] name, _ in
            asked.append(name)
            guard name.hasPrefix("photo") || name.hasPrefix("sticker") else { return nil }
            return HostPicture(id: id, next: name.hasPrefix("sticker") ? 1.0 / 60 : nil)
        }
    }

    private func part(_ picture: String, _ mark: String = "") -> String {
        "ZStack { Image(\"\(picture)\").frame(width: 20, height: 20)\(mark) }.frame(width: 40, height: 40)"
    }

    private func shot(_ source: String, _ steps: [String] = []) throws -> Data {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let page = folder.appendingPathComponent("page.loom"), file = folder.appendingPathComponent("shot.png")
        try source.write(to: page, atomically: true, encoding: .utf8)
        let options = try Options([page.path, "--size", "120x60", "--scale", "1", "--shot", file.path] + steps)
        let screen = try Screen(options)
        host(screen)
        asked = []
        XCTAssertTrue(try Desktop.run(screen, options))
        return try Data(contentsOf: file)
    }

    private func asks(_ name: String) -> Int { asked.filter { $0 == name }.count }

    func testAPartRestsBesideAPartThatKeepsMoving() throws {
        let page = "HStack(spacing: 0) { \(part("photo:1")); \(part("sticker:2")) }"
        let rested = try shot(page, rest)
        XCTAssertLessThan(asks("photo:1"), asks("sticker:2"))
        XCTAssertEqual(rested, try shot(page))
    }

    func testAChangedPartIsPaintedAgainAmongPartsThatRest() throws {
        let flip = "; Rect().fill(on ? \"#00ff00\" : \"#0000ff\").frame(width: 8, height: 8)"
        let page = { (on: Bool) in
            """
            state on = \(on)
            HStack(spacing: 0) {
                \(self.part("photo:1"))
                \(self.part("photo:2", flip)).id("flip").onTap { on = true }
                \(self.part("sticker:3"))
            }
            """
        }
        let changed = try shot(page(false), rest + ["--tap", "flip"] + rest)
        XCTAssertLessThan(asks("photo:1"), asks("sticker:3"))
        XCTAssertEqual(changed, try shot(page(true), ["--tap", "flip"]))
        XCTAssertNotEqual(changed, try shot(page(false)))
    }

    func testAPartWithAnIconThatIsMissingRests() throws {
        let page = "HStack(spacing: 0) { \(part("photo:1", "; Image(\"gone\").frame(width: 8, height: 8)")); \(part("sticker:2")) }"
        let rested = try shot(page, rest)
        XCTAssertLessThan(asks("photo:1"), asks("sticker:2"))
        XCTAssertEqual(rested, try shot(page))
    }

    func testAScrolledPartIsPaintedAtItsNewPlace() throws {
        let parts = (1...3).map { part("photo:\($0)", "; Rect().fill(\"#00\($0 * 3)0ff\").frame(width: 8, height: 8)") }.joined(separator: "; ")
        let page = "HStack(spacing: 0) { ScrollView { VStack(spacing: 0) { \(parts) } }.frame(width: 40, height: 60); \(part("sticker:4")) }"
        let scroll = ["--scroll", "20,20,0,-10"]
        let scrolled = try shot(page, rest + scroll + rest)
        XCTAssertLessThan(asks("photo:1"), asks("sticker:4"))
        XCTAssertEqual(scrolled, try shot(page, scroll + rest))
        XCTAssertNotEqual(scrolled, try shot(page, rest))
    }

    func testAPartWithAGradientRests() throws {
        let gradient = "; Circle().gradient(colors: [\"#ff0000\", \"#0000ff\"], angle: 90).frame(width: 30, height: 30)"
        let page = "HStack(spacing: 0) { \(part("photo:1", gradient)); \(part("sticker:2")) }"
        let rested = try shot(page, rest)
        XCTAssertLessThan(asks("photo:1"), asks("sticker:2"))
        XCTAssertEqual(rested, try shot(page))
    }
}
