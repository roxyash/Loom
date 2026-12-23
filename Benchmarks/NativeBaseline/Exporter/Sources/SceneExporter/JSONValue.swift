import Foundation
import LoomCore

struct JSONWriter {
    private(set) var text = ""

    mutating func raw(_ part: String) { text += part }

    mutating func string(_ value: String) {
        text += "\""
        for scalar in value.unicodeScalars {
            switch scalar {
            case "\"": text += "\\\""
            case "\\": text += "\\\\"
            case "\n": text += "\\n"
            case "\r": text += "\\r"
            case "\t": text += "\\t"
            default:
                if scalar.value < 0x20 { text += String(format: "\\u%04x", scalar.value) } else { text.unicodeScalars.append(scalar) }
            }
        }
        text += "\""
    }

    mutating func number(_ value: Double) { text += value.isFinite ? "\(value)" : "0" }

    mutating func value(_ value: Value) {
        switch value {
        case .null: text += "null"
        case let .bool(flag): text += flag ? "true" : "false"
        case let .int(number): text += "\(number)"
        case let .double(number): self.number(number)
        case let .string(string): self.string(string)
        case let .list(items): list(items) { $0.value($1) }
        case let .record(record): object(zip(record.shape.keys, record.values).map { ($0, $1) })
        case .spans: fatalError("seeded data holds no parsed spans")
        }
    }

    mutating func object(_ fields: [(String, Value)]) {
        list(fields, open: "{", close: "}") { writer, field in
            writer.string(field.0)
            writer.raw(":")
            writer.value(field.1)
        }
    }

    mutating func list<T>(_ items: [T], open: String = "[", close: String = "]", _ write: (inout JSONWriter, T) -> Void) {
        text += open
        for (index, item) in items.enumerated() {
            if index > 0 { text += "," }
            write(&self, item)
        }
        text += close
    }
}
