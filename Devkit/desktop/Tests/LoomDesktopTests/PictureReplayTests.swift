@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
import XCTest

final class PictureReplayTests: XCTestCase {
    private struct Film {
        let size: CGSize
        let scale: Float
        let frame: (Double) -> Void
        let step: (Int) -> Bool
    }

    private final class Pictures {
        var frame = 0
        var wide = false
        private var shown: [Int: (id: UInt32, frame: Int, isWide: Bool)] = [:]

        func picture(_ name: String) -> HostPicture? {
            guard let number = Int(name.dropFirst("film:".count)) else { return nil }
            let known = shown[number], isWide = wide && number == 3
            let id = known?.id ?? loom_image_create()
            if known?.frame != frame || known?.isWide != isWide {
                let (width, height) = isWide ? (16, 6) : (8, 8)
                let pixels = (0..<width * height).flatMap { at -> [UInt8] in
                    [UInt8((at * 7 + frame * 31 + number * 53) % 256), UInt8((at * 3 + frame * 11) % 256), UInt8(number * 30), 255]
                }
                XCTAssertTrue(loom_image_show(id, UInt32(width), UInt32(height), pixels, pixels.count))
            }
            shown[number] = (id, frame, isWide)
            return HostPicture(id: id, next: 1.0 / 60)
        }

        func swap(_ first: Int, _ second: Int) {
            let ids = [first, second].compactMap { shown.removeValue(forKey: $0)?.id }
            ids.forEach { loom_image_close($0) }
            for number in [first, second] { _ = picture("film:\(number)") }
            XCTAssertEqual(Set([first, second].compactMap { shown[$0]?.id }), Set(ids))
        }
    }

    private static var film: Film?

    private func picture(_ film: Film) throws -> Data {
        Self.film = film
        defer { Self.film = nil }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(loom_host_capture(file.path, Float(film.size.width), Float(film.size.height), film.scale, { _, _, scale, _ in PictureReplayTests.film?.frame(Double(scale)) },
                                        { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { PictureReplayTests.film?.step(Int($0)) ?? false }))
        return try Data(contentsOf: file)
    }

    private let source = """
    state rows = []
    state ink = "accent"
    state dim = 0.5
    ScrollView {
        VStack(spacing: 6) {
            for row in rows key row.id {
                HStack(spacing: 8) {
                    if row.id % 3 == 0 { Media("film:\\(row.film)").frame(width: 40, height: 40) }
                    if row.id % 3 == 1 { Media("film:\\(row.film)").tint(ink).frame(width: 40, height: 40) }
                    if row.id % 3 == 2 { Media("film:\\(row.film)").opacity(dim).frame(width: 40, height: 40) }
                    Media("film:\\(row.film)").contentMode("fit").frame(width: 30, height: 40)
                    Text("Row \\(row.id)").font(size: 13)
                }
                .padding(4)
            }
        }
    }
    .fillWidth().fillHeight().id("feed")
    """

    private func feed(steps: Int, scale: Float, reuses: Bool) throws -> (picture: Data, replayed: Int) {
        let size = CGSize(width: 220, height: 300), pictures = Pictures()
        let rows = Value.list((0..<24).map { .record(["id": .int($0), "film": .int($0 % 7)]) })
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: ["rows": rows])
        var time = 0.0
        screen.painter.reusesRows = reuses
        screen.clock.uptime = { time }
        screen.images.host = { name, _ in pictures.picture(name) }
        let picture = try picture(Film(size: size, scale: scale, frame: { screen.frame(size, scale: $0, time: time) }, step: { step in
            guard step < steps else { return false }
            time = Double(step + 1) / 60
            pictures.frame += 1
            screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: step == 22 ? -90 : step == 23 ? 90 : -3, precise: true)
            switch step {
            case 5: pictures.wide = true
            case 9: screen.change(0) { $0.set("ink", "red") }
            case 13: screen.change(0) { $0.set("dim", 0.25) }
            case 17: pictures.swap(1, 2)
            default: break
            }
            return true
        }))
        return (picture, screen.painter.replayed)
    }

    func testReplayedRowsShowTheNextFrameOfTheirPictures() throws {
        for scale in [Float(1), 2] {
            for steps in [3, 6, 7, 10, 11, 14, 15, 18, 19, 23, 24, 25, 28] {
                let painted = try feed(steps: steps, scale: scale, reuses: false), replayed = try feed(steps: steps, scale: scale, reuses: true)
                XCTAssertEqual(painted.replayed, 0)
                XCTAssertGreaterThan(replayed.replayed, 0)
                XCTAssertEqual(replayed.picture, painted.picture, "step \(steps) at \(scale)x")
            }
        }
    }
}
