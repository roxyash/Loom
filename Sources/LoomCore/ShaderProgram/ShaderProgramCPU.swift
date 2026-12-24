import Foundation

public final class LoomShaderMachine {
    public typealias Sampler = (LoomShaderImage, SIMD2<Float>, Float?) -> SIMD4<Float>

    typealias Registers = [SIMD4<Float>]
    typealias Code = (inout Registers) -> SIMD4<Float>
    typealias Step = (inout Registers) -> Void
    typealias Block = (inout Registers) -> Flow

    enum Flow {
        case next, exit, skip, done
    }

    final class SamplerBox {
        var sample: Sampler = { _, _, _ in .zero }
    }

    public static let maxRegisters = 262_144
    static let maxLevels = 256

    public let kind: LoomShaderKind
    var registers: Registers
    private let entry: Code
    private let prelude: Step?
    private var stale = true
    private let result: Int
    private let inputs: [Int]
    private let arguments: Int
    private let samplers = SamplerBox()

    public var sampler: Sampler {
        get { samplers.sample }
        set { samplers.sample = newValue }
    }

    public init(_ program: LoomShaderProgram) throws {
        var b = LoomShaderMachineBuilder(program: program, samplers: samplers)
        try b.build()
        kind = program.kind
        registers = b.initial
        entry = b.entry
        prelude = b.prelude
        result = b.result
        inputs = b.inputs
        arguments = b.arguments
    }

    public func set(_ input: LoomShaderInput, _ v: SIMD4<Float>) {
        let at = inputs[input.rawValue]
        guard at >= 0 else { return }
        registers[at] = input.type.isScalar ? SIMD4(repeating: v.x) : v
        if input.steady { stale = true }
    }

    public func set(_ input: LoomShaderInput, _ values: [Float]) {
        let at = inputs[input.rawValue], type = input.type
        guard at >= 0, let first = values.first else { return }
        if input.steady { stale = true }
        if type.isScalar { return registers[at] = SIMD4(repeating: first) }
        for k in 0 ..< min(values.count, type.components) { registers[at + k / type.size][k % type.size] = values[k] }
    }

    public func uses(_ input: LoomShaderInput) -> Bool { inputs[input.rawValue] >= 0 }

    public func setArgument(_ index: Int, _ v: SIMD4<Float>) {
        guard (0 ..< 8).contains(index) else { return }
        registers[arguments + index] = v
        stale = true
    }

    public func place() -> [Float] {
        _ = shade()
        guard kind == .place else { return [] }
        return (0 ..< 16).map { registers[result + $0 / 4][$0 % 4] }
    }

    public func run() -> SIMD4<Float> {
        let v = shade()
        return kind == .distortion ? SIMD4(v.x, v.y, 0, 0) : v
    }

    private func shade() -> SIMD4<Float> {
        if stale {
            prelude?(&registers)
            stale = false
        }
        return entry(&registers)
    }
}

private typealias Lanes = SIMD4<Float>
private typealias Words = SIMD4<UInt32>
private typealias Whole = SIMD4<Int32>

@inline(__always) private func words(_ v: Lanes) -> Words { Words(v.x.bitPattern, v.y.bitPattern, v.z.bitPattern, v.w.bitPattern) }
@inline(__always) private func whole(_ v: Lanes) -> Whole { Whole(truncatingIfNeeded: words(v)) }
@inline(__always) private func lanes(_ v: Words) -> Lanes { Lanes(Float(bitPattern: v.x), Float(bitPattern: v.y), Float(bitPattern: v.z), Float(bitPattern: v.w)) }
@inline(__always) private func lanes(_ v: Whole) -> Lanes { lanes(Words(truncatingIfNeeded: v)) }
@inline(__always) private func int(_ v: Lanes) -> Int32 { Int32(bitPattern: v.x.bitPattern) }
@inline(__always) private func uint(_ v: Lanes) -> UInt32 { v.x.bitPattern }
@inline(__always) private func all(_ v: Float) -> Lanes { Lanes(repeating: v) }
@inline(__always) private func all(_ v: Bool) -> Lanes { Lanes(repeating: v ? 1 : 0) }

@inline(__always) private func each(_ v: Lanes, _ n: Int, _ f: (Float) -> Float) -> Lanes {
    switch n {
    case 1: return all(f(v.x))
    case 2: return Lanes(f(v.x), f(v.y), 0, 0)
    case 3: return Lanes(f(v.x), f(v.y), f(v.z), 0)
    default: return Lanes(f(v.x), f(v.y), f(v.z), f(v.w))
    }
}

@inline(__always) private func each(_ a: Lanes, _ b: Lanes, _ n: Int, _ f: (Float, Float) -> Float) -> Lanes {
    switch n {
    case 1: return all(f(a.x, b.x))
    case 2: return Lanes(f(a.x, b.x), f(a.y, b.y), 0, 0)
    case 3: return Lanes(f(a.x, b.x), f(a.y, b.y), f(a.z, b.z), 0)
    default: return Lanes(f(a.x, b.x), f(a.y, b.y), f(a.z, b.z), f(a.w, b.w))
    }
}

@inline(__always) private func least(_ a: Lanes, _ b: Lanes) -> Lanes { a.replacing(with: b, where: b .< a) }
@inline(__always) private func most(_ a: Lanes, _ b: Lanes) -> Lanes { a.replacing(with: b, where: b .>= a) }

@inline(__always) private func dot(_ a: Lanes, _ b: Lanes, _ n: Int) -> Float {
    let p = a * b
    var s = 0 + p.x
    if n > 1 { s += p.y }
    if n > 2 { s += p.z }
    if n > 3 { s += p.w }
    return s
}

private enum Value {
    typealias Registers = LoomShaderMachine.Registers
    typealias Code = LoomShaderMachine.Code

    case constant(Lanes)
    case register(Int)
    case code(Code)

    var code: Code {
        switch self {
        case let .constant(v): return { _ in v }
        case let .register(i): return { r in r[i] }
        case let .code(f): return f
        }
    }

