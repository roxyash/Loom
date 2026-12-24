#if os(Linux) || os(Windows)
@testable import LoomDesktop
@testable import Loom2D
import LoomCompiler
import LoomCore
import XCTest

// Local check only: a Text with keyframe letters inside Physics is drawn once.
final class LetterKeyframesPhysicsCheckTests: XCTestCase {
    private let size = CGSize(width: 320, height: 240)
    override func setUp() { prepareDesktopText() }

    private func page(_ text: String, _ track: String = "", letters: String = ".letters()", jump: Bool = false) -> String {
        """
        import p2d
        Physics {
            VStack(align: .leading) {
                Text("\(text)").font(size: 20).color("#101010").frame(width: 240)\(letters)\(track).id("title")\(jump ? ".onTap { p2d.jump(\"title\") }" : "")
            }.padding(40)
        }.frame(width: 320, height: 240).background("#ffffff")
        """
    }

    private func screen(_ source: String) throws -> Screen {
        let screen = try Screen(document: try LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.clock.uptime = { 0 }
        return screen
    }

    private func shot(_ source: String, name: String? = nil, _ steps: [String] = []) throws -> Data {
        let screen = try Screen(document: try LoomCompiler.compile(source), title: "", size: size, state: [:])
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Desktop.run(screen, Options(["k.loom", "--shot", file.path] + steps)))
        let data = try Data(contentsOf: file)
        if let name, let dir = ProcessInfo.processInfo.environment["CHECK_PICTURES"] { try data.write(to: URL(fileURLWithPath: dir + "/" + name + ".png")) }
        return data
    }

    // The same string for the whole track, so the picture doesn't depend on the clock.
    private let track = ".keyframes(text: [\"KEYS\", \"KEYS\"], duration: 1, since: 0, repeat: true)"

    func testKeyframeLettersAtRestAreDrawnOnce() throws {
        let keys = try shot(page("WWW", track), name: "keyframes-rest")
        XCTAssertEqual(keys, try shot(page("KEYS"), name: "plain-keys"))
        XCTAssertNotEqual(keys, try shot(page("WWW"), name: "plain-www"))
    }

    func testKeyframeLettersDuringAJumpAreDrawnOnce() throws {
        let steps = ["--tap", "title", "--wait", "0.03", "--wait", "0.03", "--wait", "0.03"]
        let keys = try shot(page("WWW", track, jump: true), name: "keyframes-jump", steps)
        XCTAssertEqual(keys, try shot(page("KEYS", jump: true), name: "plain-keys-tappable"))
        XCTAssertNotEqual(try shot(page("WWW", jump: true), name: "www-jump", steps), try shot(page("WWW", jump: true)))
    }

    func testWhatPhysicsHoldsWhileKeyframesPlay() throws {
        let screen = try screen(page("WWW", track))
        screen.frame(size, scale: 1, time: 0.1)
        screen.physicsSimulation?.perform("p2d.jump", [.string("title")])
        screen.frame(size, scale: 1, time: 0.15)
        screen.frame(size, scale: 1, time: 0.2)
        let title = try XCTUnwrap(screen.element(withId: "title"))
        XCTAssertEqual(screen.painter.shown(title).look.letters?.text, "KEYS")
        print("CHECK flight while keyframes play:", try XCTUnwrap(screen.painter.bodies).flight(of: title) != nil, "bodies", screen.physicsSimulation?.letterBodies ?? -1)
    }
}
#endif
