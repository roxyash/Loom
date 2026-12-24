import Foundation

struct Dice {
    private var state: UInt64

    init(_ seed: UInt64) { state = seed &* 0x9e3779b97f4a7c15 }

    mutating func next() -> UInt64 {
        state &+= 0x9e3779b97f4a7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58476d1ce4e5b9
        z = (z ^ (z >> 27)) &* 0x94d049bb133111eb
        return z ^ (z >> 31)
    }

    mutating func below(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    mutating func one<T>(_ items: [T]) -> T { items[below(items.count)] }
    mutating func chance(_ percent: Int) -> Bool { below(100) < percent }
}

final class RandomPart {
    var head: String
    var style: [String]
    var children: [RandomPart]
    var otherwise: [RandomPart]?

    init(_ head: String, _ style: [String] = [], _ children: [RandomPart] = [], otherwise: [RandomPart]? = nil) {
        (self.head, self.style, self.children, self.otherwise) = (head, style, children, otherwise)
    }

    private var holds: Bool { !head.hasPrefix("Text(") && !head.hasPrefix("Image(") && !head.hasPrefix("Rect(") && !head.hasPrefix("Circle(") }

    var text: String {
        guard holds else { return head + style.joined() }
        let body = children.map(\.text).joined(separator: "\n")
        let other = otherwise.map { " else {\n" + $0.map(\.text).joined(separator: "\n") + "\n}" } ?? ""
        return "\(head) {\n\(body)\n}\(other)\(style.joined())"
    }

    func copy() -> RandomPart { RandomPart(head, style, children.map { $0.copy() }, otherwise: otherwise.map { $0.map { $0.copy() } }) }
}

enum RandomStep {
    case rest, flip(Int, Double), row(Int, Double), pick(Int, Double), scroll(Double), hover(Double, Double), insert(Int), remove(Int), swap(Int), arrive, change, theme
}

struct RandomPage {
    static let flips = 4
    var root: RandomPart
    var steps: [RandomStep]
    let scale: Double

    init(seed: UInt64) {
        if seed == 0 {
            scale = 1
            root = RandomPart("VStack(spacing: 4)", [], [RandomPart("for row in rows key row.id", [], [RandomPart("HStack", [".opacity(flip0 ? 1 : 0)"], [RandomPart("Rect()", [".fill(flip0 ? \"#0000ff\" : \"#ff0000\").frame(width: 40, height: 20)"])])])])
            steps = [.rest, .rest, .flip(0, 0.1), .rest, .rest, .rest, .rest, .rest, .rest]
            return
        }
        var dice = Dice(seed)
        scale = dice.one([1, 1, 1.5, 2])
        root = Self.window(&dice)
        steps = (0..<(dice.chance(4) ? 160 : 26)).map { _ in Self.step(&dice) }
    }

    var source: String {
        (0..<Self.flips).map { "state flip\($0) = false" }.joined(separator: "\n") + "\nstate pick = 1\nstate rows = []\n" + root.text
    }

    private static func step(_ dice: inout Dice) -> RandomStep {
        let animation = dice.one([0, 0, 0.1])
        switch dice.below(100) {
        case 0..<42: return .rest
        case 42..<60: return .flip(dice.below(flips), animation)
        case 60..<70: return .row(dice.below(8), animation)
        case 70..<76: return .pick(dice.below(8), animation)
        case 76..<86: return .scroll(dice.one([-6, -6, 6, -11.3, 3.7, -40, 30]))
        case 86..<90: return .hover(Double(dice.below(200)), Double(dice.below(200)))
        case 90..<92: return .insert(dice.below(6))
        case 92..<94: return .remove(dice.below(6))
        case 94: return .swap(dice.below(5))
        case 95..<97: return .arrive
        case 97..<99: return .change
        default: return .theme
        }
    }

    private static func window(_ dice: inout Dice) -> RandomPart {
        let row = part(&dice, depth: 3, inRow: true)
        if dice.chance(50), !row.head.hasPrefix("if ") { row.style.append(".fillWidth()") }
        let loop = RandomPart("for row in rows key row.id", [], dice.chance(25) ? [condition(&dice, depth: 2, inRow: true, row)] : [row])
        let list = RandomPart(dice.one(["VStack(spacing: 3)", "VStack(spacing: 3)", "LazyVStack(spacing: 3)", "LazyGrid(columns: 3, spacing: 3)", "ZStack"]), [], [loop])
        let scroll = RandomPart("ScrollView", [".frame(width: 180, height: 110)"], [list])
        var parts = [part(&dice, depth: 2, inRow: false), scroll, part(&dice, depth: 2, inRow: false)]
        if dice.chance(20) { parts.append(part(&dice, depth: 1, inRow: false)) }
        return RandomPart(dice.one(["VStack(spacing: 2)", "VStack(spacing: 2)", "ZStack"]), [".fillWidth().fillHeight()"] + (dice.chance(25) ? [".color(flip3 ? \"#ff8000\" : \"#0080ff\")"] : []), parts)
    }

    private static func question(_ dice: inout Dice, _ inRow: Bool) -> String {
        let asked = inRow && dice.chance(60) ? dice.one(["row.on", "pick == row.id", "row.id % 2 == 0", "row.on"]) : "flip\(dice.below(flips))"
        return dice.chance(30) ? "!(\(asked))" : asked
    }

    private static func condition(_ dice: inout Dice, depth: Int, inRow: Bool, _ first: RandomPart? = nil) -> RandomPart {
        let shown = first ?? part(&dice, depth: depth - 1, inRow: inRow)
        let other = dice.chance(45) ? [part(&dice, depth: depth - 1, inRow: inRow)] : nil
        for part in [shown] + (other ?? []) where !part.head.hasPrefix("if ") && dice.chance(60) { part.style.append(transition(&dice)) }
        return RandomPart("if " + question(&dice, inRow), [], [shown], otherwise: other)
    }