    @inline(__always) func map(_ f: @escaping (Lanes) -> Lanes) -> Value {
        switch self {
        case let .constant(v): return .constant(f(v))
        case let .register(i): return .code { r in f(r[i]) }
        case let .code(a): return .code { r in f(a(&r)) }
        }
    }

    @inline(__always) func with(_ other: Value, _ f: @escaping (Lanes, Lanes) -> Lanes) -> Value {
        if case let .constant(x) = self, case let .constant(y) = other { return .constant(f(x, y)) }
        let a = code, b = other.code
        return .code { r in
            let x = a(&r)
            return f(x, b(&r))
        }
    }

    @inline(__always) func with(_ second: Value, _ third: Value, _ f: @escaping (Lanes, Lanes, Lanes) -> Lanes) -> Value {
        if case let .constant(x) = self, case let .constant(y) = second, case let .constant(z) = third { return .constant(f(x, y, z)) }
        let a = code, b = second.code, c = third.code
        return .code { r in
            let x = a(&r), y = b(&r)
            return f(x, y, c(&r))
        }
    }

    @inline(__always) func joined(_ other: Value, _ f: @escaping (Lanes, Lanes) -> Lanes) -> Value {
        switch (self, other) {
        case let (.constant(x), .constant(y)): return .constant(f(x, y))
        case let (.constant(x), .register(j)): return .code { r in f(x, r[j]) }
        case let (.constant(x), .code(b)): return .code { r in f(x, b(&r)) }
        case let (.register(i), .constant(y)): return .code { r in f(r[i], y) }
        case let (.register(i), .register(j)): return .code { r in f(r[i], r[j]) }
        case let (.register(i), .code(b)): return .code { r in
                let y = b(&r)
                return f(r[i], y)
            }
        case let (.code(a), .constant(y)): return .code { r in f(a(&r), y) }
        case let (.code(a), .register(j)): return .code { r in
                let x = a(&r)
                return f(x, r[j])
            }
        case let (.code(a), .code(b)): return .code { r in
                let x = a(&r)
                return f(x, b(&r))
            }
        }
    }

    @inline(__always) func test(_ other: Value, _ f: @escaping (Lanes, Lanes) -> Bool) -> (inout Registers) -> Bool {
        let a = code
        if case let .constant(y) = other { return { r in f(a(&r), y) } }
        let b = other.code
        return { r in
            let x = a(&r)
            return f(x, b(&r))
        }
    }
}

private extension LoomShaderExpr {
    var parts: [LoomShaderExpr] {
        switch self {
        case .float, .int, .uint, .bool, .local, .global, .input: return []
        case let .argument(a), let .unary(_, a), let .convert(_, a), let .swizzle(a, _): return [a]
        case let .binary(_, a, b), let .index(a, b): return [a, b]
        case let .select(a, b, c): return [a, b, c]
        case let .call(_, list), let .intrinsic(_, list), let .construct(_, list): return list
        case let .sample(_, uv, lod): return lod.map { [uv, $0] } ?? [uv]
        }
    }
}

private extension LoomShaderInput {
    var steady: Bool {
        switch self {
        case .time, .scale, .size, .targetSize, .camera, .light, .viewport, .surfaceModel: return true
        default: return false
        }
    }
}

private extension LoomShaderType {
    var registers: Int { columns * max(count, 1) }
}

struct LoomShaderMachineBuilder {
    fileprivate typealias Registers = LoomShaderMachine.Registers
    fileprivate typealias Code = LoomShaderMachine.Code
    fileprivate typealias Step = LoomShaderMachine.Step
    fileprivate typealias Block = LoomShaderMachine.Block
    fileprivate typealias Test = (inout Registers) -> Bool

    fileprivate enum Part {
        case step(Step)
        case block(Block)

        var block: Block {
            switch self {
            case let .step(f): return { r in
                    f(&r)
                    return .next
                }
            case let .block(f): return f
            }
        }
    }

    private struct Function {
        let locals: [Int]
        let result: Int
        let code: Code
        let zeroed: [Int]
        let levels: Int
        let steady: Bool
    }

    let program: LoomShaderProgram
    let samplers: LoomShaderMachine.SamplerBox
    var initial: LoomShaderMachine.Registers = []
    var entry: LoomShaderMachine.Code = { _ in .zero }
    var prelude: LoomShaderMachine.Step?
    var result = 0
    var inputs = Array(repeating: -1, count: LoomShaderInput.allCases.count)
    var arguments = 0
    private var globals: [Int] = []
    private var functions: [Function] = []
    private var function: LoomShaderFunction?
    private var locals: [Int] = []
    private var returned = 0
    private var hoisted: [Part] = []
    private var single: Set<Int> = []
    private var steady: Set<Int> = []
    private var hoisting = false
    private var level = 0
    private var deepest = 0

    init(program: LoomShaderProgram, samplers: LoomShaderMachine.SamplerBox) {
        self.program = program
        self.samplers = samplers
    }

    private func fail() -> LoomShaderProgramError { LoomShaderProgramError("shader program does not fit the CPU evaluator") }

    private mutating func alloc(_ n: Int) throws -> Int {
        let at = initial.count
        guard at + n <= LoomShaderMachine.maxRegisters else { throw fail() }
        initial += Array(repeating: .zero, count: n)
        return at
    }

    mutating func build() throws {
        try program.validate()
        arguments = try alloc(8)
        for input in LoomShaderInput.allCases where input.available(in: program.kind) {
            inputs[input.rawValue] = try alloc(input.type.registers)
        }
        for (i, t) in program.globals.enumerated() {
            let at = try alloc(t.registers)
            globals.append(at)
            for (k, v) in program.globalValues[i].enumerated() {
                let code = try value(v).code
                initial[at + k] = code(&initial)
            }
        }
        for f in program.functions {
            function = f
            locals = try f.locals.map { try alloc($0.registers) }
            returned = try alloc(f.returns.registers)
            deepest = 0
            let bare = unset(f)
            single = once(f).subtracting(bare)
            steady = []
            let code = try body(f)
            guard deepest <= LoomShaderMachine.maxLevels else { throw fail() }
            var zeroed = bare.sorted().flatMap { slot in (0 ..< f.locals[slot].registers).map { locals[slot] + $0 } }
            if case .result = f.body.last {} else { zeroed += (0 ..< f.returns.registers).map { returned + $0 } }
            functions.append(Function(locals: locals, result: returned, code: code, zeroed: zeroed, levels: deepest, steady: isSteady(f)))
        }
        entry = functions[functions.count - 1].code
        result = returned
        if case let .step(all) = sequence(hoisted[...]), !hoisted.isEmpty { prelude = all }
    }

