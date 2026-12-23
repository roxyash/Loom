import Foundation
import LoomCore
import LoomGame
import LoomSIMD

struct P2Sprite {
    let element: Element
    var spec: Value
    var sheet: LoomSpriteSheet
    var atlas: String
    var animator: LoomSpriteAnimator
    var clip: String?
    var flip: Bool?
    var playing: Bool
    let drawing: AnyObject?
}

struct P2Tilemap {
    weak var element: Element?
    var spec: Value
    var mapValue: Value
    var map: LoomTilemap
    var scale: Float
    var origin: CGPoint
    var draw: Set<String>?
    var collide: Bool
    var category: UInt32
    var mask: UInt32
    var friction: Float
    var atlasKeys: [String]
    var bodies: [Int32]
    var dirty: [Bool]
    var anyDirty = true
    var triggers: [String] = []
    var blocked: [UInt8]?
    var collisionCodes: LoomTileCodeTable?
    let drawing: AnyObject?
    var layout: P2TileLayout { P2TileLayout(map, origin: origin, scale: scale) }
    var columns: Int { layout.columns }
    var rows: Int { layout.rows }
}

class LoomGameRules2D {
    var clock = LoomFixedClock(hz: 120)
    var tickEvery = Int.max
    var fixedTicking = false
    var declaredLayers: [String] = []
    var layerNames: [String] = []
    var worldSize: CGSize?
    var controllers: [P2Controller] = []
    private var controllerIndices: [Int32: Int] = [:]
    var heldKeys: Set<String> = []
    var notes: [(String, [Value])] = []
    var camera: P2Camera?
    var rig = LoomCameraRig()
    var cameraShown = CGPoint(x: CGFloat.nan, y: CGFloat.nan)
    var cameraZoomShown: CGFloat = 1
    var cameraSizeShown = CGSize.zero
    var sprites: [P2Sprite] = []
    var spriteIndex: [ObjectIdentifier: Int] = [:]
    var tilemaps: [P2Tilemap] = []
    var tilemapIndex: [ObjectIdentifier: Int] = [:]
    var tileBodies: [Int32: Int] = [:]
    var pixelAtlases: [String: LoomPixelArt] = [:]
    let pathfinder = LoomGridPathfinder()
    var pathScratch: [SIMD2<Int32>] = []

    var restsStillClips = false

    var wantsClock: Bool {
        !controllers.isEmpty || fixedTicking || sprites.contains(where: animates) || (camera != nil && !rig.settled)
    }

    private func animates(_ s: P2Sprite) -> Bool {
        guard s.playing, s.animator.speed > 0, !s.animator.finished, s.sheet.clips.indices.contains(s.animator.clip) else { return false }
        let clip = s.sheet.clips[s.animator.clip]
        return clip.fps > 0 && !(restsStillClips && clip.loop && clip.frames.count == 1 && clip.events.isEmpty)
    }

    func bits(_ v: Value?) -> UInt32? {
        LoomGameValues.layerBits(v, names: &layerNames, limit: 29)
    }

    func controllerIndex(_ body: Int32) -> Int? {
        controllerIndices[body]
    }

    func setController(_ controller: P2Controller) {
        if let index = controllerIndices[controller.body] {
            controllers[index] = controller
        } else {
            controllerIndices[controller.body] = controllers.count
            controllers.append(controller)
        }
    }

    func removeController(_ body: Int32) {
        guard let index = controllerIndices.removeValue(forKey: body) else { return }
        controllers.remove(at: index)
        for shifted in index..<controllers.count {
            controllerIndices[controllers[shifted].body] = shifted
        }
    }
}
