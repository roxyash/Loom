#if DEBUG && os(macOS)
import AppKit
import XCTest
@testable import LoomUI

final class GPUIMirrorFlightTests: XCTestCase {
    private let size = CGSize(width: 200, height: 160)
    private let start = CACurrentMediaTime()
    private var time = 0.0
    private var shown: [[UInt32]] = []
    private var motion: (paces: Int, values: [[UInt32]]) = (0, [])
    private lazy var root: CALayer = {
        let root = CALayer()
        root.isGeometryFlipped = true
        root.frame = CGRect(origin: .zero, size: size)
        root.backgroundColor = color(1, 1, 1)
        return root
    }()

    private lazy var mirror: GPUIMirror = {
        let mirror = GPUIMirror()
        mirror.flies = true
        mirror.hostTime = { [unowned self] in start + time }
        return mirror
    }()

    private func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor { CGColor(srgbRed: red, green: green, blue: blue, alpha: 1) }

    @discardableResult
    private func box(_ frame: CGRect, _ fill: CGColor?, in parent: CALayer) -> CALayer {
        let layer = CALayer()
        layer.delegate = LoomActionlessDelegate.shared
        layer.frame = frame
        layer.backgroundColor = fill
        parent.addSublayer(layer)
        return layer
    }

    private func animate(_ path: String, of layer: CALayer, from: Any, to: Any, duration: Double = 1_000) {
        let animation = CABasicAnimation(keyPath: path)
        animation.fromValue = from
        animation.toValue = to
        animation.beginTime = start
        animation.duration = duration
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(animation, forKey: path)
    }

    private func tile(_ index: Int) -> CALayer {
        let from = CGRect(x: CGFloat(index % 4) * 45 + 5, y: CGFloat(index / 4) * 50 + 5, width: 40, height: 44)
        let to = CGRect(x: CGFloat(index % 3) * 60 + 8.25, y: CGFloat(index / 3) * 36 + 6.5, width: 54, height: 30)
        let tile = box(to, index % 2 == 0 ? color(0.8, 0.9, 1) : nil, in: root)
        tile.cornerRadius = 6
        tile.masksToBounds = true
        let photo = box(CGRect(x: 0, y: 0, width: 54, height: 30), color(0, CGFloat(index) / 12, 1), in: tile)
        for (layer, old, new) in [(tile, from.size, to.size), (photo, from.size, to.size)] {
            animate("bounds.size", of: layer, from: NSValue(size: old), to: NSValue(size: new))
        }
        animate("position", of: tile, from: NSValue(point: CGPoint(x: from.midX, y: from.midY)), to: NSValue(point: CGPoint(x: to.midX, y: to.midY)))
        animate("position", of: photo, from: NSValue(point: CGPoint(x: 20, y: 22)), to: NSValue(point: CGPoint(x: 27, y: 15)))
        animate("cornerRadius", of: tile, from: 2, to: 6)
        return tile
    }

    private func records(_ data: Data) -> [[UInt32]] {
        var words = [UInt32](repeating: 0, count: data.count / 4)
        for (index, byte) in data.enumerated() { words[index / 4] |= UInt32(byte) << UInt32(index % 4 * 8) }
        var result: [[UInt32]] = [], index = 0
        while index < words.count {
            let count = Int(words[index + 1]) / 4
            result.append(Array(words[index ..< index + count]))
            index += count
        }
        return result
    }

    private func double(_ words: ArraySlice<UInt32>) -> Double {
        Double(bitPattern: UInt64(words[words.startIndex]) | UInt64(words[words.startIndex + 1]) << 32)
    }

    private func move(to paces: [Double]) {
        var words = shown.flatMap { $0 }
        for value in motion.values {
            let steps = (0 ..< motion.paces).map { double(value[(4 + 2 * $0)...]) }
            words[Int(value[0])] = Float(zip(steps, paces).reduce(double(value[2...])) { $0 + $1.0 * $1.1 }).bitPattern
        }
        var index = 0
        for record in shown.indices {
            let count = shown[record].count
            shown[record] = Array(words[index ..< index + count])
            index += count
        }
    }

    @discardableResult
    private func frame(at time: Double) -> [UInt32] {
        CATransaction.flush()
        self.time = time
        let sent = records(mirror.frame(root: root, size: size, scale: 2, time: 1).data).dropFirst().dropLast()
        let known = shown
        if !sent.isEmpty, sent.first?[0] != 33, sent.first?[0] != 34 { shown = [] }
        for record in sent {
            switch record[0] {
            case 32: shown += known[Int(record[4]) ..< Int(record[4] + record[5])]
            case 33:
                let paces = Int(record[3]), size = 4 + 2 * paces
                motion = (paces, (0 ..< Int(record[2])).map { Array(record[(4 + $0 * size) ..< (4 + ($0 + 1) * size)]) })
            case 34: move(to: (0 ..< (record.count - 2) / 2).map { double(record[(2 + 2 * $0)...]) })
            default: shown.append(record)
            }
        }
        return sent.map { $0[0] }
    }

    private func checkAgainstAFreshWalk(_ step: String, line: UInt = #line) {
        let fresh = GPUIMirror(), now = start + time
        fresh.hostTime = { now }
        _ = fresh.frame(root: root, size: size, scale: 2, time: 1)
        let expected = GPUIDisplayEncoder.wideWords(fresh.items), words = shown.flatMap { $0 }
        guard words.count == expected.count else { return XCTFail("\(step): \(words.count) words instead of \(expected.count)", line: line) }
        for (index, word) in expected.enumerated() {
            switch word {
            case let .exact(value): XCTAssertEqual(words[index], value, "\(step) word \(index)", line: line)
            case let .scalar(value): XCTAssertEqual(Double(Float(bitPattern: words[index])), value, accuracy: 1 / 1024, "\(step) word \(index)", line: line)
            }
        }
    }