    private func isSteady(_ f: LoomShaderFunction) -> Bool {
        func steady(_ e: LoomShaderExpr) -> Bool { isSteady(e) { _ in true } }
        func steady(_ body: [LoomShaderStmt]) -> Bool {
            body.allSatisfy { s in
                switch s {
                case let .assign(_, path, e): return steady(e) && path.allSatisfy { if case let .index(i) = $0 { return steady(i) } else { return true } }
                case let .branch(c, a, b): return steady(c) && steady(a) && steady(b)
                case let .loop(_, _, _, _, body): return steady(body)
                case let .result(e): return e.map(steady) ?? true
                case .exit, .skip: return true
                }
            }
        }
        return steady(f.body)
    }

    private func isSteady(_ e: LoomShaderExpr, _ local: (Int) -> Bool) -> Bool {
        switch e {
        case let .local(slot): return local(slot)
        case let .input(i): return i.steady
        case .sample: return false
        case let .call(f, args): return functions[f].steady && args.allSatisfy { isSteady($0, local) }
        default: return e.parts.allSatisfy { isSteady($0, local) }
        }
    }

    private mutating func hoist<T>(_ e: LoomShaderExpr, _ make: (inout Self) throws -> T) rethrows -> T? {
        guard !hoisting, !e.parts.isEmpty, function != nil, isSteady(e, { steady.contains($0) }) else { return nil }
        hoisting = true
        defer { hoisting = false }
        return try make(&self)
    }

    private func once(_ f: LoomShaderFunction) -> Set<Int> {
        var counts = Array(repeating: 0, count: f.locals.count)
        func walk(_ body: [LoomShaderStmt]) {
            for s in body {
                switch s {
                case let .assign(slot, path, _): counts[slot] += path.isEmpty ? 1 : 2
                case let .branch(_, a, b):
                    walk(a)
                    walk(b)
                case let .loop(slot, _, _, _, body):
                    counts[slot] += 2
                    walk(body)
                case .result, .exit, .skip: break
                }
            }
        }
        walk(f.body)
        return Set(counts.indices.filter { $0 >= f.parameters && counts[$0] == 1 })
    }

    private mutating func body(_ f: LoomShaderFunction) throws -> Code {
        let at = returned
        var parts = try nested { b in try f.body.dropLast().compactMap { try b.stmt($0) } }
        if case let .result(e?)? = f.body.last, !f.returns.isMatrix, case let .step(first) = sequence(parts[...]) {
            let last = try nested { try $0.value(e).code }
            if parts.isEmpty { return last }
            return { r in
                first(&r)
                return last(&r)
            }
        }
        if let last = f.body.last, let part = try nested({ try $0.stmt(last) }) { parts.append(part) }
        let run = sequence(parts[...]).block
        return { r in
            _ = run(&r)
            return r[at]
        }
    }

    private func unset(_ f: LoomShaderFunction) -> Set<Int> {
        var bare: Set<Int> = []
        func read(_ e: LoomShaderExpr, _ known: Set<Int>) {
            if case let .local(slot) = e, !known.contains(slot) { bare.insert(slot) }
            for part in e.parts { read(part, known) }
        }
        func walk(_ body: [LoomShaderStmt], _ known: inout Set<Int>) {
            for s in body {
                switch s {
                case let .assign(slot, path, e):
                    read(e, known)
                    for case let .index(i) in path { read(i, known) }
                    if path.isEmpty { known.insert(slot) } else if !known.contains(slot) { bare.insert(slot) }
                case let .branch(c, a, b):
                    read(c, known)
                    var yes = known, no = known
                    walk(a, &yes)
                    walk(b, &no)
                    known = yes.intersection(no)
                case let .loop(slot, _, _, _, body):
                    var inner = known.union([slot])
                    walk(body, &inner)
                case let .result(e): if let e { read(e, known) }
                case .exit, .skip: break
                }
            }
        }
        var known = Set(0 ..< f.parameters)
        walk(f.body, &known)
        return bare
    }

    private mutating func nested<T>(_ make: (inout Self) throws -> T) rethrows -> T {
        level += 1
        deepest = max(deepest, level)
        defer { level -= 1 }
        return try make(&self)
    }

    private func type(_ e: LoomShaderExpr) -> LoomShaderType {
        (try? program.type(of: e, in: function, function: functions.count)) ?? .float
    }

    private func sequence(_ parts: ArraySlice<Part>) -> Part {
        switch parts.count {
        case 0: return .step { _ in }
        case 1: return parts[parts.startIndex]
        default:
            let middle = parts.startIndex + parts.count / 2
            switch (sequence(parts[..<middle]), sequence(parts[middle...])) {
            case let (.step(a), .step(b)): return .step { r in
                    a(&r)
                    b(&r)
                }
            case let (.step(a), .block(b)): return .block { r in
                    a(&r)
                    return b(&r)
                }
            case let (.block(a), rest):
                let b = rest.block
                return .block { r in
                    let flow = a(&r)
                    if case .next = flow { return b(&r) }
                    return flow
                }
            }
        }
    }

    private mutating func block(_ body: [LoomShaderStmt]) throws -> Part {
        sequence(try nested { b in try body.compactMap { try b.stmt($0) } }[...])
    }

