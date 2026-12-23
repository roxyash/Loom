import Foundation

struct MetalGlassBatchLayout<Glass> {
    struct Member {
        var glass: Glass
        let canvas: CGRect
        let origin: [Int]
        let width: Int
        let height: Int
        let below: [Int]
        let clip: [Int]?
    }

    var members: [Member] = []
    private var painted: [CGRect] = []
    private var foreign: [CGRect] = []

    mutating func paint(_ frame: CGRect, reach: CGFloat, clip: CGRect) {
        let area = frame.insetBy(dx: -reach, dy: -reach).intersection(clip)
        if !area.isNull { painted.append(area) }
    }

    mutating func add(_ glass: Glass, canvas: CGRect, origin: [Int], width: Int, height: Int, clip: CGRect, scale: CGFloat, apart: Bool) -> Bool {
        let bounds = Self.pixels(clip, scale: scale)
        guard !apart, clip.isInfinite || bounds != nil,
              !painted.contains(where: { $0.intersects(canvas) }), !foreign.contains(where: { $0.intersects(canvas) }) else {
            let area = canvas.intersection(clip)
            if !area.isNull { foreign.append(area) }
            return false
        }
        let below = members.indices.filter { members[$0].canvas.intersects(canvas) }
        members.append(Member(glass: glass, canvas: canvas, origin: origin, width: width, height: height, below: below, clip: bounds))
        return true
    }

    func placement(of below: Int, drawnAt origin: [Int], in index: Int) -> MetalGlassPlacement {
        let o = members[index].origin
        return MetalGlassPlacement(x: origin[0] - o[0], y: origin[1] - o[1],
                                   clip: members[below].clip.map { [$0[0] - o[0], $0[1] - o[1], $0[2] - o[0], $0[3] - o[1]] })
    }

    static func pixels(_ clip: CGRect, scale: CGFloat) -> [Int]? {
        guard !clip.isInfinite else { return nil }
        guard !clip.isNull else { return [0, 0, 0, 0] }
        let edges = SIMD4(Double(clip.minX), Double(clip.minY), Double(clip.maxX), Double(clip.maxY)) * Double(scale), whole = edges.rounded(.toNearestOrAwayFromZero)
        for side in edges.indices {
            guard abs(edges[side]) < 1e6, abs(edges[side] - whole[side]) < 1e-3 else { return nil }
        }
        return [Int(whole.x), Int(whole.y), Int(whole.z), Int(whole.w)]
    }
}

struct MetalGlassPlacement: Equatable {
    let x: Int
    let y: Int
    let clip: [Int]?

    func scissor(width: Int, height: Int, canvasWidth: Int, canvasHeight: Int) -> (x: Int, y: Int, width: Int, height: Int)? {
        var x0 = max(0, x), y0 = max(0, y), x1 = min(canvasWidth, x + width), y1 = min(canvasHeight, y + height)
        if let clip {
            x0 = max(x0, clip[0])
            y0 = max(y0, clip[1])
            x1 = min(x1, clip[2])
            y1 = min(y1, clip[3])
        }
        guard x1 > x0, y1 > y0 else { return nil }
        return (x0, y0, x1 - x0, y1 - y0)
    }
}

struct MetalGlassSharedCapture {
    private var stale = Set<Int>()
    private var box = [Int.max, Int.max, 0, 0]
    private var sum = 0

    mutating func add<Glass>(_ index: Int, of layout: MetalGlassBatchLayout<Glass>, isStale: Bool) {
        guard isStale || layout.members[index].below.contains(where: stale.contains) else { return }
        let origin = layout.members[index].origin, width = layout.members[index].width, height = layout.members[index].height
        stale.insert(index)
        box = [min(box[0], origin[0]), min(box[1], origin[1]), max(box[2], origin[0] + width), max(box[3], origin[1] + height)]
        sum += width * height
    }

    var area: [Int]? {
        let width = box[2] - box[0], height = box[3] - box[1]
        guard stale.count > 1, width <= 8192, height <= 8192, width * height <= sum * 3 / 2 else { return nil }
        return [box[0], box[1], width, height]
    }
}
