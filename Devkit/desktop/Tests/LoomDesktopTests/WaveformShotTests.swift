@testable import LoomDesktop
import LoomCompiler
import XCTest

final class WaveformShotTests: XCTestCase {
    private let bars = "bars: [\"width\": 4, \"gap\": 2, \"min\": 2, \"max\": 16, \"radius\": 0]"

    private func shot(_ parts: String) throws -> Data {
        let body = "ZStack(alignment: .topLeading) { \(parts) }.frame(width: 60, height: 20)"
        let screen = try Screen(document: LoomCompiler.compile(body), title: "", size: CGSize(width: 60, height: 20), state: [:])
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Desktop.run(screen, Options(["waveform.loom", "--shot", file.path])))
        return try Data(contentsOf: file)
    }

    private func bar(_ color: String, x: Int, width: Int = 4, y: Double, height: Double, radius: Int = 0) -> String {
        "Rect().background(\(color)).cornerRadius(\(radius)).frame(width: \(width), height: \(height)).offset(x: \(x), y: \(y))"
    }

    func testEveryPeakIsOneCentredBarWithTheGivenMetrics() throws {
        let drawn = try shot([bar(".red", x: 0, y: 9, height: 2), bar(".red", x: 6, y: 6, height: 8), bar(".red", x: 12, y: 2, height: 16)].joined(separator: "; "))
        XCTAssertEqual(try shot("Waveform([0, 0.5, 1], color: .red, \(bars)).frame(width: 60, height: 20)"), drawn)
    }

    func testBarsWithoutMetricsHaveTheDefaultOnes() throws {
        let drawn = try shot([bar(".accent", x: 0, width: 2, y: 4.5, height: 11, radius: 1), bar(".accent", x: 3, width: 2, y: 9, height: 2, radius: 1)].joined(separator: "; "))
        XCTAssertEqual(try shot("Waveform([1, 0]).frame(width: 60, height: 20)"), drawn)
    }

    func testTheRangeAndThePlayheadAreInPoints() throws {
        let drawn = try shot([bar(".blue", x: 0, y: 2, height: 16), bar(".green", x: 6, y: 2, height: 16), bar(".green", x: 12, width: 2, y: 2, height: 16),
                              bar(".red", x: 14, width: 2, y: 2, height: 16), bar(".blue", x: 18, y: 2, height: 16)].joined(separator: "; "))
        XCTAssertEqual(try shot("Waveform([1, 1, 1, 1], from: 6, to: 18, progress: 14, color: .red, outside: .blue, played: .green, \(bars)).frame(width: 60, height: 20)"), drawn)
    }
}