    private mutating func stmt(_ s: LoomShaderStmt) throws -> Part? {
        switch s {
        case let .assign(slot, path, e):
            if single.contains(slot), isSteady(e, { steady.contains($0) }) {
                hoisting = true
                defer { hoisting = false }
                hoisted.append(.step(try store(e, at: locals[slot])))
                steady.insert(slot)
                return nil
            }
            return .step(try assign(slot, path, e))
        case let .branch(c, a, b):
            let test = try test(c)
            switch (try block(a), try block(b)) {
            case let (.step(yes), .step(no)):
                if b.isEmpty { return .step { r in if test(&r) { yes(&r) } } }
                return .step { r in if test(&r) { yes(&r) } else { no(&r) } }
            case let (yes, no):
                let yes = yes.block, no = no.block
                return .block { r in test(&r) ? yes(&r) : no(&r) }
            }
        case let .loop(slot, start, count, step, body):
            let at = locals[slot]
            @inline(__always) func counter(_ k: Int) -> Lanes { all(Float(bitPattern: UInt32(bitPattern: start &+ Int32(k) &* step))) }
            switch try block(body) {
            case let .step(inner): return .step { r in
                    for k in 0 ..< count {
                        r[at] = counter(k)
                        inner(&r)
                    }
                }
            case let .block(inner): return .block { r in
                    for k in 0 ..< count {
                        r[at] = counter(k)
                        switch inner(&r) {
                        case .exit: return .next
                        case .done: return .done
                        default: continue
                        }
                    }
                    return .next
                }
            }
        case let .result(e):
            guard let e else { return .block { _ in .done } }
            let store = try store(e, at: returned)
            return .block { r in
                store(&r)
                return .done
            }
        case .exit: return .block { _ in .exit }
        case .skip: return .block { _ in .skip }
        }
    }

    private mutating func store(_ e: LoomShaderExpr, at: Int) throws -> Step {
        let t = type(e)
        if t.registers == 1 {
            switch try value(e) {
            case let .constant(v): return { r in r[at] = v }
            case let .register(i): return { r in r[at] = r[i] }
            case let .code(f): return { r in
                    let v = f(&r)
                    r[at] = v
                }
            }
        }
        let (code, from) = try columns(e), n = t.registers
        return { r in
            code?(&r)
            for k in 0 ..< n { r[at + k] = r[from + k] }
        }
    }

    private mutating func assign(_ slot: Int, _ path: [LoomShaderPathStep], _ e: LoomShaderExpr) throws -> Step {
        var t = function!.locals[slot], base = locals[slot]
        if path.isEmpty { return try store(e, at: base) }
        var moves: [(index: Offset, width: Int)] = [], lanes: [Int]?, lane: Offset?
        for step in path {
            switch step {
            case let .swizzle(c): lanes = c
            case let .index(i):
                if t.isVector {
                    lane = try index(i, t.size).code
                } else {
                    let width = t.element.registers
                    switch try index(i, t.isArray ? t.count : t.columns) {
                    case let .fixed(k): base += k * width
                    case let .code(f): moves.append((f, width))
                    }
                }
                t = t.element
            }
        }
        let place: Offset
        switch moves.count {
        case 0:
            let at = base
            place = { _ in at }
        case 1:
            let at = base, (index, width) = moves[0]
            place = { r in at + index(&r) * width }
        default:
            let at = base, (first, wide) = moves[0], (second, narrow) = moves[1]
            place = { r in
                let i = first(&r)
                return at + i * wide + second(&r) * narrow
            }
        }
        if t.registers > 1 {
            let (code, from) = try columns(e), n = t.registers
            return { r in
                code?(&r)
                let at = place(&r)
                for k in 0 ..< n { r[at + k] = r[from + k] }
            }
        }
        let code = try value(e).code
        if let lane {
            return { r in
                let v = code(&r), at = place(&r)
                r[at][lane(&r)] = v.x
            }
        }
        if let lanes {
            var mask = SIMDMask<SIMD4<Int32>>(repeating: false), from = SIMD4<Int>(0, 0, 0, 0)
            for (k, lane) in lanes.enumerated() {
                mask[lane] = true
                from[lane] = k
            }
            if lanes.count == 1 {
                return { r in
                    let v = code(&r), at = place(&r)
                    r[at].replace(with: v, where: mask)
                }
            }
            return { r in
                let v = code(&r), at = place(&r)
                r[at].replace(with: Lanes(v[from.x], v[from.y], v[from.z], v[from.w]), where: mask)
            }
        }
        return { r in
            let v = code(&r), at = place(&r)
            r[at] = v
        }
    }

    fileprivate typealias Offset = (inout Registers) -> Int

    private enum Index {
        case fixed(Int)
        case code(Offset)

        var code: Offset {
            switch self {
            case let .fixed(k): return { _ in k }
            case let .code(f): return f
            }
        }
    }

    private mutating func index(_ e: LoomShaderExpr, _ count: Int) throws -> Index {
        let unsigned = type(e).scalar == .uint, last = count - 1
        @inline(__always) func clamped(_ v: Lanes) -> Int { unsigned ? Int(min(uint(v), UInt32(last))) : Int(max(0, min(int(v), Int32(last)))) }
        switch try value(e) {
        case let .constant(v): return .fixed(clamped(v))
        case let .register(i): return .code { r in clamped(r[i]) }
        case let .code(f): return .code { r in clamped(f(&r)) }
        }
    }

    private mutating func value(_ e: LoomShaderExpr) throws -> Value {
        try hoist(e) { b in
            let v = try b.nested { try $0.vector(e) }
            guard case let .code(f) = v else { return v }
            let at = try b.alloc(1)
            b.hoisted.append(.step { r in
                let v = f(&r)
                r[at] = v
            })
            return .register(at)
        } ?? nested { try $0.vector(e) }
    }

    private mutating func test(_ e: LoomShaderExpr) throws -> Test {
        if case let .register(at)? = try hoist(e, { b in
            let test = try b.nested { try $0.condition(e) }, at = try b.alloc(1)
            b.hoisted.append(.step { r in
                let v = test(&r)
                r[at] = all(v)
            })
            return Value.register(at)
        }) { return { r in r[at].x != 0 } }
        return try nested { try $0.condition(e) }
    }

    private mutating func columns(_ e: LoomShaderExpr) throws -> (Step?, Int) {
        try hoist(e) { b in
            let (code, at) = try b.nested { try $0.matrix(e) }
            if let code { b.hoisted.append(.step(code)) }
            return (nil, at)
        } ?? nested { try $0.matrix(e) }
    }

