import Foundation
import LoomCore
import LoomSIMD
import LoomUI

public struct LoomConfettiPiece {
    public let center: CGPoint
    public let across: CGPoint
    public let down: CGPoint
    public let color: UInt32
    public let opacity: Double
    public let isRound: Bool
}

extension Loom2D {
    public static let maxParticles: [LoomTrust: Int] = [.untrusted: 300, .user: 2000, .app: 6000]
}

extension P2Particles {
    func piece(_ i: Int) -> LoomConfettiPiece? {
        guard life[i] < maxLife[i] else { return nil }
        let p = instance(i), rgb = color[i]
        return LoomConfettiPiece(center: CGPoint(x: CGFloat(p.px), y: CGFloat(p.py)), across: CGPoint(x: CGFloat(p.axx), y: CGFloat(p.axy)), down: CGPoint(x: CGFloat(p.ayx), y: CGFloat(p.ayy)),
                                 color: (rgb & 0xFF) << 16 | (rgb & 0xFF00) | (rgb >> 16 & 0xFF), opacity: Double(p.color >> 24) / 255, isRound: p.shape == 1)
    }
}

extension LoomPhysicsSimulation {
    var hasConfetti: Bool { (particles?.count ?? 0) > 0 }

    public func confetti(in container: Element, _ paint: (LoomConfettiPiece) -> Void) {
        guard let w = worlds.first(where: { $0.container === container }), let p = w.particles else { return }
        for i in 0..<p.count {
            if let piece = p.piece(i) { paint(piece) }
        }
    }

    func performConfetti(_ name: String, _ args: [Value]) -> Bool {
        func num(_ i: Int) -> Float? { args.clampedFloat(at: i, limit: 1e9) }
        switch name {
        case "p2d.burst":
            guard let x = num(0), let y = num(1) else { return true }
            let n = Int(max(1, min(num(2) ?? 80, 6000)))
            let power = max(0, min(num(3) ?? 900, 5000))
            emit(n, colors: pieceColors(args.count > 4 ? args[4] : .null)) { _ in
                let a = -Float.pi / 2 + (self.random() - 0.5) * 1.8
                let v = power * (0.45 + self.random() * 0.55)
                return (x, y, cos(a) * v, sin(a) * v)
            }
        case "p2d.confetti":
            let n = Int(max(1, min(num(0) ?? 150, 6000)))
            let w = Float(containerSize.width)
            emit(n) { _ in
                (self.random() * w, -10 - self.random() * 120, (self.random() - 0.5) * 200, 100 + self.random() * 200)
            }
        default:
            return false
        }
        return true
    }

    func emit(_ n: Int, colors: [UInt32] = [], _ make: (Int) -> (x: Float, y: Float, vx: Float, vy: Float)) {
        guard let host, showsConfetti() else { return }
        if host.effectBudget != nil, !admitRun() { return }
        let limit = min(Loom2D.maxParticles[host.trust] ?? 300, host.effectBudget?.particles ?? .max)
        var room = n
        if host.effectBudget != nil, owner != nil || !followers.isEmpty {
            let others = worlds.reduce(0) { $0 + ($1 === self ? 0 : ($1.particles?.count ?? 0)) }
            room = min(n, max(0, limit - others - (particles?.count ?? 0)))
            guard room > 0 else { return }
        }
        let p = particles ?? P2Particles(limit: limit)
        particles = p
        confettiStarts()
        p.spawn(room, colors: colors, random: { self.random() }, make)
        stats.particles = p.count
        startIfNeeded()
    }

    func pieceColors(_ value: Value) -> [UInt32] {
        guard let host, let list = value.asList else { return [] }
        return list.prefix(8).compactMap { ColorRef($0).flatMap(host.physicsColor) }
    }

    func stepConfetti(_ elapsed: Double) {
        guard let p = particles, p.count > 0 else { return }
        p.step(Float(min(elapsed, 0.05)), gravity: config.gravity, floor: config.bounds ? Float(containerSize.height) : nil)
        stats.particles = p.count
        confettiMoved(p)
    }

    func restConfetti(stopped: Bool) {
        if stopped || !hasConfetti { releaseParticles() }
    }

    func releaseParticles() {
        particles?.clear()
        stats.particles = 0
        confettiEnds()
    }
}
