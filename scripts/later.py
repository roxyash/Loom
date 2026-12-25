"""later.py TREE : idea 3, rows ahead of the window are built in the step after a change of columns"""
import sys
def edit(p, pairs):
    s = open(sys.argv[1] + "/" + p).read()
    for a, b in pairs:
        assert s.count(a) == 1, (p, s.count(a), a); s = s.replace(a, b)
    open(sys.argv[1] + "/" + p, "w").write(s)
edit("Sources/LoomCore/Runtime.swift", [("    var plannedRows: (rows: Range<Int>, count: Int)?\n", "    var plannedRows: (rows: Range<Int>, count: Int)?\n    var builtColumns: Int?\n")])
edit("Sources/LoomCore/LayoutSession.swift", [
("""                rows.lazyState.openedAhead = opensWithItsWindow(rows, in: viewport) ? 0 : nil
            }
""", """                rows.lazyState.openedAhead = opensWithItsWindow(rows, in: viewport) ? 0 : nil
            }
            for rows in runtime.lazyForEaches where rows.isLazyGrid && rows.realizedSpan != nil {
                let columns = rows.gridGeometry?.columns
                if asked != nil, rows.lazyState.openedAhead == nil, let built = rows.lazyState.builtColumns, built != columns, changesWithItsWindow(rows, in: viewport) {
                    rows.lazyState.openedAhead = 0
                    reflowsLater = true
                }
                rows.lazyState.builtColumns = columns
            }
"""),
("""    private func settleVisibleRows(in viewport""", """    private func changesWithItsWindow(_ rows: Element, in viewport: CGSize) -> Bool {
        guard let window = RowWindow(rows, in: viewport), window.length.isFinite, window.scroll != nil, !runtime.hasLoadMore else { return false }
        return !runtime.document.hasAppearanceHandlers || !runtime.document.handlesAppearance(under: rows.node)
    }

    private func settleVisibleRows(in viewport"""),
("    public private(set) var awaitsRows = false\n", "    public private(set) var awaitsRows = false\n    public private(set) var reflowsLater = false\n"),
("""            if missesRowsAhead(rows, in: viewport) { awaitsRows = true } else { rows.lazyState.openedAhead = nil }
        }
""", """            if missesRowsAhead(rows, in: viewport) { awaitsRows = true } else { rows.lazyState.openedAhead = nil }
        }
        reflowsLater = reflowsLater && awaitsRows
"""),
])
edit("Devkit/desktop/Sources/LoomDesktop/Screen.swift", [
("        if session.awaitsRows, [painter.bar.shown", "        if session.awaitsRows, !session.reflowsLater, [painter.bar.shown"),
("        if session.awaitsRows || parent == nil && pinsLag { painter.again(0) }", "        if session.awaitsRows && !(session.reflowsLater && parent == nil && painter.carry.flies) || parent == nil && pinsLag { painter.again(0) }"),
])
edit("Devkit/desktop/Sources/LoomDesktop/SceneCarry.swift", [
("""        painter.carry.dropLeft()
        guard let scroll""", """        painter.carry.dropLeft()
        guard buildLaterRows() else { return false }
        guard let scroll"""),
("""    private static func holds(_ rows: Element, _ span""", """    private func buildLaterRows() -> Bool {
        guard session.awaitsRows else { return true }
        guard session.reflowsLater, parent == nil, nested.isEmpty, !runtime.hasPendingChanges else { return false }
        let places = runtime.lazyForEaches.compactMap(\\.layoutParent).map { (list: $0, size: $0.frame.size) }
        session.buildMoreRows()
        relayout()
        painter.meetRows(in: runtime.lazyForEaches)
        return !session.awaitsRows && !runtime.hasPendingChanges && places.allSatisfy { $0.list.frame.size == $0.size }
    }

    private static func holds(_ rows: Element, _ span"""),
])
