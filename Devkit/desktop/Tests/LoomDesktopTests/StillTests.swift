@testable import LoomDesktop
import CLoomHost
import XCTest

final class StillTests: XCTestCase {
    private typealias FrameAction = (_ screen: Screen, _ late: UInt32, _ frame: Int) -> Void

    private let rest = Array(repeating: ["--wait", "0.1"], count: 4).flatMap { $0 }
    private var asked: [String] = []

    private func asks(_ name: String) -> Int { asked.filter { $0 == name }.count }

    private func picture(_ pixel: [UInt8]?) -> UInt32 {
        let id = loom_image_create()
        if let pixel { show(pixel, as: id) }
        return id
    }

    private func show(_ pixel: [UInt8], as id: UInt32) { _ = loom_image_show(id, 1, 1, pixel, pixel.count) }

    private func part(_ picture: String, _ mark: String = "", _ style: String = "") -> String {
        "ZStack { Image(\"\(picture)\").frame(width: 20, height: 20)\(mark) }.frame(width: 40, height: 40)\(style)"
    }

    private func row(_ parts: String...) -> String { "HStack(spacing: 0) { \((parts + [part("sticker")]).joined(separator: "; ")) }" }

    private func shot(_ source: String, _ steps: [String], rests: Bool = true, late: [UInt8]? = nil, _ act: @escaping FrameAction = { _, _, _ in }) throws -> Data {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let page = folder.appendingPathComponent("page.loom"), file = folder.appendingPathComponent("shot.png")
        try source.write(to: page, atomically: true, encoding: .utf8)
        let options = try Options([page.path, "--size", "120x60", "--scale", "1", "--shot", file.path] + steps)
        let screen = try Screen(options), photo = picture([255, 0, 0, 255]), late = picture(late)
        asked = []
        screen.images.host = { [unowned self, unowned screen] name, _ in
            asked.append(name)
            switch name {
            case "photo": return HostPicture(id: photo)
            case "late": return HostPicture(id: late)
            case "sticker":
                if !rests { screen.painter.art = nil }
                act(screen, late, asks("sticker"))
                return HostPicture(id: photo, next: 1.0 / 60)
            default: return nil
            }
        }
        XCTAssertTrue(try Desktop.run(screen, options))
        return try Data(contentsOf: file)
    }

    private func check(_ page: String, _ steps: [String] = [], changes: Bool = true, late: [UInt8]? = nil, line: UInt = #line, _ act: @escaping FrameAction = { _, _, _ in }) throws {
        let painted = try shot(page, rest + steps, rests: false, late: late, act)
        XCTAssertEqual(asks("photo"), asks("sticker"), line: line)
        let replayed = try shot(page, rest + steps, late: late, act)
        XCTAssertLessThan(asks("photo"), asks("sticker"), line: line)
        XCTAssertEqual(replayed, painted, line: line)
        if changes { XCTAssertNotEqual(replayed, try shot(page, rest, late: late), line: line) }
    }

    func testAPartRestsBesideAPartThatKeepsMoving() throws {
        let gradient = "; Circle().gradient(colors: [\"#ff0000\", \"#0000ff\"], angle: 90).frame(width: 30, height: 30)"
        let icon = "; Image(\"gone\").frame(width: 8, height: 8)"
        let label = "; Text(\"Ag\").color(.accent).background(\"#00000080\")"
        for (mark, style) in [("", ""), (gradient, ""), (icon, ""), (label, ".background(.surface).cornerRadius(8).clip()"), (label, ".border(.accent, 2)")] {
            try check(row(part("photo", mark, style)), changes: false)
        }
    }

    func testAChangedPartIsPaintedAgainAmongPartsThatRest() throws {
        let shadow = ".background(\"#ffffff\").shadow(color: \"#ff0000\", radius: 24, y: 0, opacity: 1)"
        let color = "; Rect().fill(on ? \"#00ff00\" : \"#0000ff\").frame(width: 8, height: 8)"
        for change in [color, color + ".animation(duration: 0.05)", "; if on { Rect().fill(\"#00ff00\").frame(width: 8, height: 8).opacity(0.5) }"] {
            try check("state on = false\n" + row(part("photo", "", shadow), part("other", change) + ".id(\"flip\").onTap { on = true }"), ["--tap", "flip"] + rest)
        }
    }

    func testAViewAtRestKeepsItsPlaceForTheNextAnimation() throws {
        for change in [".scale(on ? 0.5 : 1)", ".background(on ? \"#00ff00\" : \"#0000ff\")", ".frame(width: on ? 30 : 10, height: 10)"] {
            let view = "; Rect().frame(width: 20, height: 20)\(change).animation(duration: 0.4, curve: \"linear\")"
            try check("state on = false\n" + row(part("photo", view) + ".id(\"flip\").onTap { on = true }"), ["--tap", "flip", "--wait", "0.2"])
        }
    }

    func testAPartFollowsWhatChangesAroundIt() throws {
        let bar = "Rect().fill(\"#00ff00\").frame(width: 40, height: on ? 10 : 4)"
        for (style, above) in [(".color(on ? \"#00ff00\" : \"#0000ff\")", ""), ("", bar), (".padding(on ? 3 : 0).background(on ? \"#00ff00\" : \"#0000ff\")", ""), (".scale(on ? 0.5 : 1)", ""), (".opacity(on ? 0.5 : 1)", "")] {
            try check("""
            state on = false
            VStack(spacing: 0) {
                \(above)
                \(row(part("photo", "; Text(\"Ag\")"))).id("flip").onTap { on = true }
            }\(style)
            """, ["--tap", "flip"] + rest)
        }
    }

