import Foundation
import LoomCore
import LoomSIMD

public struct PanelView3D {
    public let element: Element
    public let scale: CGFloat
}

public struct PanelHit3D {
    public let element: Element
    public let point: CGPoint
}

final class PanelPictures3D {
    private var pictures: [ObjectIdentifier: PanelPicture3D] = [:]

    var bytes: Int { pictures.values.reduce(0) { $0 + $1.texels.count * 4 } }

    func release() { pictures = [:] }

    func show(_ picture: PanelPicture3D?, for element: Element) -> Bool {
        let id = ObjectIdentifier(element), changes = picture != nil || pictures[id] != nil
        pictures[id] = picture
        return changes
    }

    func keep(_ elements: [Element]) {
        guard !pictures.isEmpty else { return }
        let live = Set(elements.map(ObjectIdentifier.init))
        if pictures.keys.contains(where: { !live.contains($0) }) { pictures = pictures.filter { live.contains($0.key) } }
    }

    func quads(_ scene: Scene3DModel, _ view: SceneView3D) -> [PanelQuad3D] {
        guard !pictures.isEmpty, !view.linear else { return [] }
        return PanelTexture3D.shown(in: scene).compactMap { node in
            guard let element = node.element, let picture = pictures[ObjectIdentifier(element)] else { return nil }
            return PanelQuad3D(world: PanelTexture3D.world(node, size: element.frame.size), color: node.color, lit: node.material != RasterSurface3D.unlit,
                               casts: node.castShadow, receives: node.receiveShadow, bevel: PanelTexture3D.bevel(node, width: element.frame.width),
                               shade: node.panelShade, picture: picture)
        }
    }
}

extension SceneDriver3D {
    public func panelViews(backing: CGFloat) -> [PanelView3D] {
        guard let panels else { return [] }
        guard !scene.panels.isEmpty, !view.linear else {
            panels.keep([])
            return []
        }
        update()
        let shown = PanelTexture3D.shown(in: scene).compactMap(\.element), cap = PanelTexture3D.cap(scene.trust)
        let scale = PanelTexture3D.scale(backing: backing, sizes: shown.map(\.frame.size), cap: cap)
        let drawn = shown.filter { $0.frame.width >= 1 && $0.frame.height >= 1 && PanelTexture3D.pixels(of: $0.frame.size, scale: scale, cap: cap) != nil }
        panels.keep(drawn)
        return drawn.map { PanelView3D(element: $0, scale: scale) }
    }

    public func show(_ picture: PanelPicture3D?, for element: Element) {
        if panels?.show(picture, for: element) == true { needsDraw = true }
    }

    private func projection(of node: Node3D, _ element: Element) -> PanelProjection3D {
        PanelProjection3D(PanelPlacement.panelMatrix(size: size, panelWidth: node.panelWidth, frame: element.frame, viewProj: view.viewProj, world: node.world), frame: element.frame)
    }

    public func panelProjection(of element: Element) -> PanelProjection3D? {
        guard panels != nil, let node = scene.panelNodes[ObjectIdentifier(element)], node.panelMode == 1, node.element === element else { return nil }
        return projection(of: node, element)
    }

    public func panelHits(at point: CGPoint) -> [PanelHit3D] {
        guard panels != nil, !scene.panels.isEmpty, !view.linear else { return [] }
        var hits: [(hit: PanelHit3D, depth: Double)] = []
        for node in PanelTexture3D.shown(in: scene) {
            guard let element = node.element else { continue }
            let frame = element.frame, projection = projection(of: node, element)
            guard let local = projection.unproject(point), CGRect(origin: .zero, size: frame.size).contains(local) else { continue }
            let placement = PanelPlacement(size: size, panelWidth: node.panelWidth, frame: frame, viewProj: view.viewProj, world: node.world, centre: node.worldPosition, eye: view.eye,
                                           shown: node.shown, panelDepth: node.panelDepth, panelMode: node.panelMode) { scene.panelOccluded($0, distance: $1, eye: view.eye) }
            if placement.hittable { hits.append((PanelHit3D(element: element, point: local), projection.depth(at: local))) }
        }
        return hits.sorted { $0.depth < $1.depth }.map(\.hit)
    }

    public func letsPointerThrough(_ element: Element) -> Bool { scene.panelNodes[ObjectIdentifier(element)]?.hoverable == false }
}
