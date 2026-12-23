import Foundation
import LoomBenchScenes
import LoomCore

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count >= 3, let frames = Int(arguments[1]), frames > 0 else {
    print("usage: SceneExporter <folder> <frames> <scene>...")
    exit(2)
}
let folder = URL(fileURLWithPath: arguments[0])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

for name in arguments.dropFirst(2) {
    let scenario = try Scenario.named(name)
    var data = SeededData(seed: scenario.seed)
    let state = scenario.state(&data)
    let recorder = Recorder(data: data, state: state)
    let file = folder.appendingPathComponent(name + ".jsonl")
    FileManager.default.createFile(atPath: file.path, contents: nil)
    let output = try FileHandle(forWritingTo: file)
    var head = JSONWriter()
    head.raw("{\"name\":")
    head.string(name)
    head.raw(",\"width\":\(Int(scenario.size.width)),\"height\":\(Int(scenario.size.height)),\"frames\":\(frames),\"state\":")
    head.object(state.sorted { $0.key < $1.key })
    head.raw("}\n")
    output.write(Data(head.text.utf8))
    for frame in 0..<frames {
        scenario.step(recorder, frame)
        output.write(Data(("[" + recorder.take().joined(separator: ",") + "]\n").utf8))
    }
    try output.close()
    print("\(file.lastPathComponent): \(frames) frames")
}

let pictures = folder.appendingPathComponent("pictures")
try FileManager.default.createDirectory(at: pictures, withIntermediateDirectories: true)
for number in 0..<BenchPictures.photos {
    try Data(BenchPictures.photo(number).pixels).write(to: pictures.appendingPathComponent("photo-\(number).rgba"))
}
for number in 0..<BenchPictures.stickers {
    let pixels = (0..<BenchPictures.frames).map { BenchPictures.sticker(number, $0).pixels }.joined()
    try Data(pixels).write(to: pictures.appendingPathComponent("sticker-\(number).rgba"))
}

let thread = CGSize(width: 960, height: 1360), side = LoomWallpaperGradient.imageSize(thread)
let colors: [[Float]] = [[0xdb, 0xdd, 0xbb], [0x6b, 0xa5, 0x87], [0xd5, 0xd8, 0x8d], [0x88, 0xb8, 0x84]].map { $0.map { $0 / 255 } }
let wallpaper = LoomWallpaperGradient.pixels(width: Int(side.width), height: Int(side.height), rowBytes: Int(side.width) * 4, colors: colors, positions: LoomWallpaperGradient.positions(0))
try Data(wallpaper).write(to: pictures.appendingPathComponent("wallpaper-\(Int(side.width))x\(Int(side.height)).bgra"))
