import LoomCompiler
@testable import LoomCore
import XCTest

final class ShaderMachineTests: XCTestCase {
    func machine(_ source: String) throws -> LoomShaderMachine {
        try LoomShaderMachine(try LoomShaderLanguage.compile(source, name: "s"))
    }

    func testControlFlowCallsAndArrays() throws {
        let m = try machine("""
        constant float weights[4] = {1, 2, 3, 4};
        static float twice(float x) { return x * 2; }
        static float pick(int i) { const float local[3] = {10, 20, 30}; return local[i]; }
        LOOM_FILL(s) {
            float sum = 0;
            for (int i = 0; i < 10; i++) {
                if (i == 1) { continue; }
                if (i == 4) { break; }
                sum += weights[i];
            }
            float3 v = float3(1, 2, 3);
            v.zx = v.xz;
            float2x2 m = float2x2(float2(1, 2), float2(3, 4));
            float2 w = m * float2(1, 1);
            return half4(sum, twice(twice(v.x)) + pick(7), w.x + w.y, position.x + u.args[1].y);
        }
        """)
        m.set(.position, SIMD4(5, 6, 0, 0))
        m.setArgument(1, SIMD4(0, 0.5, 0, 0))
        XCTAssertEqual(m.run(), SIMD4(8, 42, 10, 5.5))
    }

    func testIntegersWrapLikeTheGPU() throws {
        let m = try machine("""
        LOOM_FILL(s) {
            uint h = 4000000000u * 3u;
            int d = 7 / (int(position.x) - 5);
            int r = -7 % 3;
            uint shifted = 1u << 33;
            return half4(float(h % 1000u), float(d), float(r), float(shifted));
        }
        """)
        m.set(.position, SIMD4(5, 0, 0, 0))
        let out = m.run()
        XCTAssertEqual(out[0], Float((UInt32(4_000_000_000) &* 3) % 1000))
        XCTAssertEqual(out[1], 7)
        XCTAssertEqual(out[2], -1)
        XCTAssertEqual(out[3], 2)
    }

    func testCallsInArgumentsKeepTheirOwnValues() throws {
        let m = try machine("""
        static float less(float a, float b) { return a - b; }
        static float five(float a, float b, float c, float d, float e) { return a + b * 10 + c * 100 + d * 1000 + e * 10000; }
        static float late(float x) { float y; if (x > 1) { y = x; } return y; }
        static float2x2 turned(float2x2 m, float k) { return transpose(m) * k; }
        LOOM_FILL(s) {
            float x = position.x;
            float2x2 m = turned(turned(float2x2(1, 2, 3, x), 2), 1);
            return half4(less(less(x, 1), less(1, x)), five(1, less(x, 2), 3, five(x, 0, 0, 0, 0), 5), late(x) + late(0), m[0].y * 100 + m[1].y);
        }
        """)
        m.set(.position, SIMD4(4, 0, 0, 0))
        XCTAssertEqual(m.run(), SIMD4(6, 54_321, 4, 408))
        m.set(.position, SIMD4(3, 0, 0, 0))
        XCTAssertEqual(m.run(), SIMD4(4, 53_311, 3, 406))
    }

    func testWritesThroughIndexesAndSwizzles() throws {
        let m = try machine("""
        LOOM_FILL(s) {
            int i = int(position.x);
            float3 v = float3(1, 2, 3);
            v[i] = 7;
            v.zx = v.xy;
            float4 list[3];
            for (int k = 0; k < 3; k++) { list[k] = float4(k); }
            list[i].yw = v.zy;
            float3x3 m = float3x3(1);
            m[i] = v;
            m[2].x += 4;
            int3 n = int3(i, -7, 9) / int3(0, 2, -1);
            uint2 u2 = uint2(1u, 6u) << 1u;
            return half4(list[i].y + list[i].w * 10 + list[2].x * 100, dot(m * v, float3(1, 10, 100)), float(n.x + n.y * 10 + n.z * 100), float(u2.x + u2.y));
        }
        """)
        m.set(.position, SIMD4(1, 0, 0, 0))
        XCTAssertEqual(m.run(), SIMD4(271, 1_212, -929, 14))
    }

