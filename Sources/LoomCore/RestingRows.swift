import Foundation

struct RowAside {
    let key: Value
    let item: Value
    var index: Int
    let height: CGFloat
}

public final class LoomRestingRows {
    private static let kinds: Set<NodeKind> = [
        .vstack, .hstack, .zstack, .text, .image, .spacer, .divider, .conditional, .rect, .circle, .group, .wrap, .bind,
    ]
    private static let movingKeys: Set<PropKey> = [
        .animation, .keyframes, .matchedGeometry, .animated, .colorAnimation, .contentTransition, .crossfade, .counter, .roll,
        .physics, .body, .joint, .force, .scene3d, .node3d, .panel3d, .shader, .particles, .replicate, .playback, .scrub, .timeOffset, .beginTime, .speed,
        .binding, .section, .game, .sound, .geometryBinding, .scrollBinding, .onAppear, .onDisappear, .reveal, .loadMore, .cube,
    ]

    private let nodes: [Node]
    private var known: [Int32: Bool] = [:]

    public init(_ document: Document) { nodes = document.nodes }

    public func contains(_ rows: Element) -> Bool {
        if let rests = known[rows.node] { return rests }
        let node = nodes[Int(rows.node)]
        let rests = !node.props.contains { $0.key == .onMove || Self.movingKeys.contains($0.key) } && node.children.allSatisfy(rests)
        known[rows.node] = rests
        return rests
    }

    private func rests(_ id: Int32) -> Bool {
        let node = nodes[Int(id)]
        return Self.kinds.contains(node.kind) && !node.props.contains { Self.movingKeys.contains($0.key) } && node.children.allSatisfy(rests)
    }
}
