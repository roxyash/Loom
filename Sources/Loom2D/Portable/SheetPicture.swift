public struct LoomSheetCell: Hashable {
    public var atlas: String
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int
    public var flipsAcross = false
    public var flipsDown = false
    public var swapsAxes = false
    public var opacity: Float = 1

    public var across: Int { swapsAxes ? height : width }
    public var down: Int { swapsAxes ? width : height }
}

public struct LoomSheetPicture: Equatable {
    public let width: Int
    public let height: Int
    public private(set) var rgba: [UInt8]

    public init?(width: Int, height: Int, rgba: [UInt8]) {
        guard width > 0, height > 0, rgba.count == width * height * 4 else { return nil }
        self.width = width
        self.height = height
        self.rgba = rgba
    }

    init(clearWidth width: Int, height: Int) {
        self.width = max(1, width)
        self.height = max(1, height)
        rgba = [UInt8](repeating: 0, count: self.width * self.height * 4)
    }

    public init?(_ cell: LoomSheetCell, of sheet: LoomSheetPicture, halvings: Int = 0) {
        guard P2Atlas.contains((cell.x, cell.y, cell.width, cell.height), width: sheet.width, height: sheet.height) else { return nil }
        self.init(clearWidth: cell.across >> halvings, height: cell.down >> halvings)
        draw(cell, of: sheet, x: 0, y: 0, halvings: halvings)
    }

    mutating func draw(_ cell: LoomSheetCell, of sheet: LoomSheetPicture, x: Int, y: Int, halvings: Int) {
        let strength = Int((max(0, min(1, cell.opacity)) * 255).rounded())
        guard strength > 0, P2Atlas.contains((cell.x, cell.y, cell.width, cell.height), width: sheet.width, height: sheet.height) else { return }
        let half = (1 << halvings) >> 1, across = cell.across, down = cell.down
        func texels(from start: Int, _ length: Int, within limit: Int) -> Range<Int> {
            func first(_ edge: Int) -> Int { max(0, min(limit, (edge - half + (1 << halvings) - 1) >> halvings)) }
            return first(start)..<first(start + length)
        }
        let columns = texels(from: x, across, within: width)
        for row in texels(from: y, down, within: height) {
            let below = (row << halvings) + half - y, v = cell.flipsDown ? down - 1 - below : below
            for column in columns {
                let along = (column << halvings) + half - x, u = cell.flipsAcross ? across - 1 - along : along
                let from = ((cell.y + (cell.swapsAxes ? u : v)) * sheet.width + cell.x + (cell.swapsAxes ? v : u)) * 4
                let to = (row * width + column) * 4, alpha = Int(sheet.rgba[from + 3]) * strength
                guard alpha > 0 else { continue }
                if alpha == 65_025 {
                    for part in 0..<4 { rgba[to + part] = sheet.rgba[from + part] }
                } else {
                    for part in 0..<4 { rgba[to + part] = UInt8((Int(sheet.rgba[from + part]) * strength * 255 + Int(rgba[to + part]) * (65_025 - alpha) + 32_512) / 65_025) }
                }
            }
        }
    }
}
