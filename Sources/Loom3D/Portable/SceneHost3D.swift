import Foundation
import LoomCore
import LoomSIMD

public protocol LoomSceneHost: AnyObject {
    func performScene(_ name: String, _ arguments: [Value])
    func queryScene(_ name: String, _ arguments: [Value]) -> Value
}

protocol SceneSimulationHost: AnyObject {
    var sceneKeys: [String] { get }
    func sceneRay(through point: CGPoint) -> (origin: F3, direction: F3)?
    func sceneNeedsDraw()
    func scheduleScene()
    func handleScene(_ name: String, _ arguments: [Value])
    func handleFixedTick(_ arguments: [Value]) -> Bool
}

public enum Loom3D {
    private static var registered = false

    public static func registerFunctions() {
        guard !registered else { return }
        registered = true
        for f in LoomStandardLibrary.g3d.functions {
            let name = f.name
            switch f.kind {
            case .action:
                LoomStandardLibrary.pluginActions[name] = { args, call in
                    (call.origin as? LoomSceneHost)?.performScene(name, args)
                }
            default:
                LoomStandardLibrary.scopedPluginQueries[name] = { args, origin in
                    (origin as? LoomSceneHost)?.queryScene(name, args) ?? .null
                }
            }
        }
    }
}
