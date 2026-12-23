import Foundation
import LoomBenchScenes

enum BenchPictures {
    struct Bitmap {
        let side: Int
        private(set) var pixels: [UInt8]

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
    }

    static let photos = 48, stickers = 12, frames = 60

    static func photo(_ seed: Int) -> Bitmap {
        var random = SeededRandom(UInt64(seed) + 77), made = Bitmap(side: 512, 0.8, 0.85, 0.9, alpha: 1)
        for _ in 0..<60 {
            let color = [random.unit(), random.unit(), random.unit()], side = 40 + random.unit() * 240
            made.ellipse(random.unit() * 512, 512 - random.unit() * 512, side, side, color, 0.5)
        }
        return made
    }

    static func sticker(_ set: Int, _ frame: Int) -> Bitmap {
        var made = Bitmap(side: 152)
        let angle = Double(frame) / Double(frames) * 2 * .pi, turn = -sin(angle) * 0.4, hue = Double(set) / Double(stickers) * 6
        let color = [0.0, 4, 2].map { offset -> Double in
            let k = (hue + offset).truncatingRemainder(dividingBy: 6)
            return 0.95 * (1 - 0.7 * (1 - max(0, min(1, abs(k - 3) - 1))))
        }
        func part(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ color: [Double]) {
            made.ellipse(76 + x * cos(turn) + y * sin(turn), 76 + x * sin(turn) - y * cos(turn), width, height, turned: turn, color, 1)
        }
        part(0, -6 + abs(sin(angle * 2)) * 14, 116, 104, color)
        part(-23, 13, 14, 18, [0.1, 0.1, 0.1])
        part(23, 13, 14, 18, [0.1, 0.1, 0.1])
        return made
    }
}
