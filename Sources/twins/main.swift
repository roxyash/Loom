import Foundation
import LoomCompiler
import LoomCore
import LoomFuzz

func digest(_ bytes: some Sequence<UInt8>) -> String {
    var hash: UInt64 = 0xcbf2_9ce4_8422_2325
    for byte in bytes { hash = (hash ^ UInt64(byte)) &* 0x100_0000_01b3 }
    return String(hash, radix: 16)
}

func outcome(_ source: String) -> String {
    var warnings: [String] = []
    do {
        let (document, map) = try LoomCompiler.compileWithSourceMap(source, warnings: { warnings.append("\($0)") })
        return "ok " + digest(document.encoded()) + " " + digest(map.sorted { $0.key < $1.key }.map { "\($0)" }.joined().utf8) + " \(warnings.count) " + digest(warnings.joined().utf8)
    } catch {
        return "no \(error) \(warnings.count) " + digest(warnings.joined().utf8)
    }
}

func tokens(_ source: String) -> String {
    digest(LoomSyntax.tokens(source).map { "\($0.kind)\($0.range.location),\($0.range.length)" }.joined().utf8)
}

let pieces = ["(", ")", "(", ")", "\"", "\"", "\\", "\\(", "\\(", "/", "*", "//", "/*", "*/", "\n", "\r\n", "\r", "\"\"\"", "a", "name", " ", " ", ",", "1", "+", "?", ":", "é", "e\u{301}", "\u{301}", "👩‍👩‍👧", "🇺🇦", "漢字", "\u{1}", "\u{2}", "\\n", "\\t", "\\d", "\\\"", "[", "]", "{", "}", ".", "%", "\u{200d}", "\u{feff}", "\u{0}", "\u{212a}", "K"]

func soup(_ rng: inout LoomFuzzRng) -> String {
    var text = String(repeating: " ", count: rng.chance(30) ? 600 : 0) + "state name = \"n\"\nstate a = 1\nstate é = 2\nVStack { Text(\""
    let balanced = rng.chance(60)
    for _ in 0..<rng.below(rng.chance(5) ? 400 : 14) {
        if balanced {
            text += rng.pick(["\\(name)", "\\(a + 1)", "\\((a))", "\\(\"in \\(a) )\")", "\\(name + \")\")", "\\(a /* ) \" */)", "\\(a // )\n)", "\\(a // )\r\n)", "\\(\"\"\"x \" ) y\"\"\")", "\\(é)", "\\(a)\u{301}", "é", "e\u{301}", "👩‍👩‍👧", "\r\n", "\n", " text ", "(", ")", "\u{301}", "漢", "\\d", "\\n", "%"])
        } else {
            text += rng.pick(pieces)
        }
    }
    return text + "\") }"
}

struct Scoped {
    var rng: LoomFuzzRng
    let names = ["a", "b", "c", "K", "\u{212a}", "é", "e\u{301}", "item", "index", "title", "value", "state0"]

    mutating func name() -> String { rng.pick(names) }

    mutating func expression(_ depth: Int) -> String {
        guard depth > 0, rng.chance(75) else { return rng.chance(70) ? name() : "\(rng.below(9))" }
        switch rng.below(8) {
        case 0, 1: return "(\(expression(depth - 1)) + \(expression(depth - 1)))"
        case 2: return "\"\\(\(expression(depth - 1)))-\\(\(name()))\""
        case 3: return "f(\(expression(depth - 1)), \(name()))"
        case 4: return "[1, \(name())].map(\(name()) => \(expression(depth - 1)))"
        case 5: return "(\(name()) == \(name()) ? \(expression(depth - 1)) : \(name()))"
        case 6: return "g(\(expression(depth - 1)), \(name()) => \(expression(depth - 1)))"
        default: return "[\"k\": \(expression(depth - 1))].k"
        }
    }

    mutating func statements(_ depth: Int) -> String {
        (0..<(1 + rng.below(4))).map { _ -> String in
            switch rng.below(6) {
            case 0: return "let \(name()) = \(expression(2))"
            case 1: return "var \(name()) = \(expression(2))"
            case 2: return "\(name()) = \(expression(2))"
            case 3: return "\(name()) += 1"
            case 4 where depth > 0: return "if \(name()) == 1 { \(statements(depth - 1)) } else { \(statements(depth - 1)) }"
            case 5 where depth > 0: return "for \(name()) in [1, 2] { \(statements(depth - 1)) }"
            default: return "emit(\"e\", \(expression(1)))"
            }
        }.joined(separator: "; ")
    }

    mutating func views(_ depth: Int) -> String {
        (0..<(1 + rng.below(3))).map { _ -> String in
            guard depth > 0 else { return "Text(\(expression(2)))" }
            switch rng.below(9) {
            case 0: return "let \(name()) = \(expression(2))"
            case 1: return "let \(name()) = \(name()) => \(expression(1))"
            case 2: return "for \(name()) in [\(name()), 2] { \(views(depth - 1)) }"
            case 3: return "for \(name()), \(name()) in state0List { \(views(depth - 1)) }"
            case 4: return "Part\(rng.below(2))(\(expression(2)), \(expression(1))) { \(views(depth - 1)) }"
            case 5: return "Button(\(expression(1))) { \(statements(2)) }"
            case 6: return "if \(expression(1)) == \(name()) { \(views(depth - 1)) } else { \(views(depth - 1)) }"
            case 7: return "VStack { \(views(depth - 1)) }.padding(\(name()))"
            default: return "Text(\(expression(3)))"
            }
        }.joined(separator: "\n")
    }

    mutating func program() -> String {
        var states = Set<String>()
        var text = ""
        for _ in 0..<(4 + rng.below(8)) {
            let slot = name()
            if states.insert(slot).inserted { text += "state \(slot) = \(rng.below(9))\n" }
        }
        text += "state state0List = [1, 2, 3]\n"
        text += "func f(\(rng.pick(["a, b", "item, K", "e\u{301}, value"]))) = \(rng.chance(50) ? "a" : "1")\n"
        text += "func g(value, transform: fn) = transform(value)\n"
        for part in 0..<2 {
            let first = name()
            var second = name()
            while second == first { second = name() }
            text += "component Part\(part)(\(first), \(second) = \(rng.chance(50) ? first : "2")) { VStack { \(views(part == 0 ? 1 : 2)); content } }\n"
        }
        return text + "VStack { \(views(3)) }"
    }
}

let kind = CommandLine.arguments[1], seed = UInt64(CommandLine.arguments[2])!, count = Int(CommandLine.arguments[3])!
for iteration in 0..<count {
    var rng = LoomFuzzRng(seed: seed, iteration: iteration)
    let source: String
    switch kind {
    case "soup": source = soup(&rng)
    case "grammar":
        var grammar = LoomFuzzGrammar(rng: rng)
        source = grammar.program()
    case "scopes":
        var scoped = Scoped(rng: rng)
        source = scoped.program()
    default: source = String(decoding: LoomFuzz.input(LoomFuzz.Target(rawValue: kind)!, seed: seed, iteration: iteration), as: UTF8.self)
    }
    if CommandLine.arguments.count > 4 { print(source) }
    print(iteration, digest(source.utf8), outcome(source), tokens(source))
}
