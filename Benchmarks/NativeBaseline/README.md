# Native baseline for Linux

A Qt Quick program that plays five scenes of LoomLayoutBench, and the tools to compare it with LoomDesktop: `media-grid-fling`, `media-grid-zoom`, `chat-fling-live`, `search-typing` and `sticker-grid-fling`.

- `Exporter` runs the scene scripts of `LoomBenchScenes` against a recorder. It writes the seeded data, the input of every frame and the pictures of the bench.
- `QtQuick` plays the exported files. It uses `ListView` with `reuseItems`, C++ models, one QML file per scene, and a `QAnimationDriver` on the clock of the bench: 30 warm-up frames, 120 frames per second of scene time.
- `FrameMeter` is a Vulkan layer that is also preloaded. It measures both programs in the same way: a mark at the start of every scripted frame, the processor time of every thread, and the time of every presented frame. It also builds `frames`, which stops LoomDesktop after every frame and hashes the window.
- `measure.py` runs both programs in turns. `idle.py` opens and closes the chat.

## Build

Ubuntu 24.04, from the root of the repository, with Swift 6.2 and Rust on the path:

```sh
sudo apt-get install cmake ninja-build qt6-declarative-dev qt6-declarative-private-dev qt6-base-private-dev qt6-shadertools-dev \
    qml6-module-qtquick qml6-module-qtquick-window qml6-module-qtqml-workerscript qml6-module-qtqml-models qml6-module-qt-labs-qmlmodels \
    libasound2-dev libfontconfig-dev libwayland-dev libx11-xcb-dev libxkbcommon-dev libxkbcommon-x11-dev libvulkan-dev libx11-dev \
    mesa-vulkan-drivers xserver-xorg-core xserver-xorg-video-dummy imagemagick xdotool valgrind
Devkit/desktop/package.sh
cd Benchmarks/NativeBaseline
cmake -S QtQuick -B out/qt -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build out/qt
cmake -S FrameMeter -B out/meter -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build out/meter
(cd Exporter && swift build -c release)
scenes="media-grid-fling media-grid-zoom chat-fling-live search-typing sticker-grid-fling"
Exporter/.build/release/SceneExporter out/data 240 $scenes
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
python3 measure.py input $both --data out/data --out out/input --pace 9
python3 measure.py peak $both --data out/data --out out/peak --displays $displays
LP_NO_RAST=1 python3 measure.py loop $both --data out/long --out out/loop --frames 72000 --displays $displays
python3 measure.py callgrind $both --data out/data --out out/callgrind
python3 idle.py --dist ../../Devkit/desktop/dist/LoomDesktop --scenes ../LoomLayoutBench/Scenes/Scenarios --qt out/qt/native-baseline \
    --data out/data --out out/idle
```

Close everything else before `cpu`. `peak` and `loop` run several programs at once, each on its own display, because only memory is read there. `LP_NO_RAST=1` makes Mesa skip the filling of pixels, so that 72,000 frames take minutes. The programs still record and submit every frame.

`measure.py` gives each window the keyboard focus. Without it GPUI holds a window at 30 frames per second, and LoomDesktop then needs about 40% more processor time per frame. `cpu --sides loom,other,qt --other <LoomDesktop>` measures a second build of LoomDesktop in the same turns.

`python3 measure.py same --loom <LoomDesktop> --other <LoomDesktop> --meter $PWD/out/meter --data out/data --out out/same --displays :80,:81` compares the pixels of every frame of two builds. It waits 130 ms after each frame, so that photos from the worker thread arrive in the same frame in both.

`--pace 9` holds the Qt program at the rate of the 108 Hz display, as GPUI does.

The bench of LoomDesktop hands its photos over on the main dispatch queue. On Linux nothing serves that queue during `--bench`, so the photos never appear. The meter serves it once per frame. `--no-photos` turns that off.

## What the numbers mean

All times are milliseconds of processor time per scripted frame, over 240 frames.

- `process`: every thread. With a software rasteriser most of it is the rasteriser.
- `application`: without the threads that the Vulkan driver starts. A thread belongs to the library whose code it runs, because threads without a name take the one of their parent. Driver code that runs on the threads of the program still counts.
- `framework`: also without the threads that scale the photos, which are part of the bench.
- `main`, `p50`, `p95`, `p99`: the main thread, from one scripted frame to the next.
- `wall`: elapsed time per frame. It depends on the rasteriser.
- `input`, `inputWorst`: median and longest time from an input to the frame that shows it, for the frames of the script that change `query` in `search-typing` and `columns` in `media-grid-zoom`. The clock starts at the mark, right before the program gets the new value, and stops when `vkQueuePresentKHR` returns for the next presented frame. Both programs get their input at the start of a frame, so the wait of a real key press for the next frame is not included. `cpu` reports it as the programs run. The `input` action also waits for the queue of the driver after every present, so there it ends when the pixels are done.
- `presented`: frames handed to the swapchain. Both programs skip a frame in which nothing changed.

Qt Quick renders on its own thread and LoomDesktop on the main thread, so compare `framework` for cost and `main` for the time that input has to wait.

## What differs

The Qt program follows what LoomDesktop draws on Linux: inline section headers, because it has no sticky ones, plain grey boxes for icons that the bench has no files for, and no fades for rows that come and go.

- Regular text looks slightly heavier in Qt.
- After the script the search list is one row off and the chat about 200 points, because the programs keep their place differently when rows change above.
- Rows of the grids hold ten photos or five stickers in a `ListView`, because a `GridView` has no section headers.
- `media-grid-zoom` is one C++ item with a scene graph node per tile, because `GridView` cannot animate a change of its columns. It keeps every size of a photo, as the bench does. A duration badge is one texture, clipped to its tile.
- When 14 columns become 10, LoomDesktop puts the tiles below the second row at their places at once. The Qt program moves all of them, so it does slightly more.
- The frames of a sticker are one texture in Qt and 60 pictures in LoomDesktop.
- The bouncy spring of a pressed sticker is an `OutBack` curve of the same length.

## Clock

`Runner` keeps one animation running all the time. Without it Qt starts its animation clock at zero after a pause, and an animation that begins then jumps to its end. Numbers of `search-typing`, `chat-fling-live` and the grids from before this change miss a part of that work.

## GTK 4

`Gtk4` plays `media-grid-zoom`, `media-grid-fling` and `search-typing` from the same exported files with GTK 4 and GSK. It is one widget that builds a tree of render nodes for what is visible. Rows and tiles keep their nodes and textures between frames.

    sudo apt install libgtk-4-dev nlohmann-json3-dev
    cmake -S Gtk4 -B out/gtk -G Ninja -DCMAKE_BUILD_TYPE=Release
    cmake --build out/gtk
    GSK_RENDERER=vulkan out/gtk/native-baseline-gtk --scene media-grid-zoom --data out/data --frames 240 --settle 620

GTK 4.14 of Ubuntu 24.04 takes its older GL renderer when Vulkan runs in software. `GSK_RENDERER=vulkan` gives it the same kind of driver as the other programs. GTK 4.20 takes Vulkan by itself.

GTK draws and submits every frame on the main thread, there is no render thread. Without a compositor its frame clock runs at 60 Hz, so a scripted frame takes 16.7 ms there. The script and the animations still advance by 1/120 s for each frame.

GTK 4.14 builds its Vulkan pipelines anew when the number of textures in a frame crosses a power of two, which costs tens of milliseconds in `media-grid-zoom`. GTK 4.20 does not show this, so both versions are worth measuring.
