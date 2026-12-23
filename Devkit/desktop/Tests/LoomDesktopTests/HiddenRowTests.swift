@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
import XCTest

final class HiddenRowTests: XCTestCase {
    private static var film: (frame: (Double) -> Void, step: (Int) -> Bool)?

    private func play(_ steps: Int, reuses: Bool) throws -> Data {
        let source = """
        state rows = []
        state open = -1
        VStack(spacing: 4) {
            for row in rows key row {
                HStack(spacing: 6) {
                    Rect().fill(open == row ? "#0000ff" : "#ff0000").frame(width: 40, height: 20)
                    Text("Row \\(row)").font(size: 13)
                }
                .opacity(open == row ? 1 : 0)
            }
        }
        """
        let size = CGSize(width: 200, height: 200)
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: ["rows": .list([.int(0), .int(1), .int(2)])])
        var time = 0.0
        screen.painter.reusesRows = reuses
        screen.clock.uptime = { time }
        Self.film = ({ screen.frame(size, scale: $0, time: time) }, { step in
            guard step < steps else { return false }
            time = Double(step + 1) / 60
            if step == 3 { screen.change(0.3) { $0.set("open", .int(1)) } }
            return true
        })
        defer { Self.film = nil }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(loom_host_capture(file.path, 200, 200, 2, { _, _, scale, _ in HiddenRowTests.film?.frame(Double(scale)) },
                                        { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { HiddenRowTests.film?.step(Int($0)) ?? false }))
        return try Data(contentsOf: file)
    }

    func testAHiddenRowThatAppears() throws {
        for steps in [3, 5, 8, 12, 16, 24] {
            let plain = try play(steps, reuses: false), kept = try play(steps, reuses: true)
            print("HIDDEN", steps, plain == kept)
            if steps == 12 {
                print("PLAIN", plain.base64EncodedString())
                print("KEPT", kept.base64EncodedString())
            }
        }
    }
}
