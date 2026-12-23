# Native baseline for Linux

A Qt Quick program that plays five scenes of LoomLayoutBench, and the tools to compare it with LoomDesktop: `media-grid-fling`, `chat-fling-live`, `chat-stream-burst`, `search-typing` and `sticker-grid-fling`.

- `Exporter` runs the scene scripts of `LoomBenchScenes` against a recorder. It writes the seeded data, the input of every frame and the pictures of the bench.
- `QtQuick` plays the exported files. It uses `ListView` with `reuseItems`, C++ models, one QML file per scene, and a `QAnimationDriver` on the clock of the bench: 30 warm-up frames, 120 frames per second of scene time.
- `FrameMeter` is a Vulkan layer that is also preloaded. It measures both programs in the same way: a mark at the start of every scripted frame, the processor time of every thread, and the number of presented frames. The mark is at the tick of the bench, so a frame that LoomDesktop does not paint counts too.
- `measure.py` runs both programs in turns. `idle.py` opens and closes the chat.

## Build

Ubuntu 24.04, from the root of the repository, with Swift 6.2 and Rust on the path:

```sh
sudo apt-get install cmake ninja-build qt6-declarative-dev qt6-declarative-private-dev qt6-base-private-dev qt6-shadertools-dev \
    qml6-module-qtquick qml6-module-qtquick-window qml6-module-qtqml-workerscript qml6-module-qtqml-models qml6-module-qt-labs-qmlmodels \
    libasound2-dev libfontconfig-dev libwayland-dev libx11-xcb-dev libxkbcommon-dev libxkbcommon-x11-dev libvulkan-dev \
    mesa-vulkan-drivers xserver-xorg-core xserver-xorg-video-dummy imagemagick xdotool valgrind
Devkit/desktop/package.sh
cd Benchmarks/NativeBaseline
cmake -S QtQuick -B out/qt -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build out/qt
cmake -S FrameMeter -B out/meter -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build out/meter
(cd Exporter && swift build -c release)
scenes="media-grid-fling chat-fling-live search-typing sticker-grid-fling"
Exporter/.build/release/SceneExporter out/data 240 $scenes chat-stream-burst
Exporter/.build/release/SceneExporter out/long 72000 $scenes
```

## Measure

```sh
for number in 80 81 82 83 84 85 86 87; do
    Xorg :$number -config $PWD/xorg-dummy.conf -logfile out/xorg-$number.log -noreset -sharevts -novtswitch &
done
export DISPLAY=:80 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
displays=:80,:81,:82,:83,:84,:85,:86,:87
both="--loom ../../Devkit/desktop/dist/LoomDesktop/LoomDesktop --qt out/qt/native-baseline --meter $PWD/out/meter"
python3 measure.py shot $both --data out/data --out out/shots
python3 measure.py cpu $both --data out/data --out out/cpu --pace 9
python3 measure.py peak $both --data out/data --out out/peak --displays $displays
LP_NO_RAST=1 python3 measure.py loop $both --data out/long --out out/loop --frames 72000 --displays $displays
python3 measure.py callgrind $both --data out/data --out out/callgrind
python3 idle.py --dist ../../Devkit/desktop/dist/LoomDesktop --scenes ../LoomLayoutBench/Scenes/Scenarios --qt out/qt/native-baseline \
    --data out/data --out out/idle
```

Close everything else before `cpu`. `peak` and `loop` run several programs at once, each on its own display, because only memory is read there. `LP_NO_RAST=1` makes Mesa skip the filling of pixels, so that 72,000 frames take minutes. The programs still record and submit every frame.

`measure.py` gives each window the keyboard focus. Without it GPUI holds a window at 30 frames per second, and LoomDesktop then needs about 40% more processor time per frame. `--pace 9` holds the Qt program at the rate of the 108 Hz display, as GPUI does.

`chat-stream-burst` has no file for `loop`: 72,000 frames of the answer take more than a gigabyte. `cpu`, `peak`, `shot` and `callgrind` play it.

Drop the page cache before two builds of LoomDesktop are compared for `peakRSS` (`echo 3 > /proc/sys/vm/drop_caches`). A copy that was just written maps its file in larger pieces and shows about 6 MB more.

The bench of LoomDesktop hands its photos over on the main dispatch queue. On Linux nothing serves that queue during `--bench`, so the photos never appear. The meter serves it once per frame. `--no-photos` turns that off.

## What the numbers mean

All times are milliseconds of processor time per scripted frame, over 240 frames.

- `process`: every thread. With a software rasteriser most of it is the rasteriser.
- `application`: without the threads that the Vulkan driver starts. A thread belongs to the library whose code it runs, because threads without a name take the one of their parent. Driver code that runs on the threads of the program still counts.
- `framework`: also without the threads that scale the photos, which are part of the bench.
- `main`, `p50`, `p95`, `p99`: the main thread, from one scripted frame to the next.
- `wall`: elapsed time per frame. It depends on the rasteriser.
- `presented`: frames handed to the swapchain. Both programs skip a frame in which nothing changed.

Qt Quick renders on its own thread and LoomDesktop on the main thread, so compare `framework` for cost and `main` for the time that input has to wait.

## What differs

The Qt program follows what LoomDesktop draws on Linux: inline section headers, because it has no sticky ones, plain grey boxes for icons that the bench has no files for, and no fades for rows that come and go.

- Regular text looks slightly heavier in Qt.
- After the script the search list is one row off and the chat about 200 points, because the programs keep their place differently when rows change above.
- Rows of the grids hold ten photos or five stickers in a `ListView`, because a `GridView` has no section headers.
- The frames of a sticker are one texture in Qt and 60 pictures in LoomDesktop.
- The bouncy spring of a pressed sticker is an `OutBack` curve of the same length.
- The streamed answer keeps the lines before the change: `StreamedText` lays out six lines at a time and makes nodes only for the parts inside the window. LoomDesktop leaves 3 points beside a highlighted run, Qt leaves none, so some lines break one word later.
- LoomDesktop generates the words of the answer while the scene plays, Qt reads them from the exported file. That is about a tenth of the main thread of LoomDesktop in `chat-stream-burst`.
