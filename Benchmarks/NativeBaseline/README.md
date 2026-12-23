# Native baseline for Linux

A Qt Quick program that plays four scenes of LoomLayoutBench, and the tools to compare it with LoomDesktop: `media-grid-fling`, `chat-fling-live`, `search-typing` and `sticker-grid-fling`.

- `Exporter` runs the scene scripts of `LoomBenchScenes` against a recorder. It writes the seeded data, the input of every frame and the pictures of the bench.
- `QtQuick` plays the exported files. It uses `ListView` with `reuseItems`, C++ models, one QML file per scene, and a `QAnimationDriver` on the clock of the bench: 30 warm-up frames, 120 frames per second of scene time.
- `FrameMeter` is a Vulkan layer that is also preloaded. It measures both programs in the same way: a mark at the start of every scripted frame, the processor time of every thread, and the number of presented frames.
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
python3 measure.py peak $both --data out/data --out out/peak --displays $displays
LP_NO_RAST=1 python3 measure.py loop $both --data out/long --out out/loop --frames 72000 --displays $displays
python3 measure.py callgrind $both --data out/data --out out/callgrind
python3 idle.py --dist ../../Devkit/desktop/dist/LoomDesktop --scenes ../LoomLayoutBench/Scenes/Scenarios --qt out/qt/native-baseline \
    --data out/data --out out/idle
```

Close everything else before `cpu`. `peak` and `loop` run several programs at once, each on its own display, because only memory is read there. `LP_NO_RAST=1` makes Mesa skip the filling of pixels, so that 72,000 frames take minutes. The programs still record and submit every frame.

`measure.py` gives each window the keyboard focus. Without it GPUI holds a window at 30 frames per second, and LoomDesktop then needs 10 to 25% more processor time per frame. `--pace 9` holds the Qt program at the rate of the 108 Hz display, as GPUI does.

The bench of LoomDesktop hands its photos over on the main dispatch queue. On Linux nothing serves that queue during `--bench`, so the photos never appear. The meter serves it once per scripted frame. `--no-photos` turns that off.

## What the numbers mean

All times are milliseconds of processor time per scripted frame, over 240 frames.

- `process`: every thread. With a software rasteriser most of it is the rasteriser.
- `application`: without the threads that the Vulkan driver starts. A thread belongs to the library whose code it runs, because threads without a name take the one of their parent. Driver code that runs on the threads of the program still counts.
- `framework`: also without the threads that scale the photos, which are part of the bench.
- `main`, `p50`, `p95`, `p99`: the main thread, from one scripted frame to the next.
- `wall`: elapsed time per frame. It depends on the rasteriser.
- `presented`: frames handed to the swapchain. Both programs skip a frame in which nothing changed. LoomDesktop runs the script on every tick and paints only the ticks that need it, so the meter counts ticks.

Qt Quick renders on its own thread and LoomDesktop on the main thread, so compare `framework` for cost and `main` for the time that input has to wait.

## Results

Main at 937a86a7, 4 virtual processors of an Intel Xeon at 2.1 GHz, lavapipe of Mesa 25.2.8, Qt 6.4.2. Medians of 5 runs in turns, with the lowest and highest in brackets.

| Scene | `framework` LoomDesktop | `framework` Qt | Ratio | `main` LoomDesktop | `main` Qt |
|---|---|---|---|---|---|
| `media-grid-fling` | 2.99 (2.84 to 3.03) | 2.05 (1.82 to 2.15) | 1.5 | 2.98 | 0.65 |
| `chat-fling-live` | 3.03 (2.88 to 3.12) | 2.55 (2.44 to 2.79) | 1.2 | 3.03 | 0.87 |
| `search-typing` | 3.25 (2.89 to 4.03) | 3.25 (3.01 to 3.49) | 1.0 | 3.25 | 1.84 |
| `sticker-grid-fling` | 2.26 (2.18 to 2.43) | 0.73 (0.72 to 0.78) | 3.1 | 2.25 | 0.31 |

Memory in MB. The peak is the median of 5 runs of `peak`. The loop is the proportional set size of `loop` after a tenth and after nine tenths of 72,000 frames.

| Scene | Peak `Rss` LoomDesktop | Peak `Rss` Qt | Loop LoomDesktop | Loop Qt |
|---|---|---|---|---|
| `media-grid-fling` | 341 | 379 | 690 to 706 | 269 to 279 |
| `chat-fling-live` | 239 | 377 | 268 to 640 | 383 to 434 |
| `search-typing` | 181 | 299 | 92 to 92 | 240 to 262 |
| `sticker-grid-fling` | 249 | 307 | 158 to 159 | 198 to 198 |

The bench of LoomDesktop keeps every photo it has made, up to 4,000 for each size, which probably explains its two long loops with photos. The Qt program lets go of them.

In `sticker-grid-fling` LoomDesktop uploads about 18 new sticker frames, 1.6 MB, per scripted frame. None of them is a picture that left the atlas and came back.

## What differs

The Qt program follows what LoomDesktop draws on Linux: plain grey boxes for icons that the bench has no files for, and no fades for rows that come and go.

- LoomDesktop pins the header of the first visible section since #2404. The Qt program still draws every header inline, so it draws one header less.
- Regular text looks slightly heavier in Qt.
- After the script the search list is one row off and the chat about 200 points, because the programs keep their place differently when rows change above.
- Rows of the grids hold ten photos or five stickers in a `ListView`, because a `GridView` has no section headers.
- The frames of a sticker are one texture in Qt and 60 pictures in LoomDesktop.
- The bouncy spring of a pressed sticker is an `OutBack` curve of the same length.
