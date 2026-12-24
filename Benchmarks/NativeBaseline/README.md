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

`measure.py` gives each window the keyboard focus. Without it GPUI holds a window at 30 frames per second, and LoomDesktop then needs about 40% more processor time per frame. `--pace 9` holds the Qt program at the rate of the 108 Hz display, as GPUI does.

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

# Native baseline for Windows

`Direct2D` plays the same four scenes and `media-grid-zoom` from the same exported data. It is a C++20 Win32 program that needs only the Windows SDK.

- Text is laid out with DirectWrite and kept with its row. Pictures are Direct2D bitmaps on the device.
- Every row is a DirectComposition visual with its own surface. Scrolling moves visuals. Only new or changed rows are drawn.
- A sticker is one visual that shows a part of its sheet of 60 frames, so an animated sticker draws nothing. Every sheet is committed before the next one is made, so the memory of its drawing is free again.
- In the zooming grid every tile is a visual. Tiles with the same photo share one surface, and a change of the number of columns moves and scales the visuals with the same spring as `.snappy`. A new surface replaces the old one when the photo of the new size arrives.
- The bar of the photo grid is a DirectComposition blur and colour effect over the rows under it.
- Photos are converted and scaled with WIC on a worker thread.
- Every emoji is drawn once into a bitmap. Text with emoji then copies the bitmap, because drawing a colour glyph again costs much more.
- `FrameMeter/meter_windows.cpp` is a library that `frame-meter.exe` loads into both programs before they start.

GitHub's Windows machines have no GPU. Both programs draw with WARP, the software renderer of Direct3D, which every table names as its adapter.

## Run

The workflow `native-windows.yml` builds and measures everything. `part=all` compares the programs, `part=native` builds the Direct2D program and takes pictures, `part=loop` runs the ten minute loop.

```sh
cmake -S Direct2D -B out/direct2d -A x64 && cmake --build out/direct2d --config Release
cmake -S FrameMeter -B out/meter -A x64 && cmake --build out/meter --config Release
python windows.py
both="--loom <dist/LoomDesktop/LoomDesktop.exe> --direct2d <native-baseline.exe> --meter <folder with frame-meter.exe> --data out/data"
python measure.py shot $both --out out/shots
python measure.py cpu $both --out out/cpu
python measure.py loop $both --data out/long --out out/loop --frames 72000 --seconds 600
```

## What the numbers mean on Windows

A scripted frame starts when the program takes the next step of the script: the tick of the bench in LoomDesktop, a call to the meter in the Direct2D program. Frames 0 to 239 are measured after 30 warm-up frames. Both programs wait for the compositor between frames.

- `frame`: wall time from the start of a frame to the return of its last present. LoomDesktop ends a frame with `IDXGISwapChain::Present`, the Direct2D program with `IDCompositionDevice::Commit`. Frames that present nothing are left out. It does not include the work that WARP does later on its own threads, or the work of `dwm.exe`.
- `main`: processor time of the main thread per frame, from `QueryThreadCycleTime`, from one start of a frame to the next. The cycles are turned into milliseconds with the rate measured over the same frames. `mainTimes` is the same from `GetThreadTimes`, which counts in steps of 15.6 ms and is only a check.
- `frameP99` and `p99`: the 99th percentile of the 240 values of `frame` and `main`.
- `process`: processor time of all threads of the program per frame, from `QueryProcessCycleTime`. It holds the rasteriser.
- `compositor`: processor time of `dwm.exe` per frame. It puts the windows together for both programs, and it moves and blurs the visuals of the Direct2D program. It also serves the rest of the desktop.
- `peakPrivate` and `private`: the peak of the commit charge of the process and its private bytes at the end of frame 239, from `GetProcessMemoryInfo`.

- `peakWorkingSet`: the peak of the physical memory of the process.
- `compositorPrivate`: private bytes of `dwm.exe`.

The surfaces of DirectComposition visuals are not in the private bytes of the program. Therefore read `peakPrivate` together with `peakWorkingSet` and `compositorPrivate`.

## How the meter gets in

`frame-meter.exe` starts a program suspended and queues the load of the meter library on its main thread. A remote thread must not load it: that thread would become the main thread of libdispatch.

The bench of LoomDesktop hands its photos over on the main dispatch queue. On Windows and Linux nothing serves that queue under `--bench`, so plain runs draw placeholders in place of photos. DemidPT reported this in #1384 and #2525 and offered to turn the delivery on for Windows in LoomDesktop. This baseline does not change LoomDesktop. Only the measured run is different: the meter serves the queue once per frame, after the start of the frame. The fields `photos`, `photosRefused` and `photoPaints` in the output of a LoomDesktop run show that the photos arrived and were drawn.

## Profile

`windows_profile.py` records a sampled ETW profile with `xperf` for each scene and program, and keeps only the samples of the measured frames. It lists the modules and functions of the main thread, of the other threads and of `dwm.exe`.

```sh
python windows_profile.py $both --out out/profile
```

## What differs on Windows

- The screen of the machine is at most 1600x1200. The window of the media grid is larger, so a part of it is off the screen for both programs.
- The two programs do not present the same number of frames in the chat and search scenes. See `presented`.
- The chat and search scenes show the same content at a slightly different scroll position.
- Small icons are grey squares in both programs.
- Both sides use Segoe UI, but LoomDesktop and DirectWrite do not place glyphs in the same way.
- Wheel messages of the idle test move the Direct2D program by 60 pixels per notch.