    private mutating func condition(_ e: LoomShaderExpr) throws -> Test {
        switch e {
        case let .unary(.not, a):
            let a = try test(a)
            return { r in !a(&r) }
        case let .binary(.and, a, b):
            let a = try test(a), b = try test(b)
            return { r in a(&r) && b(&r) }
        case let .binary(.or, a, b):
            let a = try test(a), b = try test(b)
            return { r in a(&r) || b(&r) }
        case let .binary(op, a, b):
            let scalar = type(a).scalar, a = try value(a), b = try value(b)
            switch (op, scalar) {
            case (.less, .float): return a.test(b) { $0.x < $1.x }
            case (.lessEqual, .float): return a.test(b) { $0.x <= $1.x }
            case (.greater, .float): return a.test(b) { $0.x > $1.x }
            case (.greaterEqual, .float): return a.test(b) { $0.x >= $1.x }
            case (.less, .int): return a.test(b) { int($0) < int($1) }
            case (.lessEqual, .int): return a.test(b) { int($0) <= int($1) }
            case (.greater, .int): return a.test(b) { int($0) > int($1) }
            case (.greaterEqual, .int): return a.test(b) { int($0) >= int($1) }
            case (.less, _): return a.test(b) { uint($0) < uint($1) }
            case (.lessEqual, _): return a.test(b) { uint($0) <= uint($1) }
            case (.greater, _): return a.test(b) { uint($0) > uint($1) }
            case (.greaterEqual, _): return a.test(b) { uint($0) >= uint($1) }
            case (.equal, .float), (.equal, .bool): return a.test(b) { $0.x == $1.x }
            case (.notEqual, .float), (.notEqual, .bool): return a.test(b) { $0.x != $1.x }
            case (.equal, _): return a.test(b) { uint($0) == uint($1) }
            default: return a.test(b) { uint($0) != uint($1) }
            }
        default:
            let code = try vector(e).code
            return { r in code(&r).x != 0 }
        }
    }

    private mutating func vector(_ e: LoomShaderExpr) throws -> Value {
        let t = type(e), n = t.size
        switch e {
        case let .float(v): return .constant(all(v))
        case let .int(v): return .constant(all(Float(bitPattern: UInt32(bitPattern: v))))
        case let .uint(v): return .constant(all(Float(bitPattern: v)))
        case let .bool(v): return .constant(all(v))
        case let .local(slot): return .register(locals[slot])
        case let .global(i): return .register(globals[i])
        case let .input(i): return .register(max(inputs[i.rawValue], 0))
        case let .argument(i):
            let base = arguments
            switch try index(i, 8) {
            case let .fixed(k): return .register(base + k)
            case let .code(f): return .code { r in r[base + f(&r)] }
            }
        case .unary(.not, _), .binary(.and, _, _), .binary(.or, _, _): return truth(try condition(e))
        case let .unary(op, a):
            let a = try value(a)
            if op == .bitNot { return a.map { lanes(~words($0)) } }
            if t.scalar == .float { return a.map { Lanes(-$0.x, -$0.y, -$0.z, -$0.w) } }
            return a.map { lanes(0 &- whole($0)) }
        case let .binary(op, a, b):
            switch op {
            case .less, .lessEqual, .greater, .greaterEqual, .equal, .notEqual: return truth(try condition(e))
            default: return try binary(op, a, b, t)
            }
        case let .select(c, a, b):
            let test = try test(c), yes = try value(a).code, no = try value(b).code
            return .code { r in test(&r) ? yes(&r) : no(&r) }
        case let .call(f, args): return .code(try call(f, args))
        case let .intrinsic(k, args): return try intrinsic(k, args)
        case let .construct(_, args): return try construct(args, n)
        case let .convert(s, a):
            let from = type(a).scalar, a = try value(a)
            switch (from, s) {
            case (.float, .int): return a.map { v in lanes(Whole(Self.signed(v.x), Self.signed(v.y), Self.signed(v.z), Self.signed(v.w))) }
            case (.float, .uint): return a.map { v in lanes(Words(Self.unsigned(v.x), Self.unsigned(v.y), Self.unsigned(v.z), Self.unsigned(v.w))) }
            case (.int, .float): return a.map { v in Lanes(whole(v)) }
            case (.uint, .float): return a.map { v in Lanes(words(v)) }
            default: return a
            }
        case let .swizzle(a, c):
            let a = try value(a)
            if c.count > 1, c.enumerated().allSatisfy({ $0.offset == $0.element }) { return a }
            if c.count == 1 {
                let lane = c[0]
                return a.map { all($0[lane]) }
            }
            let x = c[0], y = c[1], z = c.count > 2 ? c[2] : 0, w = c.count > 3 ? c[3] : 0
            return a.map { Lanes($0[x], $0[y], $0[z], $0[w]) }
        case let .index(a, i):
            let from = type(a)
            if from.isVector {
                let a = try value(a).code
                switch try index(i, from.size) {
                case let .fixed(k): return .code { r in all(a(&r)[k]) }
                case let .code(f): return .code { r in
                        let v = a(&r)
                        return all(v[f(&r)])
                    }
                }
            }
            let (code, at) = try columns(a), index = try index(i, from.isArray ? from.count : from.columns)
            guard let code else {
                switch index {
                case let .fixed(k): return .register(at + k)
                case let .code(f): return .code { r in r[at + f(&r)] }
                }
            }
            let place = index.code
            return .code { r in
                code(&r)
                return r[at + place(&r)]
            }
        case let .sample(texture, uv, lod):
            let box = samplers, uv = try value(uv).code
            guard let lod else {
                return .code { r in
                    let p = uv(&r)
                    return box.sample(texture, SIMD2(p.x, p.y), nil)
                }
            }
            let level = try value(lod).code
            return .code { r in
                let p = uv(&r)
                return box.sample(texture, SIMD2(p.x, p.y), level(&r).x)
            }
        }
    }

