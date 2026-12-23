struct TextCutter {
    private let text: String
    private var units = 0
    private var index: String.Index

    init(_ text: String) {
        self.text = text
        index = text.startIndex
    }

    mutating func piece(_ range: Range<Int>) -> String {
        guard let start = place(range.lowerBound), let end = place(range.upperBound) else {
            let source = text.utf16
            return String(decoding: source.dropFirst(range.lowerBound).prefix(range.count), as: UTF16.self)
        }
        return String(text[start..<end])
    }

    private mutating func place(_ target: Int) -> String.Index? {
        if target < units { (units, index) = (0, text.startIndex) }
        let scalars = text.unicodeScalars
        while units < target, index < scalars.endIndex {
            let width = scalars[index].value > 0xffff ? 2 : 1
            guard units + width <= target else { return nil }
            units += width
            scalars.formIndex(after: &index)
        }
        return units == target ? index : nil
    }
}