    private static func transition(_ dice: inout Dice) -> String {
        func side(_ dice: inout Dice) -> String {
            let name = dice.one(["fade", "fade", "grow", "shrink"]), seconds = dice.one(["0.05", "0.1", "0.2"])
            return name + "/" + seconds + "/linear"
        }
        let enter = side(&dice), exit = side(&dice), both = enter + "|" + exit
        return ".transition(\"" + dice.one([both, both, "|" + exit, enter + "|"]) + "\")"
    }

    private static func color(_ dice: inout Dice) -> String { dice.one(["\"#ff0000\"", "\"#00c000\"", "\"#0000ff\"", "\"#ffc000\"", "\"#8000ff\"", "\"#00000080\"", ".accent", ".surface"]) }

    private static func paint(_ dice: inout Dice, _ inRow: Bool) -> String {
        guard dice.chance(30) else { return color(&dice) }
        let asked = question(&dice, inRow), a = color(&dice), b = color(&dice)
        return asked + " ? " + a + " : " + b
    }

    private static func part(_ dice: inout Dice, depth: Int, inRow: Bool) -> RandomPart {
        if depth > 0, dice.chance(depth == 1 ? 45 : 85) {
            if dice.chance(30) { return condition(&dice, depth: depth, inRow: inRow) }
            let count = 1 + dice.below(3)
            let made = RandomPart(dice.one(["ZStack", "HStack(spacing: 2)", "VStack(spacing: 2)", "ZStack(alignment: .topLeading)"]))
            for _ in 0..<count { made.children.append(part(&dice, depth: depth - 1, inRow: inRow)) }
            made.style = looks(&dice, inRow, count: dice.below(4))
            return made
        }
        let side = dice.one([8, 12, 20]), asked = question(&dice, inRow), stretches = dice.chance(20)
        let frame: String = stretches ? ".frame(width: \(asked) ? \(side) : \(side + 6), height: \(side))" : ".frame(width: \(side), height: \(side))"
        let made: RandomPart
        switch dice.below(8) {
        case 0, 1:
            let named: String = inRow && dice.chance(60) ? "Text(\"row \\(row.id)\")" : dice.one(["Text(\"Ag\")", "Text(\"some words\")"])
            made = RandomPart(named, [".font(size: " + dice.one(["10", "12", "13"]) + ")"])
        case 2: made = RandomPart("Circle()", [".fill(" + paint(&dice, inRow) + ")", frame])
        case 3: made = RandomPart("Rect()", [frame, gradient(&dice)])
        case 4, 5: made = RandomPart("Image(\"\(dice.one(["photo", "photo", "late", "moving", "gone"]))\")", [frame])
        default: made = RandomPart("Rect()", [".fill(" + paint(&dice, inRow) + ")", frame])
        }
        made.style += looks(&dice, inRow, count: dice.chance(35) ? 1 : 0)
        return made
    }

    private static func gradient(_ dice: inout Dice) -> String {
        let a = color(&dice), b = color(&dice), colors = "colors: [" + a + ", " + b + "]", start = String(Double(dice.below(30)) / 10)
        switch dice.below(3) {
        case 0: return ".gradient(" + colors + ", angle: 90)"
        case 1: return ".gradient(type: \"conic\", " + colors + ", startAngle: " + start + ")"
        default: return ".gradient(type: \"radial\", " + colors + ")"
        }
    }

    private static func looks(_ dice: inout Dice, _ inRow: Bool, count: Int) -> [String] {
        var found: [String] = []
        for _ in 0..<count { found.append(look(&dice, inRow)) }
        return found
    }

    private static func either(_ dice: inout Dice, _ inRow: Bool, _ name: String, _ a: String, _ b: String) -> String {
        let asked = question(&dice, inRow)
        return "." + name + "(" + asked + " ? " + a + " : " + b + ")"
    }

    private static func look(_ dice: inout Dice, _ inRow: Bool) -> String {
        switch dice.below(22) {
        case 0, 1: return ".padding(" + dice.one(["1", "3", "4.5"]) + ")"
        case 2, 3, 4: return ".background(" + paint(&dice, inRow) + ")"
        case 5: return either(&dice, inRow, "cornerRadius", "2", "8")
        case 6: return ".cornerRadius(6).clip()"
        case 7: return ".border(" + paint(&dice, inRow) + ", " + dice.one(["1", "1.5"]) + ")"
        case 8: return ".background(" + color(&dice) + ").shadow(color: \"#000000\", radius: " + dice.one(["2", "6"]) + ", y: 2, opacity: 0.8)"
        case 9, 10: return either(&dice, inRow, "opacity", "0.4", "1")
        case 11: return either(&dice, inRow, "scale", "0.8", "1")
        case 12: return either(&dice, inRow, "rotation", "15", "0")
        case 13: return ".hoverColor(" + color(&dice) + ").onTap {}"
        case 14, 15: return ".animation(duration: " + dice.one(["0.05", "0.1", "0.2"]) + ")"
        case 16: return ".keyframes(opacity: [1, 0.2, 1], duration: 0.3, repeat: true)"
        case 17: return either(&dice, inRow, "blur", "2", "0")
        case 18: return either(&dice, inRow, "zIndex", "1", "0")
        case 19: return ".offset(x: " + question(&dice, inRow) + " ? 3 : 0, y: 1)"
        case 20: return ".color(" + paint(&dice, inRow) + ")"
        default: return ".clip()"
        }
    }
}