    private func truth(_ test: @escaping Test) -> Value { .code { r in all(test(&r)) } }

    @inline(__always) private static func signed(_ v: Float) -> Int32 { v.isNaN ? 0 : Int32(max(-2_147_483_648, min(2_147_483_520, v))) }
    @inline(__always) private static func unsigned(_ v: Float) -> UInt32 { v.isNaN ? 0 : UInt32(max(0, min(4_294_967_040, v))) }

    private mutating func construct(_ args: [LoomShaderExpr], _ n: Int) throws -> Value {
        let sizes = args.map { type($0).size }, parts = try args.map { try value($0) }
        if parts.count == 1 { return parts[0] }
        if sizes.allSatisfy({ $0 == 1 }) {
            if n == 2 { return parts[0].with(parts[1]) { Lanes($0.x, $1.x, 0, 0) } }
            if n == 3 { return parts[0].with(parts[1], parts[2]) { Lanes($0.x, $1.x, $2.x, 0) } }
            return parts[0].with(parts[1]) { Lanes($0.x, $1.x, 0, 0) }.with(parts[2].with(parts[3]) { Lanes($0.x, $1.x, 0, 0) }) { Lanes($0.x, $0.y, $1.x, $1.y) }
        }
        var out = parts[0], filled = sizes[0]
        for (part, size) in zip(parts, sizes).dropFirst() {
            let one = size == 1, at = filled
            switch at {
            case 1: out = out.with(part) { one ? Lanes($0.x, $1.x, 0, 0) : Lanes($0.x, $1.x, $1.y, $1.z) }
            case 2: out = out.with(part) { one ? Lanes($0.x, $0.y, $1.x, 0) : Lanes($0.x, $0.y, $1.x, $1.y) }
            default: out = out.with(part) { Lanes($0.x, $0.y, $0.z, $1.x) }
            }
            filled += size
        }
        return out
    }

    private mutating func call(_ f: Int, _ args: [LoomShaderExpr]) throws -> Code {
        let callee = functions[f], types = program.functions[f].locals
        deepest = max(deepest, level + callee.levels)
        let code = callee.code, zeroed = callee.zeroed
        var enter: Step?
        if zeroed.count == 1 {
            let at = zeroed[0]
            enter = { r in r[at] = .zero }
        } else if !zeroed.isEmpty {
            enter = { r in for at in zeroed { r[at] = .zero } }
        }
        if args.count <= 4, !args.indices.contains(where: { types[$0].isMatrix }) {
            for (i, a) in args.enumerated().reversed() {
                let v = try value(a).code, at = callee.locals[i]
                guard let rest = enter else {
                    enter = { r in
                        let v = v(&r)
                        r[at] = v
                    }
                    continue
                }
                enter = { r in
                    let v = v(&r)
                    rest(&r)
                    r[at] = v
                }
            }
        } else {
            let width = args.indices.reduce(0) { $0 + types[$1].registers }
            var at = try alloc(width), moves: [(Int, Int)] = [], steps: [Part] = []
            for (i, a) in args.enumerated() {
                steps.append(.step(try store(a, at: at)))
                for k in 0 ..< types[i].registers { moves.append((callee.locals[i] + k, at + k)) }
                at += types[i].registers
            }
            let rest = enter
            guard case let .step(stage) = sequence(steps[...]) else { throw fail() }
            enter = { r in
                stage(&r)
                for (to, from) in moves { r[to] = r[from] }
                rest?(&r)
            }
        }
        guard let enter else { return code }
        return { r in
            enter(&r)
            return code(&r)
        }
    }

    private mutating func matrix(_ e: LoomShaderExpr) throws -> (Step?, Int) {
        let t = type(e), n = t.registers
        switch e {
        case let .local(slot): return (nil, locals[slot])
        case let .global(i): return (nil, globals[i])
        case let .input(i): return (nil, max(inputs[i.rawValue], 0))
        case let .unary(_, a):
            let (code, at) = try columns(a), to = try alloc(n)
            return ({ r in
                code?(&r)
                for k in 0 ..< n {
                    let v = r[at + k]
                    r[to + k] = Lanes(-v.x, -v.y, -v.z, -v.w)
                }
            }, to)
        case let .binary(op, a, b): return try matrix(op, a, b, n)
        case let .select(c, a, b):
            let test = try test(c), to = try alloc(n), yes = try store(a, at: to), no = try store(b, at: to)
            return ({ r in if test(&r) { yes(&r) } else { no(&r) } }, to)
        case let .call(f, args):
            let code = try call(f, args), from = functions[f].result, to = try alloc(n)
            return ({ r in
                _ = code(&r)
                for k in 0 ..< n { r[to + k] = r[from + k] }
            }, to)
        case let .intrinsic(_, args):
            let (code, at) = try columns(args[0]), to = try alloc(n)
            return ({ r in
                code?(&r)
                for column in 0 ..< n { for row in 0 ..< n { r[to + row][column] = r[at + column][row] } }
            }, to)
        case let .construct(_, args):
            let to = try alloc(n)
            if args.count == 1 {
                let code = try value(args[0]).code
                return ({ r in
                    let v = code(&r).x
                    for k in 0 ..< n {
                        var column = Lanes.zero
                        column[k] = v
                        r[to + k] = column
                    }
                }, to)
            }
            let size = t.size, whole = args.count == n
            let columns = try (0 ..< n).map { k in
                Part.step(try whole ? store(args[k], at: to + k) : {
                    let code = try construct(Array(args[k * size ..< (k + 1) * size]), size).code
                    return { r in
                        let v = code(&r)
                        r[to + k] = v
                    }
                }())
            }
            guard case let .step(all) = sequence(columns[...]) else { throw fail() }
            return (all, to)
        case let .index(a, i):
            let (code, at) = try columns(a), to = try alloc(n)
            switch try index(i, type(a).count) {
            case let .fixed(k) where code == nil: return (nil, at + k * n)
            case let index:
                let index = index.code
                return ({ r in
                    code?(&r)
                    let from = at + index(&r) * n
                    for k in 0 ..< n { r[to + k] = r[from + k] }
                }, to)
            }
        default: throw fail()
        }
    }

