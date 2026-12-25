#if LOOM_PORTABLE
@testable import LoomDesktop
import LoomCompiler
import LoomCore
@testable import LoomUI
import XCTest

final class LandProbeTests: XCTestCase {
    func testTrace() throws {
        let previous = (LoomStandardLibrary.reduceMotionOverride, LoomView.makeSurface)
        addTeardownBlock { (LoomStandardLibrary.reduceMotionOverride, LoomView.makeSurface) = previous }
        LoomStandardLibrary.reduceMotionOverride = false
        DesktopStage.install()
        let parts: [(String, String, String)] = [
            ("plain", "Rect().fill(\"card\")", ""), ("round", "Rect().fill(\"card\")", ".cornerRadius(999)"),
            ("opacity", "Rect().fill(\"card\")", ".opacity(1.5)"), ("border", "Rect().fill(\"card\")", ".border(\"#00ff00\", 2)"),
            ("shadow", "Rect().fill(\"card\")", ".shadow(radius: 8, y: 2)"), ("sides", "Rect().fill(\"card\")", ".border(\"#00ff00\", top: 2, leading: 3, bottom: 4)"),
            ("blur", "Rect().fill(\"card\")", ".blur(4)"), ("turned", "Rect().fill(\"card\")", ".offset(x: 5, y: 3).scale(1.5).rotation(30)"),
            ("path", "Path(\"M0 0 L40 0 L40 40 Z\")", ".foreground(\"#ff0000\").stroke(end: 0.5)"),
            ("own", "Rect().fill(\"card\")", ".cornerRadius(999).animation(duration: 0.5)"), ("color", "Rect().fill(\"card\")", ".colorAnimation(duration: 0.3)"),
            ("keyframes", "Rect().fill(\"card\")", ".keyframes(opacity: [1, 0.2], cornerRadius: [0, 20], duration: 0.7)"),
            ("changing", "Rect().fill(on ? \"#ff0000\" : \"#0000ff\")", ".opacity(on ? 0.2 : 1)")
        ]
        let orders = ["change land", "land change", "change draw land", "change draw change land", "change draw land change", "change layout land", "layout land change layout", "change draw land draw change", "change layout land change", "change draw jump land", "jump land", "change land land", "change draw land layout change layout"]
        var out = ""
        for (name, part, modifiers) in parts {
            for order in orders { for early in [true, false] {
                let source = """
                state on = false
                on turn() { withAnimation(1) { on = !on } }
                on jump() { on = !on }
                ZStack(alignment: .topLeading) { HStack(spacing: 0) {
                    Rect().frame(width: on ? 60 : 10, height: 10)
                    ZStack { \(part).fillWidth().fillHeight()\(modifiers).id("glass") }.frame(width: on ? 90 : 40, height: on ? 60 : 40)
                    Rect().fill("#00ff00").frame(width: 20, height: 20).id("other")
                } }.fillWidth().fillHeight()
                """
                let view = LoomView(document: try LoomCompiler.compile(source), frame: CGRect(x: 0, y: 0, width: 300, height: 300))
                let screen = try XCTUnwrap(view.surface as? Screen)
                screen.clock.uptime = { 1 }
                var time = 0.0
                func draw(_ observes: Bool = true) throws {
                    screen.frame(view.frame.size, scale: 1, time: time)
                    guard observes else { return }
                    for id in ["glass", "other"] {
                        let e = try XCTUnwrap(view.element(id: id)), a = screen.painter.animations
                        out += "\(name)|\(order) \(early ? "observed" : "unseen")|\(time)|\(id)|\(a.covers(e)) \(a.moves(e)) \(a.slides(e)) \(a.displaces(e)) \(a.slid(e))|\(screen.painter.shown(e))\n"
                    }
                }
                try draw(early)
                time = 1
                for step in order.split(separator: " ") {
                    switch step {
                    case "change": XCTAssertTrue(view.runtime.handle("turn", []))
                    case "jump": XCTAssertTrue(view.runtime.handle("jump", []))
                    case "land": view.removeLayerAnimations(id: "glass")
                    case "layout": _ = screen.session.layout(in: view.frame.size)
                    default: try draw(early); time += 0.4
                    }
                }
                for _ in 0..<6 { try draw(); time += 0.3 }
            } }
        }
        try out.write(toFile: try XCTUnwrap(ProcessInfo.processInfo.environment["LAND_TRACE"]), atomically: true, encoding: .utf8)
    }
}
#endif
