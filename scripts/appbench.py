"""appbench.py BENCH_SWIFT : with LOOM_APP=1 the bench plays an app window: DesktopStage with a photo grid view and a view with a focused text field. Throwaway."""
import sys
p = sys.argv[1]; s = open(p).read()
def put(a, b):
    global s
    assert s.count(a) == 1, (a, s.count(a)); s = s.replace(a, b)
put("import LoomCore\n", "import LoomCore\nimport LoomCompiler\nimport LoomNavigation\nimport LoomUI\n")
put("        screen = try Screen(document: try scenario.document(), title: name, size: size, state: scenario.state(&data))\n        screen.clock.uptime = { 0 }\n",
    "        if AppWindow.isWanted {\n            let app = try AppWindow(name, size)\n            (self.app, screen) = (app, app.root)\n        } else {\n            screen = try Screen(document: try scenario.document(), title: name, size: size, state: scenario.state(&data))\n            screen.clock.uptime = { 0 }\n        }\n")
put("        screen.images.host = pictures.picture\n", "        if app == nil { screen.images.host = pictures.picture }\n")
put("    private var footprints: [Double] = []\n", "    private var footprints: [Double] = []\n    private var app: AppWindow?\n")
put("            timed(.handlers) { scenario.step(self, index) }\n", "            timed(.handlers) { if let app { app.step(index) } else { scenario.step(self, index) } }\n")
put("        ticked = true\n        StageTimes", "        ticked = true\n        app?.move(to: time, index)\n        StageTimes")
s = s.rstrip(); assert s.endswith("#endif"); s = s[:-6] + r'''
final class AppWindow {
    private final class Photos: LoomImageSource {
        private let made: [LoomPixelImage?] = (0..<24).map { seed in
            var random = SeededRandom(UInt64(seed) + 5), pixels: [UInt8] = []
            let tones = (0..<48).map { _ in UInt8(random.unit() * 255) }
            for y in 0..<192 { for x in 0..<192 { let t = (y / 48 * 4 + x / 48) * 3; pixels += [tones[t], tones[t + 1], tones[t + 2], 255] } }
            return LoomBitmap.image(pixels, width: 192, height: 192, bytesPerRow: 768, space: LoomRasterSpace.sRGB)
        }
        private var waiting: [(name: String, update: (LoomPixelImage?, Bool) -> Void)] = []
        func handles(_ name: String) -> Bool { name.hasPrefix("peer:") }
        func loadImage(_ name: String, size: CGSize, scale: CGFloat, update: @escaping (LoomPixelImage?, Bool) -> Void) -> LoomImageRequest? {
            waiting.append((name, update))
            return LoomImageRequest {}
        }
        func deliver() {
            let ready = waiting
            waiting = []
            for photo in ready { photo.update(made[(Int(photo.name.dropFirst(5)) ?? 0) % made.count], false) }
        }
    }

    static var isWanted: Bool { ProcessInfo.processInfo.environment["LOOM_APP"] != nil }
    private static let isPlain = ProcessInfo.processInfo.environment["LOOM_APP"] == "2"
    private static let grid = """
    state columns = 10
    ScrollView {
        LazyGrid(columns: columns, spacing: 2) {
            for n in range(2000) key n {
                ZStack {
                    ZStack { Rect().fill("accent").fillWidth().fillHeight(); Image("peer:\\(n)").contentMode("fill").fillWidth().fillHeight() }.clip()
                    if n % 3 == 0 {
                        HStack(spacing: 3) { Circle().fill(.white).frame(width: 5, height: 5); Text("0:\\(n)").font(size: 9).color(.white) }.padding(h: 4, v: 2).background("#00000080").cornerRadius(6).margin(3)
                    }
                }.frame(width: "100%").aspect(1).cornerRadius(6).onTap { withAnimation(0.3) { columns = columns == 10 ? 14 : 10 } }
            }
        }
    }.fillWidth().fillHeight().background(.background)
    """
    private static let field = "state name = \"Loom\"\nTextField(\"Name\", text: $name).id(\"name\").fillWidth().padding(12)"
    let root: Screen
    private let desk: DesktopStage
    private let views: [LoomView]
    private let photos = Photos()
    private var time = 0.0

    init(_ title: String, _ size: CGSize) throws {
        DesktopStage.install()
        LoomHostMotion.now = { 0 }
        let window = LoomViewWindow(size: size), bar: CGFloat = 60, photos = photos
        views = try [(Self.field, CGRect(x: 0, y: 0, width: size.width, height: bar)), (Self.grid, CGRect(x: 0, y: bar, width: size.width, height: size.height - bar))].map { source, place in
            let view = LoomView(document: try LoomCompiler.compile(source), context: LoomUIContext(theme: .light, localize: { $0 }), frame: place, images: photos, trust: .app)
            window.root.addSubview(view)
            return view
        }
        desk = try DesktopStage(window, title: title)
        root = desk.embed()
        LoomHostMotion.now = { [weak self] in self?.time ?? 0 }
        for shown in [root] + views.compactMap({ $0.surface as? Screen }) { shown.clock.uptime = { [weak self] in self?.time ?? 0 } }
    }

    func move(to time: Double, _ index: Int) {
        self.time = time
        photos.deliver()
        if index == -20, (views[0].surface as? Screen)?.focus(on: "name") != true { Log.warn("no focus") }
    }

    func step(_ index: Int) {
        let point = CGPoint(x: 640, y: 420)
        if Self.isPlain {
            if index % 48 == 5 { (views[1].surface as? Screen)?.change(0.3) { $0.set("columns", .int(index / 48 % 2 == 0 ? 14 : 10)) } }
            return
        }
        if index % 48 == 2 { root.down(point, button: 0, clicks: 1, modifiers: 0) }
        if index % 48 == 5 { root.up(point, button: 0, clicks: 1, modifiers: 0) }
    }
}
#endif
'''
open(p, "w").write(s)