    func testTilesInFlightAreMovedByTheirPace() {
        let still = box(CGRect(x: 180, y: 140, width: 10, height: 10), color(1, 0, 0), in: root)
        let tiles = (0 ..< 9).map(tile)
        frame(at: 10)
        checkAgainstAFreshWalk("change")
        XCTAssertFalse(frame(at: 100).contains(34))
        checkAgainstAFreshWalk("take off")
        XCTAssertEqual(frame(at: 200), [33, 34])
        checkAgainstAFreshWalk("first")
        for step in 3 ... 8 {
            XCTAssertEqual(frame(at: Double(step) * 100), [34])
            XCTAssertEqual(mirror.statistics.visited, 0)
            checkAgainstAFreshWalk("step \(step)")
        }
        still.position.x -= 20
        XCTAssertFalse(frame(at: 850).contains(34))
        checkAgainstAFreshWalk("a change in flight")
        frame(at: 860)
        XCTAssertEqual(frame(at: 870), [33, 34])
        checkAgainstAFreshWalk("again")
        for tile in tiles {
            tile.removeAllAnimations()
            tile.sublayers?.forEach { $0.removeAllAnimations() }
        }
        XCTAssertFalse(frame(at: 1_100).contains(34))
        checkAgainstAFreshWalk("landed")
        XCTAssertEqual(frame(at: 1_110), [])
    }

    func testLayersWithTheirOwnPacesFlyTogether() {
        let panel = box(CGRect(x: 10, y: 10, width: 80, height: 60), nil, in: root)
        for index in 0 ..< 3 { box(CGRect(x: 4 + CGFloat(index) * 24, y: 6, width: 20, height: 20), color(0, 0.5, 1), in: panel) }
        animate("opacity", of: panel, from: 0, to: 0.9, duration: 1_300)
        let popped = box(CGRect(x: 100, y: 20, width: 60, height: 60), color(1, 1, 0), in: root)
        box(CGRect(x: 10, y: 10, width: 20, height: 20), color(0, 0, 0), in: popped)
        let spring = CASpringAnimation(keyPath: "transform.scale")
        spring.fromValue = 0.5
        spring.toValue = 1
        spring.stiffness = 0.0002
        spring.damping = 0.02
        spring.beginTime = start
        spring.duration = 2_000
        popped.add(spring, forKey: "pop")
        let content = box(CGRect(x: 0, y: 90, width: 100, height: 60), nil, in: root)
        box(CGRect(x: 5, y: 5, width: 30, height: 30), color(0, 1, 0), in: content)
        let glide = CAKeyframeAnimation(keyPath: "position")
        glide.values = [CGPoint(x: 50, y: 120), CGPoint(x: 50, y: 112.5), CGPoint(x: 50, y: 110)].map { NSValue(point: $0) }
        glide.beginTime = start
        glide.duration = 1_500
        content.add(glide, forKey: "glide")
        frame(at: 200)
        frame(at: 210)
        XCTAssertEqual(frame(at: 220), [33, 34])
        XCTAssertEqual(motion.paces, 3)
        checkAgainstAFreshWalk("first")
        for time in [300, 500, 745, 760, 1_200] as [Double] {
            XCTAssertEqual(frame(at: time), [34])
            checkAgainstAFreshWalk("at \(time)")
        }
        XCTAssertFalse(frame(at: 1_310).contains(34))
    }

    func testATileThatFliesInIsPartOfTheListFromTheStart() {
        let tile = box(CGRect(x: 20, y: 20, width: 40, height: 40), color(1, 0, 0), in: root)
        box(CGRect(x: 5, y: 5, width: 10, height: 10), color(0, 0, 1), in: tile)
        tile.shadowOpacity = 0
        animate("position", of: tile, from: NSValue(point: CGPoint(x: -300, y: 40)), to: NSValue(point: CGPoint(x: 40, y: 40)))
        frame(at: 10)
        XCTAssertEqual(shown.count, 1)
        frame(at: 20)
        XCTAssertEqual(shown.count, 3)
        XCTAssertEqual(frame(at: 30), [33, 34])
        XCTAssertEqual(frame(at: 500), [34])
        for time in [900, 990] as [Double] {
            XCTAssertEqual(frame(at: time), [34])
            checkAgainstAFreshWalk("at \(time)")
        }
    }

    func testWhatDoesNotMoveEvenlyIsWalked() {
        let wheel = box(CGRect(x: 20, y: 20, width: 40, height: 40), color(1, 0, 0), in: root)
        box(CGRect(x: 5, y: 5, width: 10, height: 10), color(0, 0, 1), in: wheel)
        animate("transform.rotation.z", of: wheel, from: 0, to: 3)
        for time in stride(from: 10.0, to: 80, by: 10) {
            XCTAssertFalse(frame(at: time).contains(34))
            checkAgainstAFreshWalk("turn at \(time)")
        }
        wheel.removeAllAnimations()
        animate("backgroundColor", of: wheel, from: color(1, 0, 0), to: color(0, 1, 0))
        for time in stride(from: 80.0, to: 150, by: 10) {
            XCTAssertFalse(frame(at: time).contains(34))
            checkAgainstAFreshWalk("color at \(time)")
        }
    }

    func testAMirrorFliesOnlyWhenItIsAsked() {
        mirror.flies = false
        _ = tile(0)
        for time in stride(from: 10.0, to: 60, by: 10) {
            XCTAssertFalse(frame(at: time).contains(34))
            checkAgainstAFreshWalk("at \(time)")
        }
    }
}
#endif
