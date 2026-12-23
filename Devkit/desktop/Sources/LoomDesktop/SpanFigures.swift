import LoomCore

struct SpanFigures {
    let backgrounds: [LoomSpanBackground<Ink>]
    let width: Double
    let align: Align
    let figures: [(figure: LoomBackgroundFigure, color: Ink)]

    func isMade(of backgrounds: [LoomSpanBackground<Ink>], width: Double, align: Align) -> Bool {
        self.width == width && self.align == align && self.backgrounds == backgrounds
    }
}