    private mutating func matrix(_ op: LoomShaderBinary, _ a: LoomShaderExpr, _ b: LoomShaderExpr, _ n: Int) throws -> (Step?, Int) {
        let left = type(a).isMatrix, right = type(b).isMatrix, to = try alloc(n)
        if op == .multiply, left, right {
            let (ac, x) = try columns(a), (bc, y) = try columns(b)
            return ({ r in
                ac?(&r)
                bc?(&r)
                for k in 0 ..< n { r[to + k] = Self.product(r, x, r[y + k], n) }
            }, to)
        }
        guard left, right else {
            let (code, at) = try columns(left ? a : b), scalar = try value(left ? b : a).code
            return ({ r in
                code?(&r)
                let v = scalar(&r)
                for k in 0 ..< n { r[to + k] = op == .divide ? r[at + k] / v : r[at + k] * v }
            }, to)
        }
        let (ac, x) = try columns(a), (bc, y) = try columns(b)
        return ({ r in
            ac?(&r)
            bc?(&r)
            for k in 0 ..< n {
                let v = r[x + k], w = r[y + k]
                r[to + k] = op == .add ? v + w : op == .subtract ? v - w : v / w
            }
        }, to)
    }

    @inline(__always) private static func product(_ r: LoomShaderMachine.Registers, _ m: Int, _ v: Lanes, _ n: Int) -> Lanes {
        var s = Lanes.zero + r[m] * v.x
        s += r[m + 1] * v.y
        if n > 2 { s += r[m + 2] * v.z }
        if n > 3 { s += r[m + 3] * v.w }
        return s
    }

    private mutating func binary(_ op: LoomShaderBinary, _ a: LoomShaderExpr, _ b: LoomShaderExpr, _ t: LoomShaderType) throws -> Value {
        let at = type(a), n = t.size
        if at.isMatrix {
            let (code, m) = try columns(a), v = try value(b).code
            return .code { r in
                code?(&r)
                let v = v(&r)
                return Self.product(r, m, v, n)
            }
        }
        if type(b).isMatrix {
            let v = try value(a).code, (code, m) = try columns(b)
            return .code { r in
                let v = v(&r)
                code?(&r)
                return Lanes(dot(v, r[m], n), dot(v, r[m + 1], n), n > 2 ? dot(v, r[m + 2], n) : 0, n > 3 ? dot(v, r[m + 3], n) : 0)
            }
        }
        let a = try value(a), b = try value(b)
        switch (op, at.scalar) {
        case (.add, .float): return a.joined(b) { $0 + $1 }
        case (.subtract, .float): return a.joined(b) { $0 - $1 }
        case (.multiply, .float): return a.joined(b) { $0 * $1 }
        case (.divide, .float): return a.joined(b) { $0 / $1 }
        case (.add, _): return a.with(b) { lanes(words($0) &+ words($1)) }
        case (.subtract, _): return a.with(b) { lanes(words($0) &- words($1)) }
        case (.multiply, _): return a.with(b) { lanes(words($0) &* words($1)) }
        case (.divide, .int): return a.with(b) { x, y in
                let x = whole(x), y = whole(y)
                return lanes(Whole(Self.quotient(x.x, y.x), Self.quotient(x.y, y.y), Self.quotient(x.z, y.z), Self.quotient(x.w, y.w)))
            }
        case (.divide, _): return a.with(b) { x, y in
                let x = words(x), y = words(y)
                return lanes(Words(y.x == 0 ? x.x : x.x / y.x, y.y == 0 ? x.y : x.y / y.y, y.z == 0 ? x.z : x.z / y.z, y.w == 0 ? x.w : x.w / y.w))
            }
        case (.remainder, .int): return a.with(b) { x, y in
                let x = whole(x), y = whole(y)
                return lanes(Whole(Self.rest(x.x, y.x), Self.rest(x.y, y.y), Self.rest(x.z, y.z), Self.rest(x.w, y.w)))
            }
        case (.remainder, _): return a.with(b) { x, y in
                let x = words(x), y = words(y)
                return lanes(Words(y.x == 0 ? 0 : x.x % y.x, y.y == 0 ? 0 : x.y % y.y, y.z == 0 ? 0 : x.z % y.z, y.w == 0 ? 0 : x.w % y.w))
            }
        case (.bitAnd, _): return a.with(b) { lanes(words($0) & words($1)) }
        case (.bitOr, _): return a.with(b) { lanes(words($0) | words($1)) }
        case (.bitXor, _): return a.with(b) { lanes(words($0) ^ words($1)) }
        case (.shiftLeft, _): return a.with(b) { lanes(words($0) &<< (words($1) & 31)) }
        case (.shiftRight, .int): return a.with(b) { lanes(whole($0) &>> (whole($1) & 31)) }
        default: return a.with(b) { lanes(words($0) &>> (words($1) & 31)) }
        }
    }

    @inline(__always) private static func quotient(_ a: Int32, _ b: Int32) -> Int32 { b == 0 || b == -1 && a == .min ? a : a / b }
    @inline(__always) private static func rest(_ a: Int32, _ b: Int32) -> Int32 { b == 0 || b == -1 ? 0 : a % b }

