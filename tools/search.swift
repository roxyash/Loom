    func testSearch() throws {
        let bare = grid.replacingOccurrences(of: "if n % 3 == 0", with: "if n < 0")
        let part = UInt64(ProcessInfo.processInfo.environment["PART"] ?? "0")!
        for seed in 1...40 {
            var chance = Chance(state: UInt64(seed) * 7919 + part * 104729)
            let first = 2 + Int(chance.unit() * 5), scroll = -chance.unit() * 900, a = 2 + Int(chance.unit() * 6), b = 2 + Int(chance.unit() * 6), at = 28 + Int(chance.unit() * 24), steps = at + 2 + Int(chance.unit() * 8)
            let act: (Int, Stage) -> Void = { step, stage in
                if step == 0 { stage.show(8); stage.zoom(first, 0) }
                if step == 1 { stage.screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: scroll, precise: true) }
                if step == 4 { stage.zoom(a) }
                if step == at { stage.zoom(b) }
            }
            let painted = try play(bare, steps, carries: false, act), carried = try play(bare, steps, carries: true, act)
            print("S", carried.picture == painted.picture ? "same" : "DIFF", first, scroll, a, b, at, steps, painted.painted - carried.painted)
        }
    }

