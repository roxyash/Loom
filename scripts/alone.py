"""alone.py TESTFILE : tests for a tile whose old photo has not arrived when a wheel brings its end place into the window"""
import sys; p=sys.argv[1]; s=open(p).read()
def put(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
put("        func deliver() {\n            guard !holds else { return }\n","        func deliver(_ isWanted: (Int) -> Bool) {\n            let (ready, later) = (waiting.filter { isWanted($0.side) }, waiting.filter { !isWanted($0.side) })\n            (waiting, holds) = (ready, false)\n            deliver()\n            (waiting, holds) = (later, true)\n        }\n\n        func deliver() {\n            guard !holds else { return }\n")
put("    func testAPictureThatIsNotDrawnOutsideTheWindow",'''    func testAPhotoThatIsStillAwaitedWhenAWheelBringsItsTileInIsShown() throws {
        let source = tiles("Image(\\"album:\\\\(n)\\").contentMode(\\"fill\\").fillWidth().fillHeight()").replacingOccurrences(of: "state columns = 3", with: "state columns = 5")
        let open: Opening = { size in
            let stage = try self.alone(source)(size)
            stage.album.holds = true
            return stage
        }
        for dy in [-8.0, -14, -30] {
            for (first, second) in [(9, 13), (12, 18), (15, 16), (20, 24)] {
                for isOldFirst in [true, false] {
                    let seen = try compare(first - 2...second + 4, in: open, carried: 0, "wheel \\(dy), \\(isOldFirst ? "old" : "new") at \\(first), the other at \\(second)") { step, stage in
                        if step == 3 { stage.zoom(3, 0.3) }
                        if step >= 7, step < 14 { wheel(stage, dy) }
                        if step == first { stage.album.deliver { ($0 < 60) == isOldFirst } }
                        if step == second { stage.album.deliver { ($0 < 60) != isOldFirst } }
                    }
                    let empty = try play(open, second + 4, carries: false) { step, stage in
                        if step == 3 { stage.zoom(3, 0.3) }
                        if step >= 7, step < 14 { wheel(stage, dy) }
                    }
                    XCTAssertNotEqual(seen.painted.picture, empty.picture)
                }
            }
        }
    }

    func testAPictureThatIsNotDrawnOutsideTheWindow''')
open(p,"w").write(s)