    private mutating func intrinsic(_ k: LoomShaderIntrinsic, _ args: [LoomShaderExpr]) throws -> Value {
        let first = type(args[0]), n = first.size
        if k == .determinant {
            let (code, at) = try columns(args[0])
            return .code { r in
                code?(&r)
                return all(Self.determinant(r, at, n))
            }
        }
        let values = try args.map { try value($0) }, a = values[0]
        func map(_ f: @escaping (Float) -> Float) -> Value {
            n == 1 ? a.map { all(f($0.x)) } : a.map { each($0, n, f) }
        }
        func pair(_ f: @escaping (Float, Float) -> Float) -> Value {
            n == 1 ? a.with(values[1]) { all(f($0.x, $1.x)) } : a.with(values[1]) { each($0, $1, n, f) }
        }
        if first.scalar != .float {
            let unsigned = first.scalar == .uint
            switch k {
            case .abs: return unsigned ? a : a.map { v in
                    let v = whole(v)
                    return lanes(v.replacing(with: 0 &- v, where: v .< 0))
                }
            case .min: return unsigned ? a.with(values[1]) { x, y in x.replacing(with: y, where: Self.flags(words(x) .>= words(y))) } : a.with(values[1]) { x, y in x.replacing(with: y, where: whole(x) .>= whole(y)) }
            case .max: return unsigned ? a.with(values[1]) { x, y in x.replacing(with: y, where: Self.flags(words(x) .<= words(y))) } : a.with(values[1]) { x, y in x.replacing(with: y, where: whole(x) .<= whole(y)) }
            default: return unsigned ? a.with(values[1], values[2]) { x, lo, hi in lanes(pointwiseMin(pointwiseMax(words(x), words(lo)), words(hi))) } : a.with(values[1], values[2]) { x, lo, hi in lanes(pointwiseMin(pointwiseMax(whole(x), whole(lo)), whole(hi))) }
            }
        }
        switch k {
        case .abs: return a.map { Lanes(abs($0.x), abs($0.y), abs($0.z), abs($0.w)) }
        case .min: return a.with(values[1]) { least($0, $1) }
        case .max: return a.with(values[1]) { most($0, $1) }
        case .clamp: return a.with(values[1], values[2]) { least(most($0, $1), $2) }
        case .saturate: return a.map { least(most($0, .zero), all(1)) }
        case .sign: return a.map { Lanes.zero.replacing(with: -1, where: $0 .< 0).replacing(with: 1, where: $0 .> 0) }
        case .floor: return map { $0.rounded(.down) }
        case .ceil: return map { $0.rounded(.up) }
        case .round: return map { $0.rounded(.toNearestOrAwayFromZero) }
        case .trunc: return map { $0.rounded(.towardZero) }
        case .fract: return map { $0 - $0.rounded(.down) }
        case .sqrt: return a.map { $0.squareRoot() }
        case .rsqrt: return a.map { all(1) / $0.squareRoot() }
        case .exp: return map { Foundation.exp($0) }
        case .exp2: return map { Foundation.exp2($0) }
        case .log: return map { Foundation.log($0) }
        case .log2: return map { Foundation.log2($0) }
        case .sin: return map { Foundation.sin($0) }
        case .cos: return map { Foundation.cos($0) }
        case .tan: return map { Foundation.tan($0) }
        case .asin: return map { Foundation.asin($0) }
        case .acos: return map { Foundation.acos($0) }
        case .atan: return map { Foundation.atan($0) }
        case .sinh: return map { Foundation.sinh($0) }
        case .cosh: return map { Foundation.cosh($0) }
        case .tanh: return map { Foundation.tanh($0) }
        case .radians: return a.map { $0 * 0.017453292 }
        case .degrees: return a.map { $0 * 57.29578 }
        case .fwidth, .dfdx, .dfdy: return a.map { _ in .zero }
        case .pow: return pair { Foundation.pow($0, $1) }
        case .atan2: return pair { Foundation.atan2($0, $1) }
        case .fmod: return pair { $0 - $1 * ($0 / $1).rounded(.towardZero) }
        case .mod: return pair { $0 - $1 * ($0 / $1).rounded(.down) }
        case .step: return a.with(values[1]) { all(1).replacing(with: 0, where: $1 .< $0) }
        case .mix: return a.with(values[1], values[2]) { $0 + ($1 - $0) * $2 }
        case .fma: return a.with(values[1], values[2]) { $0 * $1 + $2 }
        case .smoothstep: return a.with(values[1], values[2]) { e0, e1, x in
                let t = least(most((x - e0) / (e1 - e0), .zero), all(1))
                return t * t * (3 - 2 * t)
            }
        case .length: return a.map { all(dot($0, $0, n).squareRoot()) }
        case .dot: return a.with(values[1]) { all(dot($0, $1, n)) }
        case .distance: return a.with(values[1]) { x, y in
                let d = x - y
                return all(dot(d, d, n).squareRoot())
            }
        case .normalize: return a.map { $0 * (1 / dot($0, $0, n).squareRoot()) }
        case .cross: return a.with(values[1]) { x, y in Lanes(x.y * y.z - x.z * y.y, x.z * y.x - x.x * y.z, x.x * y.y - x.y * y.x, 0) }
        case .reflect: return a.with(values[1]) { x, y in x - (2 * dot(y, x, n)) * y }
        case .faceforward: return a.with(values[1], values[2]) { x, y, z in x * (dot(z, y, n) < 0 ? 1 : -1) }
        case .refract: return a.with(values[1], values[2]) { x, y, z in
                let eta = z.x, d = dot(y, x, n), k = 1 - eta * eta * (1 - d * d)
                return k < 0 ? .zero : eta * x - (eta * d + k.squareRoot()) * y
            }
        case .transpose, .determinant: throw fail()
        }
    }

    @inline(__always) private static func flags(_ m: SIMDMask<SIMD4<UInt32>.MaskStorage>) -> SIMDMask<SIMD4<Float>.MaskStorage> { m }

    private static func determinant(_ r: LoomShaderMachine.Registers, _ at: Int, _ n: Int) -> Float {
        let a = r[at], b = r[at + 1]
        if n == 2 { return a.x * b.y - b.x * a.y }
        let c = r[at + 2]
        if n == 3 { return a.x * (b.y * c.z - c.y * b.z) - b.x * (a.y * c.z - c.y * a.z) + c.x * (a.y * b.z - b.y * a.z) }
        let d = r[at + 3]
        var s: Float = 0
        for j in 0 ..< 4 {
            let x = j == 0 ? 1 : 0, y = j < 2 ? 2 : 1, z = j == 3 ? 2 : 3
            let minor = b[x] * (c[y] * d[z] - d[y] * c[z]) - c[x] * (b[y] * d[z] - d[y] * b[z]) + d[x] * (b[y] * c[z] - c[y] * b[z])
            s += (j % 2 == 0 ? 1 : -1) * a[j] * minor
        }
        return s
    }
}
