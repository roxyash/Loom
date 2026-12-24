import Foundation

public final class LoomHeaderPins {
    private let loops: Set<Int32>
    private let lists: Set<Int32>

    public init(_ document: Document) {
        (loops, lists) = document.uses(.sticky) ? document.memoized("headerPins") { Self.pins(in: document.nodes) } : ([], [])
    }

    private static func pins(in nodes: [Node]) -> (Set<Int32>, Set<Int32>) {
        var loops: Set<Int32> = [], lists: Set<Int32> = []
        func sticks(_ index: Int32) -> Bool {
            let node = nodes[Int(index)]
            return node.prop(.sticky) != nil || node.kind.isTransparent && node.children.contains(where: sticks)
        }
        for index in nodes.indices where nodes[index].kind == .forEach && nodes[index].children.contains(where: sticks) { loops.insert(Int32(index)) }
        func holds(_ index: Int32) -> Bool {
            let node = nodes[Int(index)]
            return loops.contains(index) || node.kind.isTransparent && node.kind != .forEach && node.children.contains(where: holds)
        }
        for index in nodes.indices where [.list, .grid].contains(nodes[index].kind) && nodes[index].children.contains(where: holds) { lists.insert(Int32(index)) }
        return (loops, lists)
    }

    public func mayPin(in list: Element) -> Bool { !lists.isEmpty && (list.kind == .list || list.kind == .grid) && lists.contains(list.node) }

    public func pinnedHeader(of loop: Element) -> (row: Element, dy: CGFloat)? {
        guard mayStick(loop) else { return nil }
        return loop.pinnedHeader
    }

    func headerIndex(of loop: Element) -> Int? {
        guard mayStick(loop) else { return nil }
        return loop.headerPin?.index
    }

    func mayStick(_ loop: Element) -> Bool { !loops.isEmpty && loops.contains(loop.node) }
}

extension Element {
    public var pinnedHeader: (row: Element, dy: CGFloat)? {
        guard let pin = headerPin, pin.dy > 0, let row = lazyRows?[pin.index] else { return nil }
        return (row, pin.dy)
    }

    var headerPin: (index: Int, dy: CGFloat)? {
        guard let headers = stickyRows, !headers.isEmpty, !isConcealed, let list = layoutParent,
              let window = RowWindow(self, in: .zero), window.scroll != nil, !window.horizontal, window.length.isFinite else { return nil }
        let loopEnd = window.start(of: rowCount), end = stickyFixed ? max(loopEnd, list.frame.height - list.style.padding.vertical) : loopEnd
        guard window.top < end, let (index, y) = stickyHeader(top: window.top + stickyTopInset) else { return nil }
        let header = header(at: index)
        return (index, max(0, min(y, end - header.lead - header.height) - window.start(of: index)))
    }

    private var stickiness: (sticks: Bool, scrolls: Bool) {
        if style.sticky { return (true, false) }
        guard kind.isTransparent else { return (false, !style.hidden) }
        var found = (sticks: false, scrolls: false)
        for child in children where !(found.sticks && found.scrolls) {
            let own = child.stickiness
            found = (found.sticks || own.sticks, found.scrolls || own.scrolls)
        }
        return found
    }

    public var pinnedParts: (header: [Element], rest: [Element]) {
        guard stickiness == (true, true) else { return ([self], []) }
        var parts: (header: [Element], rest: [Element]) = ([], [])
        func split(_ e: Element) {
            let own = e.stickiness
            if own == (true, true) { e.children.forEach(split) } else if own.sticks { parts.header.append(e) } else { parts.rest.append(e) }
        }
        split(self)
        return parts
    }

    public func pins(_ e: Element) -> Bool {
        guard stickiness == (true, true) else { return true }
        return sequence(first: e, next: { $0 === self ? nil : $0.parent }).contains { $0.stickiness == (true, false) }
    }

    func header(at index: Int) -> (lead: CGFloat, height: CGFloat) {
        guard let rows = lazyRows, rows.indices.contains(index), let row = rows[index], row.stickiness == (true, true) else { return (0, headerHeight(at: index)) }
        var top = CGFloat.infinity, first = CGFloat.infinity, last = -CGFloat.infinity
        for view in row.layoutChildren {
            let margin = view.style.margin, start = view.frame.minY - (margin?.top ?? 0)
            top = min(top, start)
            guard row.pins(view) else { continue }
            first = min(first, start)
            last = max(last, view.frame.maxY + (margin?.bottom ?? 0))
        }
        return first.isFinite ? (first - top, last - first) : (0, headerHeight(at: index))
    }

    func isStickyRow(_ index: Int) -> Bool {
        guard let headers = stickyRows else { return false }
        var low = 0, high = headers.count
        while low < high {
            let middle = (low + high) / 2
            if headers[middle] < index { low = middle + 1 } else { high = middle }
        }
        return low < headers.count && headers[low] == index
    }
}
