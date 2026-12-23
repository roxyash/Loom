import XCTest
@testable import LoomCompiler
@testable import LoomCore

final class SearchTypingViewportTests: XCTestCase {
    static let source = """
    state query = ""
    state chats = []
    state messages = []
    func matches(text, q) = q == "" || contains(lower(text), q)
    func at(text, q) = q == "" ? -1 : indexOf(lower(text), q)
    func marked(text, q) = at(text, q) < 0 ? [["text": text]] : [
        ["text": substring(text, 0, at(text, q))],
        ["text": substring(text, at(text, q), at(text, q) + count(q)), "color": "accent"],
        ["text": substring(text, at(text, q) + count(q))]
    ]
    VStack(spacing: 0) {
        let q = lower(trim(query))
        let foundChats = filter(chats, c => matches(c.title, q) || matches(c.text, q))
        let foundMessages = filter(messages, m => matches(m.text, q))
        Text("\\(count(foundChats) + count(foundMessages))")
        ScrollView {
            List(spacing: 0) {
                for c, i in foundChats key "c\\(c.id)" {
                    if i == 0 { Text("CHATS").sticky() }
                    VStack(spacing: 2) {
                        Text(spans: marked(c.title, q)).lineLimit(1)
                        Text(spans: marked(c.text, q)).lineLimit(1)
                    }.padding(v: c.tall ? 18 : 7)
                }
                for m, i in foundMessages key "m\\(m.id)" {
                    if i == 0 { Text("MESSAGES").sticky() }
                    VStack(spacing: 2) {
                        Text(m.sender)
                        Text(spans: marked(m.text, q)).lineLimit(m.tall ? 3 : 1)
                    }.padding(v: 8)
                }
            }
        }.grow().id("results")
    }
    """

    static let size = CGSize(width: 520, height: 1360)

    func chats(_ n: Int) -> [Value] {
        (0..<n).map { i in
            .record([
                "id": .int(i),
                "title": .string(i % 17 == 0 ? "Station Hall \(i)" : "Chat \(i) plaza"),
                "text": .string(i % 11 == 0 ? "meet at the station" : "preview \(i) coffee"),
                "tall": .bool(i % 5 == 0),
            ])
        }
    }

    func messages(_ n: Int) -> [Value] {
        (0..<n).map { i in
            .record([
                "id": .int(i),
                "sender": .string("Sender \(i)"),
                "text": .string(i % 9 == 0 ? "station coffee \(i) with extra words that wrap" : "message \(i) later tonight"),
                "tall": .bool(i % 4 == 0),
            ])
        }
    }

    func make(query: String = "", chatCount: Int = 600, messageCount: Int = 1600, visibleRowsOnly: Bool = true) throws -> LoomLayoutSession {
        LoomLayoutSession(
            document: try LoomCompiler.compile(Self.source),
            state: [
                "query": .string(query),
                "chats": .list(chats(chatCount)),
                "messages": .list(messages(messageCount)),
            ],
            measurer: CountingTextMeasurer(),
            trust: .app,
            visibleRowsOnly: visibleRowsOnly
        )
    }

    func scroll(_ session: LoomLayoutSession) throws -> Element {
        var found: Element?
        session.runtime.root.forEachDescendant { if found == nil, $0.kind == .scroll { found = $0 } }
        return try XCTUnwrap(found)
    }

    func realized(_ session: LoomLayoutSession) -> Int {
        session.runtime.lazyForEaches.reduce(0) { $0 + $1.children.count }
    }

    func realizedKeys(_ session: LoomLayoutSession) -> Set<String> {
        var keys: Set<String> = []
        for fe in session.runtime.lazyForEaches {
            for row in fe.children {
                if case let .string(key) = row.key { keys.insert(key) }
            }
        }
        return keys
    }

    func visibleTexts(_ session: LoomLayoutSession) -> [String] {
        var texts: [String] = []
        session.runtime.root.forEachDescendant { element in
            guard element.kind == .text, element.frame.height > 0 else { return }
            var node: Element? = element
            var hidden = false
            while let current = node {
                if current.kind == .scroll {
                    let frame = element.frame.offsetBy(dx: -current.scrollOffset.x, dy: -current.scrollOffset.y)
                    if frame.maxY > 0, frame.minY < current.frame.height { texts.append(element.style.text) }
                    hidden = true
                    break
                }
                node = current.parent
            }
            if !hidden, element.frame.maxY > 0, element.frame.minY < Self.size.height {
                texts.append(element.style.text)
            }
        }
        return texts
    }

