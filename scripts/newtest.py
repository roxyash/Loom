import sys
p = sys.argv[1]; s = open(p).read()
mark = "    func testMaskAndRevealKeyframesRunWhileTheirViewMoves() throws {\n"
assert s.count(mark) == 1
test = r'''    func testAViewThatOnlyMovesLooksTheSameWithAndWithoutARecordedStart() throws {
        let cases: [(name: String, view: String, modifiers: String)] = [
            ("plain", "Rect().fill(\"#ff0000\")", ""),
            ("theme colors", "Rect().fill(\"card\")", ".border(\"separator\", 2)"),
            ("opacity above one", "Rect().fill(\"card\")", ".opacity(1.5)"),
            ("opacity below zero", "Rect().fill(\"card\")", ".opacity(-0.5)"),
            ("negative border", "Rect().fill(\"card\")", ".border(\"#00ff00\", -2)"),
            ("round", "Rect().fill(\"card\")", ".cornerRadius(999)"),
            ("corners", "Rect().fill(\"card\")", ".cornerRadius(topLeading: 4, bottomTrailing: 30)"),
            ("turned", "Rect().fill(\"card\")", ".offset(x: 5, y: 3).scale(1.5).rotation(30)"),
            ("blur", "Rect().fill(\"card\")", ".blur(4)"),
            ("shadow", "Rect().fill(\"card\")", ".shadow(radius: 8, y: 2)"),
            ("shadow opacity above one", "Rect().fill(\"card\")", ".shadow(color: \"#000000\", radius: 8, y: 2, opacity: 1.5)"),
            ("shadow with a negative radius", "Rect().fill(\"card\")", ".shadow(color: \"#000000\", radius: -3, y: 2, opacity: 0.5)"),
            ("sides", "Rect().fill(\"card\")", ".border(\"#00ff00\", top: 2, leading: 3, bottom: 4)"),
            ("dash", "Rect().fill(\"card\")", ".border(\"#00ff00\", 2, dash: [4, 2])"),
            ("path", "Path(\"M0 0 L40 0 L40 40 Z\")", ".foreground(\"#ff0000\").stroke(end: 0.5)"),
            ("svg", ##"Svg("""<svg viewBox="0 0 24 24"><path d="M2 2 L22 22" stroke="#ff0000"/></svg>""")"##, ".stroke(end: 0.5)"),
            ("gradient", "Rect()", ".gradient(colors: [\"#ff0000\", \"#0000ff\"])"),
            ("mask", "Rect().fill(\"card\")", ".mask(path: \"M0 20 H40\", stroke: 4)"),
            ("state colors", "Rect().fill(\"card\")", ".hoverColor(\"#0000ff\").pressColor(\"#00ff00\")"),
            ("own animation", "Rect().fill(\"card\")", ".cornerRadius(999).hoverColor(\"#0000ff\").animation(duration: 0.5)"),
            ("color animation", "Rect().fill(\"card\")", ".cornerRadius(999).colorAnimation(duration: 0.3)"),
            ("keyframes", "Rect().fill(\"card\")", ".keyframes(opacity: [1, 0.2], cornerRadius: [0, 20], duration: 0.7)")
        ]
        for mirrored in [false, true] {
            for state in ["none", "hover", "press", "tracking", "resize"] {
                for (name, view, modifiers) in cases {
                    let source = Self.turns + """
                    on jump() { on = !on }
                    ZStack(alignment: .topLeading) { HStack(spacing: 0) {
                        Rect().frame(width: on ? 60 : 10, height: 10)
                        ZStack { \(view).fillWidth().fillHeight()\(modifiers).id("box") }.frame(width: on ? 90 : 40, height: on ? 60 : 40)
                    } }.fillWidth().fillHeight().layoutDirection(\(mirrored ? ".rightToLeft" : ".leftToRight"))
                    """
                    let short = try Stage(source), full = try Stage(source), rest = try Stage(source)
                    for stage in [short, full, rest] {
                        let box = try XCTUnwrap({ stage.draw(0); return stage.find("box") }(), name)
                        if state == "hover" { stage.painter.hoverColored = box }
                        if state == "press" { stage.painter.pressed = box }
                    }
                    let old = try XCTUnwrap(short.find("box")).layerFrame
                    XCTAssertTrue(rest.session.runtime.handle("jump", []))
                    let look = try rest.paint(1).look
                    for stage in [short, full] {
                        XCTAssertTrue(stage.session.runtime.handle("turn", []))
                        _ = stage.session.layout(in: stage.size)
                    }
                    let box = try XCTUnwrap(full.find("box"))
                    XCTAssertNotEqual(old.size, box.layerFrame.size, name)
                    full.painter.animations.record(box, look)
                    if state == "tracking" { for stage in [short, full] { stage.painter.followsPointer = true } }
                    if state == "resize" { for stage in [short, full] { stage.size.width = 220 } }
                    for time in [1, 1.1, 1.5, 1.9, 2, 2.5] {
                        let looks = try [short, full].map { stage in
                            let painted = try stage.paint(time)
                            return "\(painted.look) \(String(describing: painted.wake))"
                        }
                        XCTAssertEqual(looks[0], looks[1], "\(name) \(state) \(mirrored) \(time)")
                    }
                }
            }
        }
    }

'''
s = s.replace(mark, test + mark); open(p, "w").write(s)
s = open(p).read()
def put(a, b):
    global s
    assert s.count(a) == 1, a; s = s.replace(a, b)
