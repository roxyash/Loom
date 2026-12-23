import Foundation

struct RunPieces {
    private let text: String
    private let length: Int
    private let isASCII: Bool
    private var index: String.Index
    private var unit = 0
    private(set) var walked = 0

    init(_ text: String) {
        self.text = text
        length = text.utf16.count
        isASCII = text.utf8.count == length
        index = text.startIndex
    }

    mutating func piece(_ location: Int, _ count: Int) -> String? {
        guard location >= 0, count >= 0, location <= length, count <= length - location else { return nil }
        if location == 0, count == length { return text }
        guard let start = place(location), let end = place(location + count) else {
            return String(decoding: text.utf16.dropFirst(location).prefix(count), as: UTF16.self)
        }
        return String(decoding: text.utf8[start..<end], as: UTF8.self)
    }

    private mutating func place(_ target: Int) -> String.Index? {
        let bytes = text.utf8
        if isASCII { return bytes.index(bytes.startIndex, offsetBy: target) }
        if target < unit { (index, unit) = (bytes.startIndex, 0) }
        while unit < target {
            let lead = bytes[index]
            unit += lead < 0xF0 ? 1 : 2
            index = bytes.index(index, offsetBy: lead < 0x80 ? 1 : lead < 0xE0 ? 2 : lead < 0xF0 ? 3 : 4)
            walked += 1
        }
        return unit == target ? index : nil
    }
}
