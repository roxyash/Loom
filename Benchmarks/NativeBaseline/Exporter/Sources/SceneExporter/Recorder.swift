import Foundation
import LoomBenchScenes
import LoomCore

final class Recorder: SceneStage {
    var data: SeededData
    private var counts: [String: Int]
    private var steps: [String] = []

    init(data: SeededData, state: [String: Value]) {
        self.data = data
        counts = state.compactMapValues { if case let .list(items) = $0 { return items.count } else { return nil } }
    }

    func take() -> [String] {
        defer { steps = [] }
        return steps
    }

    private func add(_ kind: String, _ fields: (inout JSONWriter) -> Void) {
        var writer = JSONWriter()
        writer.raw("{\"do\":\"\(kind)\"")
        fields(&writer)
        writer.raw("}")
        steps.append(writer.text)
    }

    func set(_ slot: String, _ value: Value, animation: Double) {
        if case let .list(items) = value { counts[slot] = items.count }
        add("set") {
            $0.raw(",\"slot\":\"\(slot)\",\"animation\":\(animation),\"value\":")
            $0.value(value)
        }
    }

    func apply(_ slot: String, _ operations: [LoomListOp], animation: Double) {
        for operation in operations {
            switch operation {
            case let .insert(at, record):
                counts[slot, default: 0] += 1
                add("insert") {
                    $0.raw(",\"slot\":\"\(slot)\",\"animation\":\(animation),\"at\":\(at),\"value\":")
                    $0.value(record)
                }
            case let .patch(_, fields, at):
                guard let at else { fatalError("a patch without an index") }
                add("patch") {
                    $0.raw(",\"slot\":\"\(slot)\",\"animation\":\(animation),\"at\":\(at),\"value\":")
                    $0.object(fields.sorted { $0.key < $1.key })
                }
            case .update, .remove, .move: fatalError("the exported scenes do not use \(operation)")
            }
        }
    }

    func count(_ slot: String) -> Int { counts[slot] ?? 0 }

    func wheel(_ dy: Double, dx: Double, phase: Int64, at point: CGPoint) {
        add("wheel") { $0.raw(",\"dx\":\(dx),\"dy\":\(dy),\"phase\":\(phase),\"x\":\(Double(point.x)),\"y\":\(Double(point.y))") }
    }

    func hover(at point: CGPoint) { fatalError("the exported scenes do not hover") }
    func press(at point: CGPoint) { fatalError("the exported scenes do not press") }
    func drag(to point: CGPoint) { fatalError("the exported scenes do not drag") }
    func beginResize() { fatalError("the exported scenes do not resize") }
    func resize(to size: CGSize) { fatalError("the exported scenes do not resize") }
    func switchTheme(dark: Bool) { fatalError("the exported scenes do not switch the theme") }
}
