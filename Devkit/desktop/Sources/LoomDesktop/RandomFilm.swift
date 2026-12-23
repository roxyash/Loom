import CLoomHost
import Foundation
import LoomCompiler
import LoomCore

final class RandomFilm {
    private static var current: RandomFilm?
    private let page: RandomPage
    private let size = CGSize(width: 200, height: 240)
    private var screen: Screen?
    private var time = 0.0
    private var rows: [(id: Int, on: Bool)] = (0..<8).map { ($0, $0 % 3 == 0) }
    private var flips = Array(repeating: false, count: RandomPage.flips)
    private var next = 100
    private var arrived = false
    private var shade = 0
    private var ids: [String: UInt32] = [:]
    private var drawn: [String: Int] = [:]
    private(set) var replayed = 0

    private init(_ page: RandomPage) { self.page = page }

    static func play(_ page: RandomPage, reuses: Bool, saving: Int? = nil, to path: String? = nil) throws -> (shots: [UInt64], replayed: Int) {
        let film = RandomFilm(page)
        current = film
        defer {
            film.ids.values.forEach(loom_image_close)
            current = nil
        }
        let screen = try Screen(document: LoomCompiler.compile(page.source), title: "", size: film.size, state: ["rows": film.list])
        film.screen = screen
        screen.painter.reusesRows = reuses
        screen.clock.uptime = { [unowned film] in film.time }
        screen.images.host = { [unowned film] name, _ in film.picture(name) }
        let file = path ?? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png").path
        defer { if path == nil { try? FileManager.default.removeItem(atPath: file) } }
        loom_host_film(true)
        let count = min(page.steps.count, saving ?? page.steps.count)
        film.limit = count
        guard loom_host_capture(file, Float(film.size.width), Float(film.size.height), Float(page.scale), { _, _, scale, _ in RandomFilm.current?.frame(Double(scale)) },
                                { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { RandomFilm.current?.step(Int($0)) ?? false })
        else { throw Failure("no picture") }
        let shots = (0..<loom_host_film_length()).map { loom_host_film_shot($0) }
        loom_host_film(false)
        return (shots, screen.painter.replayed)
    }

    private var limit = 0

    private var list: Value { .list(rows.map { .record(["id": .int($0.id), "on": .bool($0.on)]) }) }

    private func frame(_ scale: Double) { screen?.frame(size, scale: scale, time: time) }

    private func show(_ name: String, _ shade: Int) -> UInt32 {
        let id = ids[name] ?? loom_image_create()
        ids[name] = id
        guard drawn[name] != shade else { return id }
        drawn[name] = shade
        let side = 16
        var pixels: [UInt8] = []
        for y in 0..<side { for x in 0..<side { pixels += [UInt8((x * 16 + shade * 40) % 256), UInt8((y * 16 + shade * 90) % 256), UInt8((shade * 60 + 30) % 256), 255] } }
        _ = loom_image_show(id, UInt32(side), UInt32(side), pixels, pixels.count)
        return id
    }

    private func picture(_ name: String) -> HostPicture? {
        switch name {
        case "photo": return HostPicture(id: show(name, shade))
        case "late":
            if arrived { return HostPicture(id: show(name, 1)) }
            let id = ids[name] ?? loom_image_create()
            ids[name] = id
            return HostPicture(id: id)
        case "moving": return HostPicture(id: show(name, Int((time * 60).rounded())), next: 1.0 / 60)
        default: return arrived ? HostPicture(id: show(name, 2)) : nil
        }
    }

    private func step(_ index: Int) -> Bool {
        guard index < limit, let screen else { return false }
        time = Double(index + 1) / 60
        switch page.steps[index] {
        case .rest: break
        case let .flip(n, animation):
            flips[n].toggle()
            screen.change(animation) { $0.set("flip\(n)", .bool(flips[n])) }
        case let .row(n, animation):
            guard !rows.isEmpty else { break }
            rows[n % rows.count].on.toggle()
            screen.change(animation) { $0.set("rows", list) }
        case let .pick(n, animation): screen.change(animation) { $0.set("pick", .int(n)) }
        case let .scroll(distance): screen.scroll(CGPoint(x: 90, y: 120), dx: 0, dy: distance, precise: true)
        case let .hover(x, y): screen.move(CGPoint(x: x, y: y), held: false)
        case let .insert(n):
            rows.insert((next, true), at: min(n, rows.count))
            next += 1
            screen.change(0) { $0.set("rows", list) }
        case let .remove(n):
            guard n < rows.count else { break }
            rows.remove(at: n)
            screen.change(0) { $0.set("rows", list) }
        case let .swap(n):
            guard n + 1 < rows.count else { break }
            rows.swapAt(n, n + 1)
            screen.change(0) { $0.set("rows", list) }
        case .arrive: arrived = true
        case .change: shade += 1
        case .theme: screen.repaint(dark: index % 2 == 0)
        }
        return true
    }
}

enum RandomFilms {
    private static func difference(_ page: RandomPage) throws -> (at: Int, replayed: Int)? {
        let plain = try RandomFilm.play(page, reuses: false), kept = try RandomFilm.play(page, reuses: true)
        guard plain.shots != kept.shots else { return nil }
        return (zip(plain.shots, kept.shots).enumerated().first { $0.element.0 != $0.element.1 }?.offset ?? min(plain.shots.count, kept.shots.count), kept.replayed)
    }