    func testEagerRuntimeBuildsTheFullResultSet() throws {
        let runtime = LoomRuntime(document: try LoomCompiler.compile(Self.source), initialState: [
            "query": .string(""),
            "chats": .list(chats(600)),
            "messages": .list(messages(1600)),
        ], lazy: false, trust: .app)
        _ = runtime.flush()
        XCTAssertGreaterThan(runtime.liveElements, 8_000)
        XCTAssertTrue(runtime.lazyForEaches.isEmpty)
    }

    func testKeystrokeRealizesOnlyTheVisibleWindow() throws {
        let session = try make()
        _ = session.layout(in: Self.size)
        XCTAssertEqual(session.runtime.lazyForEaches.count, 2)
        XCTAssertEqual(session.runtime.lazyForEaches[0].rowCount, 600)
        XCTAssertEqual(session.runtime.lazyForEaches[1].rowCount, 1600)
        XCTAssertLessThan(realized(session), 90)
        XCTAssertNil(session.runtime.lazyForEaches[0].lazyRows?[400])
        XCTAssertNil(session.runtime.lazyForEaches[1].lazyRows?.last ?? nil)

        session.runtime.set("query", .string("s"))
        _ = session.layout(in: Self.size)
        XCTAssertLessThan(realized(session), 90)
        XCTAssertGreaterThan(realized(session), 8)
        let chatRows = session.runtime.lazyForEaches[0]
        if chatRows.rowCount > 300 {
            XCTAssertNil(chatRows.lazyRows?[300])
        }

        session.runtime.set("query", .string("station"))
        _ = session.layout(in: Self.size)
        XCTAssertLessThan(realized(session), 90)
        XCTAssertFalse(realizedKeys(session).isEmpty)
    }

    func testScrollingThenFilteringKeepsTheWindowBounded() throws {
        let session = try make()
        let scroller = try scroll(session)
        _ = session.layout(in: Self.size)
        scroller.scrollOffset.y = 8_000
        _ = session.layout(in: Self.size)
        XCTAssertLessThan(realized(session), 100)
        let measurer = try XCTUnwrap(session.engine.measurer as? CountingTextMeasurer)
        let before = measurer.calls
        session.runtime.set("query", .string("sta"))
        _ = session.layout(in: Self.size)
        XCTAssertLessThan(realized(session), 100)
        XCTAssertLessThan(measurer.calls - before, 220)
        XCTAssertGreaterThan(scroller.scrollOffset.y, 0)
    }

    func testScrollHeightStaysCloseToAFullLayout() throws {
        let lazy = try make()
        let full = try make(visibleRowsOnly: false)
        let lazyScroll = try scroll(lazy)
        let fullScroll = try scroll(full)
        _ = lazy.layout(in: Self.size)
        _ = full.layout(in: Self.size)
        XCTAssertGreaterThan(lazyScroll.contentSize.height, Self.size.height)
        XCTAssertEqual(lazyScroll.contentSize.height, fullScroll.contentSize.height, accuracy: fullScroll.contentSize.height * 0.2)
        lazy.runtime.set("query", .string("station"))
        full.runtime.set("query", .string("station"))
        _ = lazy.layout(in: Self.size)
        _ = full.layout(in: Self.size)
        XCTAssertGreaterThan(lazyScroll.contentSize.height, Self.size.height)
        XCTAssertEqual(lazyScroll.contentSize.height, fullScroll.contentSize.height, accuracy: max(80, fullScroll.contentSize.height * 0.2))
    }

    func testScrollingDownAfterFilteringBuildsLaterRows() throws {
        let session = try make()
        let scroller = try scroll(session)
        _ = session.layout(in: Self.size)
        session.runtime.set("query", .string("s"))
        _ = session.layout(in: Self.size)
        let firstKeys = realizedKeys(session)
        scroller.scrollOffset.y = min(scroller.maxScrollOffset, 6_000)
        _ = session.layout(in: Self.size)
        let laterKeys = realizedKeys(session)
        XCTAssertFalse(laterKeys.isEmpty)
        XCTAssertNotEqual(firstKeys, laterKeys)
        XCTAssertLessThan(realized(session), 100)
        XCTAssertGreaterThan(scroller.contentSize.height, scroller.frame.height)
    }

