@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
import XCTest

final class ProbeTests: XCTestCase {
    private static var frame: ((Double) -> Void)?
    private static var step: ((Int) -> Bool)?
    private let grid = """
    state columns = 3
    ScrollView {
        LazyGrid(columns: columns, spacing: 2) {
            for n in range(240) key n {
                ZStack(alignment: .bottomTrailing) {
                    ZStack { Rect().fill(n % 2 == 0 ? "red" : "accent").fillWidth().fillHeight() }.clip()
                    if n % 3 == 0 { Text("0:\\(n)").font(size: 9).color(.white) }
                }.frame(width: "100%").aspect(1).cornerRadius(6)
            }
        }
    }.fillWidth().fillHeight().background(.background)
    """

    private func play(_ steps: Int, reuses: Bool, tall: Bool = false, to file: String) throws {
        let size = CGSize(width: 240, height: tall ? 1000 : 320), screen = try Screen(document: LoomCompiler.compile(grid), title: "", size: size, state: [:])
        var time = 0.0
        screen.painter.reusesRows = reuses
        screen.clock.uptime = { time }
        Self.frame = { screen.frame(size, scale: $0, time: time) }
        Self.step = { step in
            guard step < steps else { return false }
            time = Double(step + 1) / 120
            if step == 0 { screen.finishOpening(); if let e = self.find(screen.runtime.root) { screen.painter.pulses.begin(e, from: 1, at: time) } }
            if step == 16 { screen.change(0.15) { $0.set("columns", .int(5)) } }
            if step >= 1, step < 28 { screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: step % 5 == 4 ? 9 : -23, precise: true) }
            if step == steps - 1 { print("REPLAYED", steps, screen.painter.replayed) }
            return true
        }
        XCTAssertTrue(loom_host_capture(file, 240, tall ? 1000 : 320, 2, { _, _, scale, _ in ProbeTests.frame?(Double(scale)) }, { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { ProbeTests.step?(Int($0)) ?? false }))
    }

    private func find(_ e: Element) -> Element? { e.kind == .rect ? e : e.children.lazy.compactMap { self.find($0) }.first }

    func testPulse() throws {
        let dir = ProcessInfo.processInfo.environment["PROBE"]!
        for steps in [16, 17, 18, 19, 20, 21, 22, 23, 24, 26, 28, 30, 32] {
            try play(steps, reuses: true, to: "\(dir)/\(steps)-pr.png")
            try play(steps, reuses: true, tall: true, to: "\(dir)/\(steps)-tall.png")
        }
    }
}