    static func run(_ first: UInt64, _ count: UInt64, to folder: String) throws -> Int {
        var wrong = 0, replayed = 0, frames = 0, unsteady = 0, refused = 0
        for seed in first..<(first + count) {
            let page = RandomPage(seed: seed)
            do {
                let plain = try RandomFilm.play(page, reuses: false), kept = try RandomFilm.play(page, reuses: true)
                (replayed, frames) = (replayed + kept.replayed, frames + kept.shots.count)
                guard plain.shots != kept.shots else { continue }
                guard try RandomFilm.play(page, reuses: false).shots == plain.shots else {
                    unsteady += 1
                    print("seed \(seed): the plain picture is not the same twice")
                    continue
                }
                wrong += 1
                let small = shrunk(page)
                guard let found = try difference(small) else { continue }
                _ = try RandomFilm.play(small, reuses: false, saving: found.at, to: "\(folder)/\(seed)-plain.png")
                _ = try RandomFilm.play(small, reuses: true, saving: found.at, to: "\(folder)/\(seed)-kept.png")
                print("seed \(seed): frame \(found.at) of scale \(small.scale)\n\(small.source)\n\(small.steps.enumerated().map { "\($0.offset): \($0.element)" }.joined(separator: "\n"))\n")
            } catch {
                refused += 1
                print("seed \(seed): \(error)")
            }
            fflush(stdout)
        }
        print("pages \(count) from \(first), frames \(frames), rows replayed \(replayed), wrong \(wrong), unsteady \(unsteady), refused \(refused)")
        return wrong
    }

    private static func shrunk(_ page: RandomPage) -> RandomPage {
        var best = page, tries = 0
        func keeps(_ next: RandomPage) -> Bool {
            tries += 1
            guard tries < 1200, (try? difference(next)) != nil else { return false }
            best = next
            return true
        }
        if let found = try? difference(best) { best.steps = Array(best.steps.prefix(found.at)) }
        var goes = true
        while goes, tries < 1200 {
            goes = false
            var index = best.steps.count - 1
            while index >= 0 {
                var next = best
                next.steps.remove(at: index)
                if keeps(next) { goes = true }
                index -= 1
            }
            for index in best.steps.indices {
                if case .rest = best.steps[index] { continue }
                var next = best
                next.steps[index] = .rest
                if keeps(next) { goes = true }
            }
            var at = 0
            while true {
                var next = best
                next.root = best.root.copy()
                guard next.root.cut(at) else { break }
                if keeps(next) { goes = true } else { at += 1 }
            }
        }
        return best
    }
}

private extension RandomPart {
    func cut(_ index: Int) -> Bool {
        var left = index
        return cut(&left)
    }

    private func cut(_ left: inout Int) -> Bool {
        if otherwise != nil {
            if left == 0 {
                otherwise = nil
                return true
            }
            left -= 1
        }
        for index in style.indices where !style[index].contains("transition") || style.count > 1 {
            if left == 0 {
                style.remove(at: index)
                return true
            }
            left -= 1
        }
        for index in children.indices {
            if children.count > 1 {
                if left == 0 {
                    children.remove(at: index)
                    return true
                }
                left -= 1
            }
            let child = children[index]
            if child.children.count == 1, child.otherwise == nil, !child.head.hasPrefix("for ") {
                if left == 0 {
                    children[index] = child.children[0]
                    return true
                }
                left -= 1
            }
            if child.cut(&left) { return true }
        }
        for child in otherwise ?? [] where child.cut(&left) { return true }
        return false
    }
}