    func testEmptyResultsAndQueryReset() throws {
        let session = try make()
        let scroller = try scroll(session)
        _ = session.layout(in: Self.size)
        session.runtime.set("query", .string("zzzz-no-hit"))
        _ = session.layout(in: Self.size)
        XCTAssertEqual(session.runtime.lazyForEaches[0].rowCount, 0)
        XCTAssertEqual(session.runtime.lazyForEaches[1].rowCount, 0)
        XCTAssertEqual(realized(session), 0)
        XCTAssertEqual(scroller.contentSize.height, 0, accuracy: 1)

        session.runtime.set("query", .string(""))
        _ = session.layout(in: Self.size)
        XCTAssertEqual(session.runtime.lazyForEaches[0].rowCount, 600)
        XCTAssertEqual(session.runtime.lazyForEaches[1].rowCount, 1600)
        XCTAssertLessThan(realized(session), 90)
        XCTAssertGreaterThan(scroller.contentSize.height, 10_000)
        XCTAssertFalse(visibleTexts(session).isEmpty)
    }

    func testRapidTypingAndDeleting() throws {
        let session = try make()
        _ = session.layout(in: Self.size)
        for query in ["s", "st", "sta", "stat", "station", "stati", "st", "s", "", "m", "me", "meet", ""] {
            session.runtime.set("query", .string(query))
            _ = session.layout(in: Self.size)
            XCTAssertLessThan(realized(session), 90, query)
            if query != "zzzz" {
                XCTAssertGreaterThan(session.runtime.lazyForEaches.reduce(0) { $0 + $1.rowCount }, 0, query)
            }
        }
        XCTAssertEqual(session.runtime.lazyForEaches[0].rowCount, 600)
    }

    func testViewportResizeKeepsVisibleRowsAndHeight() throws {
        let session = try make()
        _ = session.layout(in: Self.size)
        session.runtime.set("query", .string("meet"))
        _ = session.layout(in: Self.size)
        let tall = realized(session)
        _ = session.layout(in: CGSize(width: 520, height: 640))
        XCTAssertLessThan(realized(session), 70)
        XCTAssertLessThanOrEqual(realized(session), tall + 8)
        _ = session.layout(in: Self.size)
        XCTAssertLessThan(realized(session), 90)
        XCTAssertGreaterThan(try scroll(session).contentSize.height, 400)
        XCTAssertFalse(visibleTexts(session).isEmpty)
    }

    func testVariableRowHeightsStayWindowed() throws {
        let session = try make()
        _ = session.layout(in: Self.size)
        let rows = try XCTUnwrap(session.runtime.lazyForEaches.first)
        let heights = rows.rowHeightList.filter { LayoutEngine.measured($0) }
        XCTAssertGreaterThan(Set(heights.map { Int($0.rounded()) }).count, 1)
        session.runtime.set("query", .string("plaza"))
        _ = session.layout(in: Self.size)
        XCTAssertLessThan(realized(session), 90)
        XCTAssertNil(rows.lazyRows?[rows.rowCount - 1])
    }

    func testVisibleRowsMatchAFullLayoutAfterFiltering() throws {
        let lazy = try make()
        let full = try make(visibleRowsOnly: false)
        _ = lazy.layout(in: Self.size)
        _ = full.layout(in: Self.size)
        for query in ["", "s", "station", "meet", ""] {
            lazy.runtime.set("query", .string(query))
            full.runtime.set("query", .string(query))
            _ = lazy.layout(in: Self.size)
            _ = full.layout(in: Self.size)
            let lazyVisible = visibleTexts(lazy)
            let fullVisible = visibleTexts(full)
            XCTAssertFalse(lazyVisible.isEmpty, query)
            XCTAssertEqual(Array(lazyVisible.prefix(6)), Array(fullVisible.prefix(6)), query)
        }
    }