    func testSteadyValuesFollowTheirInputs() throws {
        let m = try machine("""
        static float level(constant LoomUniforms &u, float k) { return u.args[0].x * k; }
        LOOM_FILL(s) {
            float gain = u.args[0].x * 2 + u.time;
            float3 tint = u.args[0].w > 0 ? loom_color(u.args[0]).rgb : float3(0.5);
            if (position.x > 5) { gain = 1; }
            return half4(gain * position.x, tint.x * position.y, u.size.x + position.x, tint.y);
        }
        """)
        m.set(.position, SIMD4(2, 3, 0, 0))
        XCTAssertEqual(m.run(), SIMD4(0, 1.5, 2, 0.5))
        m.setArgument(0, SIMD4(4, 8, 0, 0.5))
        m.set(.time, SIMD4(1, 0, 0, 0))
        XCTAssertEqual(m.run(), SIMD4(18, 6, 2, 4))
        m.set(.size, SIMD4(10, 20, 0, 0))
        m.set(.position, SIMD4(6, 3, 0, 0))
        XCTAssertEqual(m.run(), SIMD4(6, 6, 16, 4))
        m.set(.position, SIMD4(2, 1, 0, 0))
        XCTAssertEqual(m.run(), SIMD4(18, 2, 12, 4))
    }

    private func chain(_ branches: [Int]) -> LoomShaderProgram {
        let functions = branches.enumerated().map { i, count in
            let one = LoomShaderExpr.construct(.float4, [.float(1)])
            let inner: [LoomShaderStmt] = [.result(i == 0 ? one : .call(i - 1, []))]
            let body = (0 ..< count).reduce(inner) { body, _ in [.branch(.bool(true), body, []), .result(one)] }
            return LoomShaderFunction(parameters: 0, locals: [], returns: .float4, body: body)
        }
        return LoomShaderProgram(kind: .fill, globals: [], globalValues: [], functions: functions)
    }

    func testAChainOfCallsInsideBranchesIsRefused() throws {
        let long = chain(Array(repeating: 40, count: 128))
        XCTAssertNoThrow(try long.validate())
        XCTAssertThrowsError(try LoomShaderMachine(long))
    }

    func testTheDeepestProgramRunsInTheStackOfAWorker() throws {
        var branches = [40]
        while (try? LoomShaderMachine(chain(branches + [0]))) != nil { branches.append(0) }
        XCTAssertGreaterThan(branches.count, 80)
        let machine = try LoomShaderMachine(chain(branches)), done = expectation(description: "drawn")
        let thread = Thread {
            XCTAssertEqual(machine.run(), SIMD4(1, 1, 1, 1))
            done.fulfill()
        }
        thread.stackSize = 1 << 20
        thread.start()
        wait(for: [done], timeout: 10)
    }

    func testBuiltInCorpusRunsOnTheCPU() throws {
        for (name, source) in try ShaderLanguageTests.builtInCorpus() {
            guard let program = try? LoomShaderLanguage.compile(source, name: name) else { continue }
            let m = try LoomShaderMachine(program)
            m.sampler = { _, uv, _ in SIMD4(uv.x, uv.y, 0, 1) }
            m.set(.size, SIMD4(64, 32, 0, 0))
            m.set(.scale, SIMD4(2, 0, 0, 0))
            m.set(.time, SIMD4(0.5, 0, 0, 0))
            for i in 0 ..< 8 { m.setArgument(i, SIMD4(0.3, 0.6, 0.9, 1)) }
            for y in stride(from: 0, to: 32, by: 7) {
                for x in stride(from: 0, to: 64, by: 9) {
                    m.set(.position, SIMD4(Float(x), Float(y), 0, 0))
                    m.set(.color, SIMD4(0.2, 0.4, 0.6, 1))
                    let v = m.run()
                    XCTAssertFalse(v.x.isNaN || v.w.isNaN, "\(name) \(x),\(y)")
                }
            }
        }
    }
}
