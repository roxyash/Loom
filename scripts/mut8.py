"""mut8.py TREE : throwaway, meetRows as on check-wheel-7 with CARRY_MUT=meet, and the number of moved steps"""
import sys; r=sys.argv[1]+"/Devkit/desktop/"
def edit(f,a,b):
    s=open(r+f).read(); assert s.count(a)==1,(f,a,s.count(a)); open(r+f,"w").write(s.replace(a,b))
edit("Sources/LoomDesktop/SceneCarry.swift","        for (rows, count, span) in built {\n",'''        if ProcessInfo.processInfo.environment["CARRY_MUT"] == "meet" {
            if generation != session.rowGeneration { painter.meetOldRows(in: runtime.lazyForEaches) }
        } else { for (rows, count, span) in built {
''')
edit("Sources/LoomDesktop/SceneCarry.swift","            guard rows.children.count == count + met else { return false }\n        }\n","            guard rows.children.count == count + met else { return false }\n        } }\n")
edit("Sources/LoomDesktop/Painter.swift","    func meetRows(of loop: Element,",'''    func meetOldRows(in loops: [Element]) {
        for loop in loops {
            for row in loop.children where row.renderObject == nil {
                carry.newRows.append(row)
                readLooks(of: row)
            }
        }
    }

    func meetRows(of loop: Element,''')
edit("Tests/LoomDesktopTests/SceneCarryTests.swift","        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n","        fputs(\"T moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n\", stderr)\n        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n")