    func testAPartFollowsThePointerASelectionAndTheTheme() throws {
        let word = part("photo", "; Text(\"word\").selectable()")
        try check(row(part("photo"), part("other", "", ".hoverColor(\"#00ff00\").onTap {}")), ["--hover", "44,30"] + rest)
        try check(row(word), ["--select", "40,30,40,30,2"] + rest)
        try check(row(word), rest) { screen, _, frame in
            if frame == 4 { DispatchQueue.main.async { screen.repaint(dark: true) } }
        }
    }

    func testAPartShowsAPictureThatArrivesOrChangesLate() throws {
        for first in [nil, [0, 0, 255, 255]] as [[UInt8]?] {
            try check(row(part("photo"), part("late")), rest + rest, late: first) { [unowned self] _, late, frame in
                if frame == 5 { show([0, 255, 0, 255], as: late) }
            }
            XCTAssertLessThan(asks("late"), asks("sticker"))
        }
    }

    func testAScrolledPartIsPaintedAtItsNewPlaceAndAfterItWasOutOfSight() throws {
        let parts = (1...3).map { part($0 == 1 ? "photo" : "other", "; Rect().fill(\"#00\($0 * 3)0ff\").frame(width: 8, height: 8)") }.joined(separator: "; ")
        let page = row("ScrollView { VStack(spacing: 0) { \(parts) } }.frame(width: 40, height: 60)")
        try check(page, ["--scroll", "20,20,0,-10"] + rest)
        try check(page, ["--scroll", "20,20,0,-60"] + rest + ["--scroll", "20,20,0,60"] + rest, changes: false)
    }

    func testAPartRestsBesideAViewThatFades() throws {
        func page(_ shows: String, _ seconds: Int, inside: Bool = false) -> String {
            let fading = "; if \(shows) { Rect().fill(\"#00ff00\").frame(width: 8, height: 8).transition(\"fade/\(seconds)/linear|fade/\(seconds)/linear\") }"
            return "state on = false\n" + row(part("photo", inside ? fading : ""), part("other", inside ? "" : fading) + ".id(\"flip\").onTap { on = true }")
        }
        let steps = ["--tap", "flip"] + rest
        for shows in ["on", "!on"] {
            for inside in [false, true] { try check(page(shows, 1, inside: inside), steps + ["--wait", "1"] + rest) }
            var counts: [Int] = []
            let fading = try shot(page(shows, 1000), rest + steps) { [unowned self] _, _, _ in counts.append(asks("photo")) }
            XCTAssertNotEqual(fading, try shot(page(shows, 0), rest + steps))
            XCTAssertEqual(counts.last, counts.suffix(4).first)
        }
    }

    func testAPartRestsBesideAViewThatIsPaintedInAnotherWay() throws {
        let change = "; if on { Rect().fill(\"#00ff00\").frame(width: 8, height: 8) } else { Circle().fill(\"#0000ff\").frame(width: 8, height: 8) }"
        for style in [".preventsCapture()", ".layoutDirection(.rightToLeft)", ".glass()", ".rotation(20)", ".blur(1)", ".opacity(0.5)"] {
            try check("state on = false\n" + row(part("photo"), part("other", change, style) + ".id(\"flip\").onTap { on = true }"), ["--tap", "flip"] + rest)
        }
        try check(row(part("photo"), "ZStack { Image(\"rest\").hoverImage(\"icon.over\").frame(width: 20, height: 20) }.frame(width: 40, height: 40).onTap {}"), ["--hover", "60,30"] + rest)
    }

    func testAGradientThatWasLeftOutIsPaintedOnceThereIsRoomForIt() throws {
        func conic(_ start: Double) -> String { "Rect().frame(width: 8, height: 8).gradient(type: \"conic\", colors: [\"#ff0000\", \"#0000ff\"], startAngle: \(start))" }
        let many = (1...128).map { conic(0.01 * Double($0)) }.joined(separator: "; ")
        try check("""
        state on = false
        ZStack {
            if !on { ZStack { \(many) }.frame(width: 120, height: 60) }
            \(row(part("photo"), part("other", "; " + conic(0)))).id("flip").onTap { on = true }
        }.frame(width: 120, height: 60)
        """, ["--tap", "flip"] + rest)
    }

    func testAPartIsKeptOnlyInPlaceAndFromFrameToFrame() {
        let still = Still(Canvas(), .everywhere, from: .max, at: 1)
        XCTAssertTrue(still.shows(Canvas(), .everywhere))
        XCTAssertFalse(still.shows(Canvas(), .nowhere))
        let changes: [(inout Canvas) -> Void] = [
            { $0.t.tx = 1 }, { $0.alpha = 0.5 }, { $0.pressFactor = 0.9 }, { $0.scale = 2 }, { $0.fade = 0.5 }, { $0.viewport = Affine() },
            { $0.clips = [RoundedClip(rect: .zero, radii: Radii(4))] },
        ]
        for change in changes {
            var canvas = Canvas()
            change(&canvas)
            XCTAssertFalse(still.shows(canvas, .everywhere))
        }
        XCTAssertTrue(still.isKept(before: 2))
        XCTAssertFalse(still.isKept(before: 3))
        still.keep(Canvas(), .everywhere, from: .max, at: 2)
        XCTAssertFalse(still.isKept(before: 3))
        still.keep(Canvas(), .nowhere, from: nil, at: 3)
        XCTAssertTrue(still.isKept(before: 4))
    }
}
