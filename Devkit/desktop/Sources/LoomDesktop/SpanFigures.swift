import LoomCore

final class SpanFigures {
    typealias Figures = [(figure: LoomBackgroundFigure, color: Ink)]

    private weak var block: TextBlock?
    private var width = 0.0
    private var align = Align.start
    private var figures: Figures = []

    func figures(_ block: TextBlock, width: Double, align: Align, make: () -> Figures) -> Figures {
        if self.block === block, self.width == width, self.align == align { return figures }
        (self.block, self.width, self.align) = (block, width, align)
        figures = make()
        return figures
    }
}