    func testKeystrokeMeasureWorkTracksTheViewport() throws {
        let session = try make()
        let measurer = try XCTUnwrap(session.engine.measurer as? CountingTextMeasurer)
        _ = session.layout(in: Self.size)
        let scroller = try scroll(session)
        scroller.scrollOffset.y = 4_000
        _ = session.layout(in: Self.size)
        scroller.scrollOffset.y = 0
        _ = session.layout(in: Self.size)
        var deltas: [Int] = []
        for query in ["s", "st", "sta", "station", ""] {
            let before = measurer.calls
            session.runtime.set("query", .string(query))
            _ = session.layout(in: Self.size)
            deltas.append(measurer.calls - before)
            XCTAssertLessThan(realized(session), 90, query)
        }
        XCTAssertLessThan(deltas.max() ?? 0, 220)
        XCTAssertGreaterThan(deltas.max() ?? 0, 10)
    }

    private func rowsInView(_ session: LoomLayoutSession) throws -> Int { try shownRows(session).count }

    private func textsInView(_ session: LoomLayoutSession) throws -> [String] {
        try shownRows(session).flatMap { row in
            var texts: [String] = []
            row.forEachDescendant { if $0.kind == .text { texts.append($0.textRuns.string) } }
            return texts
        }
    }

    private func shownRows(_ session: LoomLayoutSession) throws -> [Element] {
        let scroller = try scroll(session)
        var shown: [Element] = []
        for rows in session.runtime.lazyForEaches {
            for row in rows.children {
                guard let content = row.children.last else { continue }
                var y = content.frame.minY, node = content.layoutParent
                while let current = node, current !== scroller { y += current.frame.minY; node = current.layoutParent }
                if y + content.frame.height > scroller.scrollOffset.y, y < scroller.scrollOffset.y + scroller.frame.height { shown.append(row) }
            }
        }
        return shown
    }

    func testAKeystrokeUpdatesOnlyTheRowsAroundTheViewport() throws {
        let session = try make()
        let scroller = try scroll(session)
        _ = session.layout(in: Self.size)
        for offset in stride(from: 0.0, through: 1_800, by: 150) {
            scroller.scrollOffset.y = CGFloat(offset)
            _ = session.layout(in: Self.size)
        }
        for query in ["s", "st", "sta", "stati", "", "m", "me", "coffee", ""] {
            session.runtime.set("query", .string(query))
            let before = session.runtime.stats.rowUpdates
            _ = session.layout(in: Self.size)
            let updated = session.runtime.stats.rowUpdates - before
            let shown = try rowsInView(session)
            XCTAssertLessThanOrEqual(updated, shown + shown / 3 + 6, query)
        }
    }

    func testRowsSetAsideByAKeystrokeShowTheNewQueryWhenTheyScrollBack() throws {
        let lazy = try make()
        let full = try make()
        full.setsRowsAside = false
        let scrollers = try [scroll(lazy), scroll(full)]
        for session in [lazy, full] { _ = session.layout(in: Self.size) }
        for (step, query) in ["s", "st", "", "coffee", "c", "station"].enumerated() {
            for offset in [900.0, 1_700, 600, 0] {
                for (session, scroller) in zip([lazy, full], scrollers) {
                    scroller.scrollOffset.y = min(scroller.maxScrollOffset, CGFloat(offset))
                    _ = session.layout(in: Self.size)
                }
                if offset == 1_700 {
                    for session in [lazy, full] {
                        session.runtime.set("query", .string(query))
                        _ = session.layout(in: Self.size)
                    }
                }
            }
            let shown = try textsInView(lazy)
            XCTAssertGreaterThan(shown.count, 20)
            XCTAssertEqual(shown, try textsInView(full), "\(step) \(query)")
        }
    }

    func testRowsSetAsideKeepTheirMeasuredHeight() throws {
        let session = try make()
        let scroller = try scroll(session)
        _ = session.layout(in: Self.size)
        for offset in stride(from: 0.0, through: 1_500, by: 150) {
            scroller.scrollOffset.y = CGFloat(offset)
            _ = session.layout(in: Self.size)
        }
        let rows = session.runtime.lazyForEaches[0]
        let heights = Array(rows.rowHeightList.prefix(10))
        XCTAssertTrue(heights.allSatisfy { LayoutEngine.measured($0) })
        session.runtime.set("query", .string("a"))
        _ = session.layout(in: Self.size)
        XCTAssertEqual(Array(rows.rowHeightList.prefix(10)), heights)
        XCTAssertNil(rows.lazyRows?[1])
    }

