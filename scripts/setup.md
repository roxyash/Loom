# How the programs were built
Ubuntu 24.04 x86_64, 4 cores (Xeon 2.1 GHz), Swift 6.2.3 from the image swift:6.2.3-noble (download.swift.org is blocked here), Rust 1.100.0, Qt 6.4 of Ubuntu, Mesa 25.2.8 lavapipe.

    git worktree add nat <main>; git archive origin/native-linux-final Benchmarks/NativeBaseline | tar -x -C nat
    cd nat/Benchmarks/NativeBaseline
    cmake -S QtQuick -B out/qt -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build out/qt
    cmake -S FrameMeter -B out/meter -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build out/meter
    (cd Exporter && swift build -c release)
    Exporter/.build/release/SceneExporter out/data 240 media-grid-zoom media-grid-fling search-typing chat-fling-live sticker-grid-fling

The exporter is built against the same main, so both programs get the scene scripts of that commit. The Loom package is the full one of package.sh (with the x86-64-v3 library) from a tree that has the tick mark and the picture tool of tools/prepare.sh.
