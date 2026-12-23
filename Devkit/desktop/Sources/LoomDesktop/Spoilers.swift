import Foundation
import LoomCore

final class Spoilers {
    private struct Attachment: Equatable {
        let range: NSRange
        let image: String?
        let emoji: String?
    }

    private struct Reveal {
        weak var element: Element?
        let text: LoomParsedSpans
        let since: Double

        func matches(_ next: LoomParsedSpans) -> Bool {
            if text == next { return true }
            guard text.string == next.string else { return false }
            let current = text.rich, replacement = next.rich
            return current.spoilers == replacement.spoilers
                && Spoilers.concealedAttachments(current) == Spoilers.concealedAttachments(replacement)
        }
    }

    static let duration = 0.2
    private var reveals: [ObjectIdentifier: Reveal] = [:]
    var time = 0.0

    private static func concealedAttachments(_ rich: LoomRichText) -> [Attachment] {
        rich.runs.compactMap { run in
            guard run.spoiler, run.image != nil || run.emoji != nil else { return nil }
            return Attachment(range: run.range, image: run.image, emoji: run.emoji)
        }
    }

    func reveal(_ e: Element) {
        let text = e.textRuns
        guard text.hasSpoiler else { return }
        reveals = reveals.filter { $0.value.element != nil }
        reveals[ObjectIdentifier(e)] = Reveal(element: e, text: text, since: time)
    }

    func reveals(_ e: Element) -> Bool { !reveals.isEmpty && reveals[ObjectIdentifier(e)] != nil }

    func forget(_ e: Element) {
        if !reveals.isEmpty { reveals.removeValue(forKey: ObjectIdentifier(e)) }
    }

    func shown(_ e: Element, _ text: LoomParsedSpans?, drawing: Bool) -> Double {
        let id = ObjectIdentifier(e)
        guard let reveal = reveals[id], reveal.element === e else { return 0 }
        guard let text, text.hasSpoiler, reveal.matches(text) else {
            if drawing { reveals.removeValue(forKey: id) }
            return 0
        }
        return max(0, min(1, (time - reveal.since) / Self.duration))
    }
}

struct Dust {
    struct Random {
        private var state: UInt64

        init(_ seed: Int, _ number: Int) {
            state = UInt64(bitPattern: Int64(seed)) &* 0x9E37_79B9_7F4A_7C15 ^ UInt64(bitPattern: Int64(number)) &* 0xD1B5_4A32_D192_ED03
        }

        mutating func next() -> Double {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return Double((z ^ (z >> 31)) >> 11) / Double(1 << 53)
        }
    }

    static let frame = 1.0 / 30
    private static let density = 0.35
    private static let most = 6000.0
    private static let speck = 10.0 / 9
    private static let reach = 10.0

    let rects: [CGRect]
    private let rate: Double

    init(_ rects: [CGRect], on canvas: Canvas, in window: CGRect) {
        self.rects = rects.filter { canvas.place.bounds($0).intersects(window) }.map { $0.insetBy(dx: 2, dy: 2) }.filter { !$0.isNull && $0.width > 0 && $0.height > 0 }
        let area = self.rects.reduce(0) { $0 + Double($1.width * $1.height) }
        rate = min(Self.density, Self.most / max(1, area))
    }

    func paint(_ c: Canvas, _ ink: Ink, time: Double, clouds: DustClouds = DustClouds()) {
        clouds.keep(rects.count)
        for (index, rect) in rects.enumerated() {
            let births = Double(rect.width * rect.height) * rate
            let last = Int((time * births).rounded(.down)), first = Int(((time - 1) * births).rounded(.down)) + 1
            guard first <= last else { continue }
            let line = Area(rect.insetBy(dx: -2, dy: -2))
            var specks = Specks(c, ink, within: line)
            clouds.forEach(first...last, of: index, in: rect) { number, speck in
                let age = time - Double(number) / births
                let travel = speck.speed * age
                let alpha = min(1, speck.alpha + Self.glow(age))
                guard alpha > 0 else { return }
                specks.add(x: speck.x + speck.across * travel - Self.speck / 2, y: speck.y + speck.down * travel - Self.speck / 2, side: Self.speck, alpha)
            }
            specks.paint()
        }
    }

    struct Speck {
        let x: Double, y: Double, across: Double, down: Double, speed: Double, alpha: Double

        init(_ index: Int, _ number: Int, in place: Area) {
            var random = Random(index + 1, number)
            x = place.left + random.next() * place.width
            y = place.top + random.next() * place.height
            let angle = random.next() * 2 * .pi
            speed = (random.next() * 2 - 1) * Dust.reach
            alpha = random.next() + 0.5
            (across, down) = (cos(angle), sin(angle))
        }
    }

    static func glow(_ age: Double) -> Double {
        age < 0.25 ? 0 : age < 0.5 ? (age - 0.25) * 4 : 1 - (age - 0.5) * 4
    }
}

final class DustClouds {
    private struct Cloud {
        let rect: CGRect
        var specks: [Dust.Speck]
        var numbers: ClosedRange<Int>
    }

    private var clouds: [Cloud?] = []
    private(set) var born = 0

    func keep(_ count: Int) {
        if clouds.count > count { clouds.removeLast(clouds.count - count) }
        while clouds.count < count { clouds.append(nil) }
    }

    func forEach(_ numbers: ClosedRange<Int>, of index: Int, in rect: CGRect, _ body: (Int, Dust.Speck) -> Void) {
        let place = Area(rect)
        func slot(_ number: Int, _ count: Int) -> Int {
            let rest = number % count
            return rest < 0 ? rest + count : rest
        }
        if let cloud = clouds[index], cloud.rect == rect, numbers.count <= cloud.specks.count, numbers.lowerBound >= cloud.numbers.lowerBound, numbers.lowerBound <= cloud.numbers.upperBound + 1, numbers.upperBound >= cloud.numbers.upperBound {
            for number in (cloud.numbers.upperBound + 1)..<(numbers.upperBound + 1) {
                clouds[index]?.specks[slot(number, cloud.specks.count)] = Dust.Speck(index, number, in: place)
                born += 1
            }
            clouds[index]?.numbers = numbers
        } else {
            let count = numbers.count + 1
            var specks = [Dust.Speck](repeating: Dust.Speck(index, numbers.lowerBound, in: place), count: count)
            for number in numbers { specks[slot(number, count)] = Dust.Speck(index, number, in: place) }
            born += numbers.count
            clouds[index] = Cloud(rect: rect, specks: specks, numbers: numbers)
        }
        guard let specks = clouds[index]?.specks else { return }
        for number in numbers { body(number, specks[slot(number, specks.count)]) }
    }
}
