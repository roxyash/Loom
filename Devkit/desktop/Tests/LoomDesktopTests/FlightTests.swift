@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
import XCTest

final class FlightTests: XCTestCase {
    private static let size = CGSize(width: 400, height: 400)
    private static var stage: (() -> Void)?
    private var reduceMotion: Bool?

    override func setUp() {
        reduceMotion = LoomStandardLibrary.reduceMotionOverride
        LoomStandardLibrary.reduceMotionOverride = false
    }

    override func tearDown() { LoomStandardLibrary.reduceMotionOverride = reduceMotion }

    private final class Scene {
        let window: Screen
        let documents: [String: Screen]
        var size = FlightTests.size
        var scale = 1.0

        init(_ layout: String, _ documents: [String: String]) throws {
            func screen(_ source: String) throws -> Screen {
                let made = try Screen(document: try LoomCompiler.compile(source), title: "", size: FlightTests.size, state: [:])
                made.clock.uptime = { 0 }
                return made
            }
            window = try screen(layout)
            let all = try documents.mapValues(screen)
            self.documents = all
            for host in [window] + Array(all.values) { host.embedded = { all[$0] } }
        }

        subscript(_ name: String) -> Screen { documents[name]! }

        func frame(_ time: Double) { window.frame(size, scale: scale, time: time) }

        var next: Double? { ([window] + Array(documents.values)).compactMap(\.nextFrame).min() }
        var painterWake: Double? { ([window] + Array(documents.values)).compactMap { $0.painter.wake ?? $0.painter.paced }.min() }
        var isAtRest: Bool { next == nil && painterWake == nil && window.flights?.isIdle != false }
    }

    private static let layout = """
    state composer = true
    state top = 100
    ZStack(alignment: .topLeading) {
        Media("list").frame(width: 400, height: 300).margin(top: top)
        if composer { Media("input").frame(width: 400, height: 60) }
    }.frame(width: 400, height: 400, alignment: .topLeading)
    """

    private static let composer = """
    ZStack(alignment: .topLeading) {
        Rect().fill("#ff0000").cornerRadius(12).frame(width: 200, height: 40).margin(leading: 20, top: 10).flightSource("send").id("field")
    }.frame(width: 400, height: 60, alignment: .topLeading)
    """

    private static let history = """
    state rows = [1]
    state got = []
    ZStack(alignment: .topLeading) {
        VStack(alignment: .leading, spacing: 10) {
            for k in rows key k {
                Rect().fill("#0000ff").frame(width: 120 + k * 10, height: 30).margin(leading: 200)
                    .flightTarget("send", hold: 0.2)
                    .onFlight { got = got + [mergeRecord(landing, ["k": k])] }
                    .id("row\\(k)")
            }
        }
    }.frame(width: 400, height: 300, alignment: .topLeading)
    """

    private func open(_ list: String = history, input: String = composer, layout: String = layout) throws -> Scene {
        let scene = try Scene(layout, ["list": list, "input": input])
        scene.frame(0)
        return scene
    }

    private func rows(_ values: ClosedRange<Int>) -> Value { .list(values.map { .int($0) }) }

    private func landings(_ screen: Screen) -> [LoomRecord] {
        screen.runtime.value(of: "got")?.asList?.compactMap { if case let .record(record) = $0 { return record } else { return nil } } ?? []
    }

    private func numbers(_ record: LoomRecord?, _ names: String...) -> [Double?] { names.map { record?[$0]?.asDouble } }

    private func box(_ value: Value?) -> [Double?] {
        guard case let .record(record)? = value else { return [] }
        return numbers(record, "x", "y", "w", "h")
    }

    private func element(_ id: String, in screen: Screen) throws -> Element {
        var found = screen.runtime.root.style.id == id ? screen.runtime.root : nil
        screen.runtime.root.forEachDescendant { if $0.style.id == id { found = $0 } }
        return try XCTUnwrap(found, id)
    }

