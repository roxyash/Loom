import CLoomHost
import Foundation
import LoomCore

@_silgen_name("loom_flight_enter")
private func loom_flight_enter(_ numbers: UnsafePointer<Double>?, _ size: Int, _ count: UInt32)
@_silgen_name("loom_flight_leave")
private func loom_flight_leave(_ count: UInt32)
@_silgen_name("loom_flight_close")
private func loom_flight_close(_ isWhole: Bool, _ progress: @convention(c) (Double, UnsafeMutablePointer<Double>?, UInt32) -> Bool)

final class Places {
    static let isOn = ProcessInfo.processInfo.environment["LOOM_FLIGHT"] == "5"
    private static var paces: [Pace] = []
    private var time = 0.0

    func start(at time: Double) {
        self.time = time
        Self.paces.removeAll(keepingCapacity: true)
    }

    private func index(_ pace: Pace) -> Double {
        if let known = Self.paces.firstIndex(where: { $0 === pace }) { return Double(known) }
        Self.paces.append(pace)
        return Double(Self.paces.count - 1)
    }

    func enter(_ inner: Affine, slid: (from: CGPoint, to: CGPoint, pace: Pace)?) {
        func turned(_ point: CGPoint) -> CGPoint { CGPoint(x: -point.x, y: -point.y) }
        enter(inner, .zero, .zero, (center: slid.map { (from: turned($0.from), to: turned($0.to), pace: $0.pace) }, size: nil))
    }

    func enter(_ t: Affine, _ bounds: CGRect, _ frame: CGRect, _ legs: Animations.Legs?) {
        let at = t.apply(CGPoint.zero)
        var numbers = [Double(at.x), Double(at.y), Double(frame.midX), Double(frame.midY), Double(frame.midX), Double(frame.midY), -1,
                       Double(bounds.width), Double(bounds.height), Double(bounds.width), Double(bounds.height), -1, 0, 0]
        if let center = legs?.center {
            (numbers[2], numbers[3], numbers[4], numbers[5], numbers[6]) = (Double(center.from.x), Double(center.from.y), Double(center.to.x), Double(center.to.y), index(center.pace))
            numbers[12] = center.pace.progress(at: time)
        }
        if let size = legs?.size {
            (numbers[7], numbers[8], numbers[9], numbers[10], numbers[11]) = (Double(size.from.width), Double(size.from.height), Double(size.to.width), Double(size.to.height), index(size.pace))
            numbers[13] = size.pace.progress(at: time)
        }
        numbers.withUnsafeBufferPointer { loom_flight_enter($0.baseAddress, $0.count, loom_flight_count()) }
    }

    func leave() { loom_flight_leave(loom_flight_count()) }

    func finish(isWhole: Bool) {
        loom_flight_close(isWhole) { time, out, count in
            guard let out, Int(count) <= Places.paces.count else { return false }
            for index in 0..<Int(count) { out[index] = Places.paces[index].progress(at: time) }
            return Places.paces.contains { !$0.isOver(at: time) }
        }
    }
}

@_silgen_name("loom_flight_count")
private func loom_flight_count() -> UInt32
