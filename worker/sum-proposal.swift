import Foundation
enum P {
    struct Bitmap {
        let side: Int
        private(set) var pixels: [UInt8]

        init(side: Int, pixels: [UInt8]) { (self.side, self.pixels) = (side, pixels) }

        init(side: Int, _ red: Double = 0, _ green: Double = 0, _ blue: Double = 0, alpha: Double = 0) {
            self.side = side
            pixels = Array([red, green, blue, alpha].map { UInt8(($0 * 255).rounded()) }.map { [$0] }.joined())
            pixels = (0..<side * side).flatMap { [pixels] _ in pixels }
        }

        mutating func ellipse(_ x: Double, _ y: Double, _ width: Double, _ height: Double, turned angle: Double = 0, _ color: [Double], _ alpha: Double) {
            let reach = max(width, height) / 2, cosine = cos(angle), sine = sin(angle), ink = color.map { $0 * 255 * alpha } + [255 * alpha]
            let rows = max(0, Int(y - reach))..<max(max(0, Int(y - reach)), min(side, Int(y + reach) + 1))
            let columns = max(0, Int(x - reach))..<max(max(0, Int(x - reach)), min(side, Int(x + reach) + 1))
            for row in rows {
                for column in columns {
                    let dx = Double(column) + 0.5 - x, dy = Double(row) + 0.5 - y
                    let u = (dx * cosine + dy * sine) / (width / 2), v = (dy * cosine - dx * sine) / (height / 2)
                    guard u * u + v * v <= 1 else { continue }
                    let at = (row * side + column) * 4
                    for channel in 0..<4 { pixels[at + channel] = UInt8(min(255, ink[channel] + Double(pixels[at + channel]) * (1 - alpha))) }
                }
            }
        }

        func resized(to target: Int) -> Bitmap { pixels.withUnsafeBufferPointer { Self.resized($0, side, to: target) } }

        static func resized(_ pixels: UnsafeBufferPointer<UInt8>, _ side: Int, to target: Int) -> Bitmap {
            guard target != side else { return Bitmap(side: side, pixels: Array(pixels)) }
            let step = Double(side) / Double(target)
            let places = (0..<target).map { index -> (Int, Int, Int) in
                let at = max(0, min(Double(side - 1), (Double(index) + 0.5) * step - 0.5)), low = Int(at)
                return (low * 4, min(side - 1, low + 1) * 4, Int((at - Double(low)) * 256))
            }
            let made = [UInt8](unsafeUninitializedCapacity: target * target * 4) { made, count in
                places.withUnsafeBufferPointer { places in
                    for row in 0..<target {
                        let (top, bottom, down) = places[row], upper = pixels.baseAddress! + top * side, lower = pixels.baseAddress! + bottom * side
                        for column in 0..<target {
                            let (left, right, across) = places[column], at = (row * target + column) * 4
                            for channel in 0..<4 {
                                let above = Int(upper[left + channel]) &* (256 - across) &+ Int(upper[right + channel]) &* across
                                let below = Int(lower[left + channel]) &* (256 - across) &+ Int(lower[right + channel]) &* across
                                made[at + channel] = UInt8(truncatingIfNeeded: (above &* (256 - down) &+ below &* down) >> 16)
                            }
                        }
                    }
                }
                count = target * target * 4
            }
            return Bitmap(side: target, pixels: made)
        }
    }

    struct Film {
        private let side: Int
        private let pixels: Data

        init(_ count: Int, side: Int, _ make: (Int) -> Bitmap) throws {
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("loom-bench-\(UUID().uuidString)")
            defer { try? FileManager.default.removeItem(at: file) }
            try Data().write(to: file)
            let handle = try FileHandle(forWritingTo: file)
            for index in 0..<count { try handle.write(contentsOf: make(index).pixels) }
            try handle.close()
            self.side = side
            pixels = try Data(contentsOf: file, options: .alwaysMapped)
        }

        func resized(_ index: Int, to target: Int) -> Bitmap {
            let size = side * side * 4
            return pixels.withUnsafeBytes { Bitmap.resized(UnsafeBufferPointer(rebasing: $0.bindMemory(to: UInt8.self)[index * size..<(index + 1) * size]), side, to: target) }
        }

        subscript(_ index: Int) -> Bitmap {
            let size = side * side * 4, start = pixels.startIndex + index * size
            return Bitmap(side: side, pixels: Array(pixels[start..<start + size]))
        }
    }

}
let film = try! P.Film(48, side: 512) { n in P.Bitmap(side: 512, pixels: (0..<512 * 512 * 4).map { UInt8(truncatingIfNeeded: $0 &* 7 &+ n) }) }
let side = Int(CommandLine.arguments[1])!, times = Int(CommandLine.arguments[2])!
var sum = 0
if times == 0 { for n in 0..<48 { for side in [1, 2, 126, 127, 148, 178, 223, 298, 511, 512, 700] { let made = film.resized(n, to: side); print(n, side, made.pixels.reduce(UInt64(14695981039346656037)) { ($0 ^ UInt64($1)) &* 1099511628211 }) } }; exit(0) }
let began = clock()
for n in 0..<times { sum &+= Int(film.resized(n % 48, to: side).pixels[side * 5]) }
print("proposal", side, times, sum, Double(clock() - began) / 1000 / Double(times), "ms each")