    private func shot(_ body: @escaping () -> Void) throws -> Data {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        Self.stage = body
        defer {
            Self.stage = nil
            try? FileManager.default.removeItem(at: file)
        }
        XCTAssertTrue(loom_host_capture(file.path, 400, 400, 1, { _, _, _, _ in FlightTests.stage?() }, { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { _ in false }))
        return try Data(contentsOf: file)
    }

    private func shot(_ source: String) throws -> Data {
        let screen = try Screen(document: try LoomCompiler.compile(source), title: "", size: Self.size, state: [:])
        return try shot { screen.frame(Self.size, scale: 1, time: 0) }
    }

    func testANewTargetInAnotherDocumentCatchesTheFlightWithTheSourceGeometry() throws {
        let scene = try open(), list = scene["list"]
        XCTAssertTrue(scene["input"].launchFlight("send", anchors: ["text": CGPoint(x: 30, y: 35)]))
        XCTAssertTrue(list.isFlightPending("send"))
        scene.frame(0.1)
        XCTAssertTrue(landings(list).isEmpty, "a target present at launch is not a new arrival")
        list.runtime.set("rows", rows(1...2))
        scene.frame(0.2)
        let landing = try XCTUnwrap(landings(list).first)
        XCTAssertEqual(landings(list).count, 1)
        XCTAssertEqual(numbers(landing, "k", "x", "y", "w", "h", "r", "tw", "th", "since"), [2, -180, -130, 200, 40, 12, 140, 30, 0.2])
        XCTAssertEqual(box(landing["snapshot"]), [-180, -130, 200, 40])
        XCTAssertEqual(box(landing["content"]), [0, 0, 140, 30])
        XCTAssertEqual(box(landing["union"]), [0, 0, 140, 30])
        XCTAssertEqual([landing["count"]?.asInt, landing["index"]?.asInt], [1, 0])
        XCTAssertEqual(landing["id"], .string("send"))
        guard case let .record(anchors)? = landing["anchors"], case let .record(text)? = anchors["text"] else { return XCTFail("anchors") }
        XCTAssertEqual(numbers(text, "x", "y"), [-170, -105])
        let ghost = try XCTUnwrap(landing["ghost"]?.asString)
        XCTAssertNotNil(scene.window.flights?.picture(named: ghost))
        XCTAssertFalse(list.isFlightPending("send"))
        XCTAssertTrue(list.isFlightLanding("send"))
        scene.frame(0.39)
        XCTAssertTrue(list.isFlightLanding("send"))
        scene.frame(0.41)
        XCTAssertFalse(list.isFlightLanding("send"))
        XCTAssertNil(scene.window.flights?.picture(named: ghost))
        XCTAssertEqual(landings(list).count, 1)
        XCTAssertTrue(scene.isAtRest)
    }

    func testAllNewTargetsOfOneUpdateShareTheFlight() throws {
        let scene = try open(), list = scene["list"]
        XCTAssertTrue(scene["input"].launchFlight("send"))
        list.runtime.set("rows", rows(1...3))
        scene.frame(0.1)
        let got = landings(list)
        XCTAssertEqual(got.map { $0["k"]?.asInt }, [2, 3])
        XCTAssertEqual(got.map { $0["count"]?.asInt }, [2, 2])
        XCTAssertEqual(got.map { $0["index"]?.asInt }, [0, 1])
        XCTAssertEqual(box(got.first?["union"]), [0, 0, 150, 70])
    }

    func testAContentRectNarrowsTheLandingAndTheUnion() throws {
        let scene = try open(Self.history.replacingOccurrences(of: "hold: 0.2", with: "hold: 0.2, content: [100, 4, 20, 20]"))
        XCTAssertTrue(scene["input"].launchFlight("send"))
        scene["list"].runtime.set("rows", rows(1...3))
        scene.frame(0.1)
        let got = landings(scene["list"])
        XCTAssertEqual(box(got.last?["content"]), [100, 4, 20, 20])
        XCTAssertEqual(box(got.last?["union"]), [100, -36, 20, 60])
    }

    func testAFlightWithoutATargetEndsAfterItsTimeoutAndLeavesNothing() throws {
        let scene = try open()
        weak var picture: FlightPicture?
        XCTAssertTrue(scene["input"].launchFlight("send", parks: true, timeout: 0.1))
        scene.frame(0.05)
        try autoreleasing { picture = try XCTUnwrap(scene.window.flights).held.first }
        XCTAssertNotNil(picture)
        XCTAssertEqual(try XCTUnwrap(scene.next), 0.05, accuracy: 1e-9)
        XCTAssertNil(scene.painterWake, "a waiting flight asks for no frames")
        scene.frame(0.11)
        XCTAssertFalse(scene["input"].isFlightPending("send"))
        XCTAssertEqual(try XCTUnwrap(scene.next), 1.0 / 60, accuracy: 1e-9, "the parked snapshot fades")
        scene.frame(0.2)
        XCTAssertNotNil(picture)
        scene.frame(0.27)
        XCTAssertNil(picture)
        XCTAssertTrue(scene.isAtRest)
    }

    private func autoreleasing(_ body: () throws -> Void) rethrows { try body() }

    func testAParkedSnapshotWaitsAtTheSourceAndGoesWhenATargetTakesOver() throws {
        func drawn(parks: Bool, _ then: (Scene) -> Void) throws -> Data {
            let scene = try open()
            XCTAssertTrue(scene["input"].launchFlight("send", parks: parks))
            scene.window.runtime.set("composer", .bool(false))
            then(scene)
            return try shot { scene.frame(0.1) }
        }
        XCTAssertNotEqual(try drawn(parks: true) { _ in }, try drawn(parks: false) { _ in })
        let caught: (Scene) -> Void = { $0["list"].runtime.set("rows", self.rows(1...2)) }
        XCTAssertEqual(try drawn(parks: true, caught), try drawn(parks: false, caught))
    }

    func testTheSnapshotIsThePictureOfTheSourceAtTheLaunch() throws {
        let scene = try open("""
        state name = ""
        ZStack(alignment: .topLeading) { Image(name).contentMode("stretch").frame(width: 100, height: 20).margin(leading: 7, top: 9) }.frame(width: 400, height: 300, alignment: .topLeading)
        """, input: Self.composer.replacingOccurrences(of: "\"#ff0000\"", with: "color").replacingOccurrences(of: ".cornerRadius(12)", with: "").replacingOccurrences(of: "ZStack", with: "state color = \"#ff0000\"\nZStack"))
        XCTAssertTrue(scene["input"].launchFlight("send"))
        scene["input"].runtime.set("color", .string("#00ff00"))
        scene.window.runtime.set("composer", .bool(false))
        scene["list"].runtime.set("name", .string(LoomFlightRecord.ghostPrefix + "1"))
        let red = "Rect().fill(\"#ff0000\").frame(width: 100, height: 20).margin(leading: 7, top: 109)"
        XCTAssertEqual(try shot { scene.frame(0.1) }, try shot("ZStack(alignment: .topLeading) { \(red) }.frame(width: 400, height: 400, alignment: .topLeading)"))
        scene.frame(1.1)
        XCTAssertEqual(try shot { scene.frame(1.2) }, try shot("ZStack { }.frame(width: 400, height: 400)"), "a ghost of a flight that is over draws nothing")
    }

    func testGlassBackdropsAndBlendsAreDrawnFlatIntoTheSnapshot() throws {
        for look in [".backdrop(\"menu\")", ".backdrop(blur: 10)", ".blend(\"multiply\")", ".rotation(20)", ".blur(4)", ".opacity(0.5)", ".mask(\"circle\")"] {
            let scene = try open(input: Self.composer.replacingOccurrences(of: ".cornerRadius(12)", with: ".cornerRadius(12)" + look))
            XCTAssertTrue(scene["input"].launchFlight("send"), look)
            XCTAssertEqual(scene.window.flights?.held.count, 1, look)
        }
    }

    func testCancelAndReducedMotion() throws {
        let scene = try open(), input = scene["input"]
        XCTAssertFalse(input.launchFlight("missing"))
        XCTAssertNil(scene.window.flights)
        XCTAssertTrue(input.launchFlight("send", parks: true))
        input.cancelFlight("send", animated: false)
        XCTAssertFalse(input.isFlightPending("send"))
        scene.frame(0.1)
        XCTAssertTrue(scene.isAtRest)
        XCTAssertTrue(input.launchFlight("send"))
        XCTAssertTrue(input.launchFlight("send"))
        XCTAssertEqual(scene.window.flights?.held.count, 1, "a new flight replaces the one with its id")
        LoomStandardLibrary.reduceMotionOverride = true
        XCTAssertFalse(input.launchFlight("send"))
        XCTAssertFalse(input.isFlightPending("send"))
    }

    func testCancelEndsALanding() throws {
        let scene = try open()
        XCTAssertTrue(scene["input"].launchFlight("send"))
        scene["list"].runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        scene["input"].cancelFlight("send", animated: true)
        XCTAssertFalse(scene["list"].isFlightLanding("send"))
        scene.frame(0.11)
        XCTAssertTrue(scene.isAtRest)
    }

    func testOnFlightOfARowRunsForATargetInsideAComponent() throws {
        let scene = try open("""
        state rows = [1]
        state got = []
        component Mark(k) { HStack { Rect().frame(width: 20, height: 20).flightTarget("send").id("button\\(k)") } }
        VStack(alignment: .leading) {
            for k in rows key k {
                HStack { Mark(k: k) Text("row") }.onFlight { got = got + [mergeRecord(landing, ["k": k])] }
            }
        }.frame(width: 400, height: 300, alignment: .topLeading)
        """)
        XCTAssertTrue(scene["input"].launchFlight("send"))
        scene["list"].runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        XCTAssertEqual(landings(scene["list"]).map { numbers($0, "k", "tw") }, [[2, 20]])
        XCTAssertTrue(scene["list"].isFlightLanding("send"))
    }

    private static let covered = """
    ZStack(alignment: .topLeading) {
        Media("list").frame(width: 400, height: 300).margin(top: 100)
        Rect().fill("#00ff00").frame(width: 400, height: 200).margin(top: 60).opacity(shown ? 1 : 0)
        Media("input").frame(width: 400, height: 60)
    }.frame(width: 400, height: 400, alignment: .topLeading)
    """

    func testATargetIsDrawnWholeAboveEveryDocumentAndThenGoesBack() throws {
        let row = """
        state rows = [1]
        ZStack(alignment: .topLeading) {
            for k in rows key k {
                if k == 2 { Rect().fill("#0000ff").frame(width: 50, height: 40).offset(x: 30, y: -70).opacity(0.6).flightTarget("send", hold: 0.2) }
            }
        }.frame(width: 400, height: 300, alignment: .topLeading).opacity(0.5)
        """
        let scene = try open(row, layout: "state shown = true\n" + Self.covered)
        XCTAssertTrue(scene["input"].launchFlight("send"))
        scene["list"].runtime.set("rows", rows(1...2))
        let lifted = try shot { scene.frame(0.1) }
        let blue = "Rect().fill(\"#0000ff\").frame(width: 50, height: 40).opacity(0.6).margin(leading: 30, top: 30)"
        func plain(_ top: String) -> String {
            """
            ZStack(alignment: .topLeading) {
                Rect().fill("#00ff00").frame(width: 400, height: 200).margin(top: 60)
                Rect().fill("#ff0000").cornerRadius(12).frame(width: 200, height: 40).margin(leading: 20, top: 10)
                \(top)
            }.frame(width: 400, height: 400, alignment: .topLeading)
            """
        }
        XCTAssertEqual(lifted, try shot(plain(blue)))
        XCTAssertEqual(try shot { scene.frame(0.31) }, try shot(plain("")))
    }

    func testATargetFollowsItsPlaceWhileTheWindowChanges() throws {
        let translucent = Self.history.replacingOccurrences(of: ".fill(\"#0000ff\")", with: ".fill(\"#0000ff\").opacity(0.6)")
        let scene = try open(translucent)
        XCTAssertTrue(scene["input"].launchFlight("send"))
        scene["list"].runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        scene.size = CGSize(width: 380, height: 360)
        scene.window.runtime.set("top", .int(80))
        let moved = try shot { scene.frame(0.15) }
        XCTAssertTrue(scene["list"].isFlightLanding("send"))
        let still = try open(translucent)
        still.size = scene.size
        still.window.runtime.set("top", .int(80))
        still["list"].runtime.set("rows", rows(1...2))
        XCTAssertEqual(moved, try shot { still.frame(0.15) })
    }

    func testTheMotionOfALiftedTargetAsksForFramesUntilItEnds() throws {
        let scene = try open("""
        state rows = [1]
        state arrival = nil
        VStack(alignment: .leading) {
            for k in rows key k {
                Rect().fill("#0000ff").frame(width: 100, height: 30).flightTarget("send", hold: 0.5).onFlight { arrival = landing }
                    .keyframes(x: k == 2 && arrival ? [arrival.x, 0] : [], y: k == 2 && arrival ? [arrival.y, 0] : [], duration: 0.3, curve: "linear", since: arrival ? arrival.since : 0).id("row\\(k)")
            }
        }.frame(width: 400, height: 300, alignment: .topLeading)
        """), list = scene["list"]
        XCTAssertTrue(scene["input"].launchFlight("send"))
        list.runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        let row = try element("row2", in: list)
        XCTAssertEqual(list.painter.animated(row)?.turn.x, 20)
        XCTAssertEqual(list.painter.animated(row)?.turn.y, 10 - 100 - Double(row.layoutFrameInRoot.minY))
        XCTAssertEqual(scene.window.painter.wake, 1.0 / 60)
        scene.frame(0.25)
        XCTAssertEqual(try XCTUnwrap(list.painter.animated(row)?.turn.x), 10, accuracy: 1e-6)
        scene.frame(0.42)
        scene.frame(0.43)
        XCTAssertNil(scene.painterWake, "only the end of the hold is left")
        XCTAssertEqual(try XCTUnwrap(scene.next), 0.17, accuracy: 1e-9)
        scene.frame(0.61)
        XCTAssertTrue(scene.isAtRest)
    }

    private static let scrolled = """
    state rows = [1]
    ScrollView {
        List(spacing: 0) {
            for k in rows key k {
                ZStack(alignment: .topLeading) { Image("peer:\\(k)").frame(width: 120, height: 80).offset(x: 200, y: 10).id("photo\\(k)") }
                    .frame(height: k == 5 ? 200 : 72).fillWidth().flightTarget(k == 5 ? "send" : "", hold: 0.2, content: [200, 10, 120, 80], standIn: true).id("row\\(k)")
            }
        }
    }.fillWidth().fillHeight().id("scroll")
    """

    func testARowThatIsNotWholeWaitsUntilItIsScrolledIntoView() throws {
        let scene = try open(Self.scrolled), list = scene["list"]
        XCTAssertTrue(scene["input"].launchFlight("send"))
        list.runtime.set("rows", rows(1...5))
        scene.frame(0.1)
        XCTAssertTrue(list.isFlightPending("send"))
        let scroll = try element("scroll", in: list)
        scroll.scrollOffset.y = scroll.maxScrollOffset
        scene.frame(0.2)
        XCTAssertTrue(list.isFlightLanding("send"))
        scroll.scrollOffset.y = 0
        list.runtime.set("rows", rows(1...4))
        scene.frame(0.3)
        XCTAssertFalse(list.isFlightLanding("send"), "a target that is gone ends its flight")
        scene.frame(0.36)
        XCTAssertTrue(scene.isAtRest)
    }

    func testATargetCutByTheWindowAroundItsDocumentWaits() throws {
        let scene = try open(layout: """
        state top = 200
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) { Media("list").frame(width: 400, height: 300).margin(top: top) }.frame(width: 400, height: 250, alignment: .topLeading).clip()
            Media("input").frame(width: 400, height: 60)
        }.frame(width: 400, height: 400, alignment: .topLeading)
        """), list = scene["list"]
        XCTAssertEqual(list.visibleRect, CGRect(x: 0, y: 0, width: 400, height: 50))
        XCTAssertTrue(scene["input"].launchFlight("send"))
        list.runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        XCTAssertTrue(list.isFlightPending("send"))
        scene.window.runtime.set("top", .int(100))
        scene.frame(0.2)
        XCTAssertTrue(list.isFlightLanding("send"))
        XCTAssertEqual(numbers(landings(list).first, "x", "y"), [-180, -130])
    }

    func testAnImageInTheTargetShowsItsPartOfTheSnapshotUntilItHasPixels() throws {
        let scene = try open(Self.scrolled.replacingOccurrences(of: "content: [200, 10, 120, 80]", with: "content: [200, 10, 120, 160]").replacingOccurrences(of: "k == 5", with: "k == 2")), list = scene["list"]
        let id = loom_image_create()
        defer { loom_image_close(id) }
        list.images.host = { name, _ in name == "peer:2" ? HostPicture(id: id) : nil }
        XCTAssertTrue(scene["input"].launchFlight("send", timeout: 0.6))
        list.runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        XCTAssertTrue(list.isFlightLanding("send"))
        XCTAssertEqual(scene.window.flights?.crops, [CGRect(x: 0, y: 0, width: 1, height: 0.5)])
        scene.frame(0.4)
        XCTAssertFalse(list.isFlightLanding("send"))
        XCTAssertEqual(scene.window.flights?.crops.count, 1, "the snapshot stays until the photo is there")
        XCTAssertTrue(loom_image_show(id, 1, 1, [0, 0, 255, 255], 4))
        scene.frame(0.5)
        XCTAssertEqual(try XCTUnwrap(scene.next), 1.0 / 60, accuracy: 1e-9, "the snapshot fades")
        scene.frame(0.61)
        XCTAssertEqual(scene.window.flights?.crops, [])
        XCTAssertTrue(scene.isAtRest)
    }

    func testASnapshotOverAnImageThatNeverLoadsEndsAfterTheTimeout() throws {
        let scene = try open(Self.scrolled.replacingOccurrences(of: "k == 5", with: "k == 2")), list = scene["list"]
        XCTAssertTrue(scene["input"].launchFlight("send", timeout: 0.3))
        list.runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        scene.frame(0.59)
        XCTAssertEqual(scene.window.flights?.crops.count, 1)
        scene.frame(0.61)
        scene.frame(0.72)
        XCTAssertTrue(scene.isAtRest)
    }

    func testASourceThatIsGoneStillLands() throws {
        let scene = try open()
        XCTAssertTrue(scene["input"].launchFlight("send", parks: true, conceals: true))
        scene.window.runtime.set("composer", .bool(false))
        scene.frame(0.1)
        scene["list"].runtime.set("rows", rows(1...2))
        scene.frame(0.2)
        XCTAssertEqual(numbers(landings(scene["list"]).first, "x", "y", "w", "h"), [-180, -130, 200, 40])
        scene.frame(0.41)
        XCTAssertTrue(scene.isAtRest)
        XCTAssertFalse(scene["input"].launchFlight("send"), "a document outside the window launches nothing")
    }

    func testAConcealedSourceIsHiddenUntilTheFlightLands() throws {
        let scene = try open(), list = scene["list"]
        let shown = try shot { scene.frame(0) }
        XCTAssertTrue(scene["input"].launchFlight("send", conceals: true))
        let hidden = try shot { scene.frame(0.1) }
        XCTAssertNotEqual(hidden, shown)
        list.runtime.set("rows", rows(1...2))
        scene.frame(0.2)
        let landing = try shot { scene.frame(0.3) }
        XCTAssertNotEqual(landing, try shot { scene.frame(0.41) })
        list.runtime.set("rows", rows(1...1))
        XCTAssertEqual(try shot { scene.frame(0.5) }, shown)
        XCTAssertTrue(scene["input"].launchFlight("send", timeout: 0.1, conceals: true))
        XCTAssertEqual(try shot { scene.frame(0.55) }, hidden)
        XCTAssertEqual(try shot { scene.frame(0.7) }, shown)
    }

    func testAFlightStaysInItsWindow() throws {
        let first = try open(), second = try open()
        XCTAssertTrue(first["input"].launchFlight("send"))
        XCTAssertFalse(second["list"].isFlightPending("send"))
        for scene in [second, first] { scene["list"].runtime.set("rows", rows(1...2)) }
        second.frame(0.1)
        XCTAssertTrue(landings(second["list"]).isEmpty)
        first.frame(0.1)
        XCTAssertEqual(landings(first["list"]).count, 1)
        XCTAssertNil(second.window.flights)
    }

    func testAFlightReachesADocumentInsideADocument() throws {
        let scene = try Scene(Self.layout.replacingOccurrences(of: "Media(\"list\")", with: "Media(\"outer\")"), [
            "outer": "ZStack(alignment: .topLeading) { Media(\"list\").frame(width: 400, height: 200).scale(0.5).anchor(.topLeading).margin(top: 20) }.frame(width: 400, height: 300, alignment: .topLeading)",
            "list": Self.history, "input": Self.composer
        ])
        scene.frame(0)
        XCTAssertTrue(scene["input"].launchFlight("send"))
        scene["list"].runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        XCTAssertEqual(numbers(landings(scene["list"]).first, "x", "y", "w", "h"), [-160, -260, 400, 80])
        XCTAssertTrue(scene.window.flights === scene.window.top.flights && scene["list"].flights == nil && scene["outer"].flights == nil)
    }

    private func openCard(over scene: Scene, at time: Double) throws -> (card: Card, content: Screen) {
        let content = try Screen(document: try LoomCompiler.compile("meta presentation = \"modal\"\nmeta width = 300\nmeta height = 100\nZStack(alignment: .topLeading) { Rect().fill(\"#ff0000\").frame(width: 200, height: 40).flightSource(\"send\") }"), title: "", size: Self.size, state: [:])
        let card = try XCTUnwrap(Card(content, over: scene.window, at: nil))
        for screen in [content, card.window] { screen.clock.uptime = { 0 } }
        Desktop.layers = [Desktop.Layer(document: scene.window, card: nil), Desktop.Layer(document: content, card: card)]
        card.fit(in: Self.size, dims: true, scale: 1, time: time)
        card.window.frame(Self.size, scale: 1, time: time)
        return (card, content)
    }

    func testAFlightFromACardLandsInTheDocumentBelowAfterTheCardCloses() throws {
        defer { (Desktop.layers, Desktop.screen) = ([], nil) }
        let scene = try open(), list = scene["list"]
        var origin = CGPoint.zero
        try autoreleasing {
            let (card, content) = try openCard(over: scene, at: 0.1)
            origin = card.frame.origin
            XCTAssertTrue(content.launchFlight("send", parks: true))
            XCTAssertTrue(list.isFlightPending("send"))
            card.window.frame(Self.size, scale: 1, time: 0.12)
            XCTAssertTrue(Desktop.close(content))
        }
        list.runtime.set("rows", rows(1...2))
        scene.frame(0.2)
        XCTAssertEqual(numbers(landings(list).first, "x", "y", "w", "h", "since"), [Double(origin.x) - 200, Double(origin.y) - 140, 200, 40, 0.2])
        XCTAssertTrue(list.isFlightLanding("send"))
        scene.frame(0.41)
        XCTAssertTrue(scene.isAtRest)
    }

    func testAFlightGoesOnWhenACardOpensOverIt() throws {
        defer { (Desktop.layers, Desktop.screen) = ([], nil) }
        let scene = try open(), list = scene["list"]
        XCTAssertTrue(scene["input"].launchFlight("send"))
        let card = try openCard(over: scene, at: 0.1).card
        XCTAssertTrue(landings(list).isEmpty)
        list.runtime.set("rows", rows(1...2))
        let flying = try shot { card.window.frame(Self.size, scale: 1, time: 0.2) }
        XCTAssertEqual(landings(list).count, 1)
        XCTAssertTrue(list.isFlightLanding("send"))
        XCTAssertNotEqual(flying, try shot { card.window.frame(Self.size, scale: 1, time: 0.41) }, "the target is drawn above the card")
        XCTAssertFalse(list.isFlightLanding("send"))
    }

    func testATargetOfADocumentNotYetDrawnInThisFrameIsKnown() throws {
        let scene = try open(layout: Self.layout.replacingOccurrences(of: "ZStack(alignment: .topLeading) {\n", with: "ZStack(alignment: .topLeading) {\n    Media(\"starter\").frame(width: 1, height: 1)\n"))
        let starter = try Screen(document: try LoomCompiler.compile("state go = 0\nZStack { if go { Rect().onAppear { emit(\"launch\") } } }"), title: "", size: Self.size, state: [:])
        let embedded = scene.window.embedded
        scene.window.embedded = { $0 == "starter" ? starter : embedded?($0) }
        var launched: Bool?
        starter.emitted = { _, _ in
            launched = scene["input"].launchFlight("send")
            return true
        }
        scene.frame(0.1)
        starter.runtime.set("go", .int(1))
        scene.frame(0.2)
        for step in 1...5 where launched == nil {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
            scene.frame(0.2 + Double(step) / 100)
        }
        XCTAssertEqual(launched, true)
        scene.frame(0.3)
        XCTAssertTrue(landings(scene["list"]).isEmpty)
        XCTAssertTrue(scene["list"].isFlightPending("send"))
    }

    func testADocumentWithoutAFlightKeepsNothing() throws {
        let scene = try open()
        scene["list"].runtime.set("rows", rows(1...2))
        scene.frame(0.1)
        XCTAssertNil(scene.window.flights)
        XCTAssertNil(scene["list"].painter.flights)
        XCTAssertTrue(landings(scene["list"]).isEmpty)
        XCTAssertTrue(scene.isAtRest)
    }

    func testAClosedWindowReleasesItsFlights() throws {
        weak var picture: FlightPicture?
        weak var flights: Flights?
        try autoreleasing {
            let scene = try open()
            XCTAssertTrue(scene["input"].launchFlight("send", parks: true))
            flights = scene.window.flights
            picture = flights?.held.first
            XCTAssertNotNil(picture)
        }
        XCTAssertNil(flights)
        XCTAssertNil(picture)
    }
}
