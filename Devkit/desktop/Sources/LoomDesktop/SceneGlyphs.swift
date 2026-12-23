#if os(Linux) || os(Windows)
import CLoomHost
import Loom3D

enum SceneGlyphs {
    private static let probeSize: Float = 10
    private static let widthShare: Float = 0.86
    private static let heightShare: Float = 0.94
    private static let widestShare: Float = 0.96

    private static func advance(_ text: String, _ size: Float, _ weight: Float) -> Float {
        (0..<loom_text_shape(text, Palette.monospaced, size, weight, 0, 0)).reduce(0) { $0 + loom_text_cluster($1).advance }
    }

    static func glyph(_ scalar: UnicodeScalar) -> SceneGlyph3D? {
        let width = Float(SceneGlyph3D.width), height = Float(SceneGlyph3D.height), weight = Float(Palette.weight("medium")), text = String(Character(scalar))
        let probe = loom_text_face(Palette.monospaced, probeSize, weight, 0)
        let fitted = min(width * widthShare / max(0.4, advance("M", probeSize, weight) / probeSize),
                         height * heightShare / max(0.8, (probe.ascent + probe.descent) / probeSize))
        let ascent = probe.ascent * fitted / probeSize, descent = probe.descent * fitted / probeSize
        let baseline = height - ((height - ascent - descent) / 2 + descent).rounded()
        var size = max(1, fitted), wide = advance(text, size, weight)
        if wide > width * widestShare {
            size *= width * widestShare / wide
            wide = width * widestShare
        }
        let mask = loom_label_mask(text, Palette.monospaced, size, weight, 1, (width - wide) / 2, baseline, true)
        let columns = Int(mask.width), rows = Int(mask.height)
        var pixels = [UInt8](repeating: 0, count: columns * rows)
        guard loom_label_mask_copy(&pixels, pixels.count) else { return nil }
        var slot = [UInt8](repeating: 0, count: SceneGlyph3D.width * SceneGlyph3D.height)
        for row in 0..<rows where (0..<SceneGlyph3D.height).contains(row + Int(mask.y)) {
            for column in 0..<columns where (0..<SceneGlyph3D.width).contains(column + Int(mask.x)) {
                slot[(row + Int(mask.y)) * SceneGlyph3D.width + column + Int(mask.x)] = pixels[row * columns + column]
            }
        }
        return SceneGlyph3D(coverage: slot)
    }
}
#endif