    func testAFilteredListIsAsTallAsOneThatBuildsEveryRowAhead() throws {
        let near = try make(), wide = try make()
        let scrollers = try [scroll(near), scroll(wide)]
        wide.setsRowsAside = false
        for session in [near, wide] { _ = session.layout(in: Self.size) }
        for query in ["s", "st", "sta", "", "m", "me", "coffee", "c", ""] {
            for offset in [0.0, 220, 700, 1_300] {
                for (session, scroller) in zip([near, wide], scrollers) {
                    scroller.scrollOffset.y = min(scroller.maxScrollOffset, CGFloat(offset))
                    _ = session.layout(in: Self.size)
                    if offset == 700 {
                        session.runtime.set("query", .string(query))
                        _ = session.layout(in: Self.size)
                    }
                }
                XCTAssertEqual(scrollers[0].contentSize.height, scrollers[1].contentSize.height, "\(query) \(offset)")
                XCTAssertEqual(scrollers[0].scrollOffset.y, scrollers[1].scrollOffset.y, "\(query) \(offset)")
            }
        }
    }

    func testScrollingAndAnimatedChangesKeepTheWideWindow() throws {
        let session = try make(), scroller = try scroll(session)
        _ = session.layout(in: Self.size)
        func reach() -> CGFloat {
            let rows = session.runtime.lazyForEaches[0]
            return rows.realizedSpan.map { rows.rowOffsets[$0.upperBound] - scroller.scrollOffset.y } ?? 0
        }
        XCTAssertGreaterThan(reach(), Self.size.height * 1.4)
        for query in ["s", "pla", "plaz", "plaza"] {
            session.runtime.set("query", .string(query))
            _ = session.layout(in: Self.size)
        }
        XCTAssertLessThan(reach(), Self.size.height * 1.3)
        session.runtime.set("query", .string("p"), animation: 0.2)
        _ = session.layout(in: Self.size)
        XCTAssertGreaterThan(reach(), Self.size.height * 1.4)
    }

    func testRowsThatMoveOrHoldTheirOwnStateDoNotRest() throws {
        func rests(_ row: String, _ list: String = "") throws -> Bool {
            let session = LoomLayoutSession(document: try LoomCompiler.compile("ScrollView { List { for i in range(9) key i { \(row) }\(list) } }"), measurer: CountingTextMeasurer(), trust: .app, visibleRowsOnly: true)
            _ = session.layout(in: Self.size)
            return LoomRestingRows(session.runtime.document).contains(try XCTUnwrap(session.runtime.lazyForEaches.first))
        }
        XCTAssertTrue(try rests("HStack { Text(\"a\"); if i > 2 { Circle() } }"))
        XCTAssertFalse(try rests("HStack { Text(\"a\").animation(0.2) }"))
        XCTAssertFalse(try rests("HStack { Spinner() }"))
        XCTAssertFalse(try rests("Text(\"a\")", ".onMove { emit(\"move\", from, to) }"))
    }

    func testAnimatedRowsAreNotSetAside() throws {
        let source = Self.source.replacingOccurrences(of: ".padding(v: c.tall ? 18 : 7)", with: ".padding(v: c.tall ? 18 : 7).animation(0.2)")
        let session = LoomLayoutSession(document: try LoomCompiler.compile(source), state: ["query": .string(""), "chats": .list(chats(600)), "messages": .list(messages(20))],
                                        measurer: CountingTextMeasurer(), trust: .app, visibleRowsOnly: true)
        let scroller = try scroll(session)
        _ = session.layout(in: Self.size)
        scroller.scrollOffset.y = 500
        _ = session.layout(in: Self.size)
        let first = try XCTUnwrap(session.runtime.lazyForEaches[0].lazyRows?[0])
        session.runtime.set("query", .string("a"))
        _ = session.layout(in: Self.size)
        XCTAssertTrue(session.runtime.lazyForEaches[0].lazyRows?[0] === first)
    }
}

private final class CountingTextMeasurer: TextMeasurer {
    var calls = 0
    func measureText(_ element: Element, maxWidth: CGFloat) -> CGSize {
        calls += 1
        return FixedMeasurer().measureText(element, maxWidth: maxWidth)
    }
    func imageSize(_ element: Element) -> CGSize { CGSize(width: 20, height: 20) }
}