put('''                    full.painter.animations.record(box, look)
                    if state == "tracking" { for stage in [short, full] { stage.painter.followsPointer = true } }
''', '''                    full.painter.animations.record(box, look)
''')
put('''                    for time in [1, 1.1, 1.5, 1.9, 2, 2.5] {
''', '''                    let first = try [short, full].map { stage in
                        stage.painter.animations.begin(at: 1, mediaOffset: 0, size: stage.size, tracking: state == "tracking")
                        defer { stage.painter.animations.end() }
                        return "\\(stage.painter.shown(try XCTUnwrap(stage.find("box"))))"
                    }
                    XCTAssertEqual(first[0], first[1], "\\(name) \\(state) \\(mirrored)")
                    for time in [1.1, 1.5, 1.9, 2, 2.5] {
''')
open(p, "w").write(s)
put("    func testMaskAndRevealKeyframesRunWhileTheirViewMoves() throws {\n", r'''    func testOnlyViewsUnderShownParentsStartFromTheirLastPlace() throws {
        func row(_ id: String, _ hidden: Bool) -> String {
            "ZStack { ZStack { HStack(spacing: 0) { Rect().frame(width: wide ? 60 : 10, height: 10); Rect().frame(width: 20, height: 10).id(\"\(id)\"); Rect().frame(width: 20, height: 10).id(\"\(id)2\") } } }\(hidden ? ".hidden(gone)" : "")"
        }
        for hidden in [[false, true, false, true], [true, false, true, false], [true, true, false, false]] {
            let stage = try Stage("state wide = false\nstate gone = false\non back() { withAnimation(1) { wide = true; gone = false } }\nVStack(spacing: 0, alignment: .leading) { \(hidden.enumerated().map { row("box\($0.offset)", $0.element) }.joined(separator: "\n")) }.fillWidth().fillHeight()")
            stage.draw(0)
            stage.draw(1, ["gone": true])
            XCTAssertTrue(stage.session.runtime.handle("back", []))
            stage.draw(2)
            for (index, hidden) in hidden.enumerated() {
                for (id, last, next) in [("box\(index)", 10.0, 60.0), ("box\(index)2", 30, 80)] {
                    let left = stage.painter.shown(try XCTUnwrap(stage.find(id))).look.frame.minX
                    XCTAssertEqual(left, hidden ? next : last, id)
                }
            }
        }
    }

    func testMaskAndRevealKeyframesRunWhileTheirViewMoves() throws {
''')
open(p, "w").write(s)
