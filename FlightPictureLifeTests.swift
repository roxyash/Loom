@testable import LoomDesktop
import CLoomHost
import Foundation
import LoomCompiler
import LoomCore
import XCTest

final class FlightPictureLifeTests: XCTestCase {
    private static let size = CGSize(width: 400, height: 400)
    private static var stage: (() -> Void)?
    private static var advance: ((Int) -> Bool)?
    private var folder = URL(fileURLWithPath: "/")
    private var reduceMotion: Bool?

    override func setUpWithError() throws {
        reduceMotion = LoomStandardLibrary.reduceMotionOverride
        LoomStandardLibrary.reduceMotionOverride = false
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let devkit = (0..<4).reduce(URL(fileURLWithPath: #filePath)) { path, _ in path.deletingLastPathComponent() }
        for name in ["photo.png", "other.png"] {
            try FileManager.default.copyItem(at: devkit.appendingPathComponent("media/fixtures/sample.png"), to: folder.appendingPathComponent(name))
        }
        try #"{"photo": "photo.png", "other": "other.png"}"#.write(to: folder.appendingPathComponent("media.json"), atomically: true, encoding: .utf8)
    }

    override func tearDown() {
        LoomStandardLibrary.reduceMotionOverride = reduceMotion
        (Desktop.layers, Desktop.screen, Desktop.back) = ([], nil, nil)
        try? FileManager.default.removeItem(at: folder)
    }

    private func screen(_ name: String, _ source: String) throws -> Screen {
        let file = folder.appendingPathComponent(name + ".loom")
        try source.write(to: file, atomically: true, encoding: .utf8)
        let made = try Screen(Options([file.path, "--media", folder.appendingPathComponent("media.json").path]))
        made.clock.uptime = { 0 }
        return made
    }

    private func present(_ time: Double) {
        Desktop.arrange(in: Self.size, scale: 1, time: time)
        Desktop.screen?.frame(Self.size, scale: 1, time: time)
    }

    private func pixels(_ id: UInt32) -> [UInt8] {
        let count = Int(loom_image_width(id)) * Int(loom_image_height(id)) * 4
        var bgra = [UInt8](repeating: 0, count: count)
        XCTAssertTrue(loom_image_copy(id, &bgra, count))
        return bgra
    }

    private func capture(advance: @escaping (Int) -> Bool = { _ in false }, _ body: @escaping () -> Void = {}) {
        let file = folder.appendingPathComponent("out.png")
        (Self.stage, Self.advance) = (body, advance)
        defer { (Self.stage, Self.advance) = (nil, nil) }
        XCTAssertTrue(loom_host_capture(file.path, 400, 400, 1, { _, _, _, _ in FlightPictureLifeTests.stage?() }, { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { FlightPictureLifeTests.advance?(Int($0)) ?? false }))
    }

    private static let page = """
    state shown = false
    ZStack(alignment: .topLeading) {
        if shown { Rect().fill("#00ff00").frame(width: 60, height: 60).flightTarget("photo", hold: 0.3) }
    }.frame(width: 400, height: 400, alignment: .topLeading)
    """

    private static let card = """
    meta presentation = "modal"
    meta width = 300
    meta height = 100
    ZStack(alignment: .topLeading) { Image("photo").frame(width: 80, height: 60).flightSource("photo") }
    """

    private func openCard() throws -> Screen {
        let content = try screen("card", Self.card)
        try Desktop.show(content, from: XCTUnwrap(Desktop.layers.first).document)
        try XCTUnwrap(Desktop.card).window.clock.uptime = { 0 }
        return content
    }

    func testAPictureInTheAirOutlivesTheCardItCameFrom() throws {
        capture()
        let page = try screen("page", Self.page)
        Desktop.begin(with: Desktop.Layer(document: page, card: nil))
        weak var gone: Screen?
        var closed: [UInt32] = [], before: [UInt8] = [], id: UInt32 = 0, time = 0.0, steps: [String] = [], next: Screen?
        func open() throws {
            let content = try openCard()
            gone = content
            content.images.close = { closed.append($0); loom_image_close($0) }
        }
        func fly() throws {
            let content = try XCTUnwrap(gone), photo = try XCTUnwrap(content.images.picture("photo"))
            XCTAssertEqual(loom_image_state(photo), 1)
            XCTAssertTrue(content.launchFlight("photo", parks: true))
            id = try XCTUnwrap(Desktop.screen?.flights?.held.first).id
            XCTAssertNotEqual(id, photo)
            before = pixels(id)
            XCTAssertTrue(before.contains { $0 != 0 }, "the snapshot has the photo")
            XCTAssertTrue(Desktop.close(content))
        }
        func check() throws {
            XCTAssertNil(gone)
            XCTAssertEqual(closed.count, 1)
            XCTAssertFalse(closed.contains(id))
            next = try screen("next", #"VStack { Image("photo"); Image("other") }"#)
            XCTAssertEqual(next?.images.handles.count, 2)
            XCTAssertFalse(next?.images.handles.values.contains(id) == true)
            XCTAssertEqual(page.flights?.held.first?.id, id)
            XCTAssertEqual(pixels(id), before)
        }
        capture(advance: { step in
            time += 0.1
            do {
                switch step {
                case 0: try open()
                case 1: break
                case 2: try fly()
                case 3: try check()
                case 4: page.runtime.set("shown", .bool(true))
                case 5: XCTAssertTrue(page.isFlightLanding("photo"))
                default: return false
                }
                steps.append("\(step)")
            } catch {
                XCTFail("\(step): \(error)")
                return false
            }
            return true
        }) { self.present(time) }
        XCTAssertEqual(steps.count, 6)
    }

    func testAFlightFreedAfterItsWindowKeepsThePicturesOfTheNextWindow() throws {
        capture()
        func leave() throws -> UInt32 {
            let page = try screen("page", "ZStack { Rect().fill(\"#ff0000\").frame(width: 80, height: 60).flightSource(\"photo\") }")
            Desktop.screen = page
            page.frame(Self.size, scale: 1, time: 0)
            XCTAssertTrue(page.launchFlight("photo", parks: true))
            let flying = try XCTUnwrap(page.flights?.held.first).id
            capture()
            let photo = loom_image_open(folder.appendingPathComponent("photo.png").path)
            XCTAssertEqual(photo, flying)
            Desktop.screen = nil
            return photo
        }
        let photo = try leave()
        XCTAssertNotEqual(loom_image_open(folder.appendingPathComponent("other.png").path), photo, "the late flight closed the picture of the next window")
    }
}
