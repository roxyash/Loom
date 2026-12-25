# How the programs were built
Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the image swift:6.2.3-noble (its /usr in /opt/swift), Rust 1.100.0.

    git worktree add --detach ~/nat bed25979; git archive origin/native-linux-final Benchmarks/NativeBaseline | tar -x -C ~/nat
    cd ~/nat/Benchmarks/NativeBaseline; export NB=$PWD R=$HOME/r
    cmake -S Gtk4 -B out/gtk -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build out/gtk
    cmake -S FrameMeter -B out/meter -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build out/meter
    (cd Exporter && swift build -c release) && Exporter/.build/release/SceneExporter out/data 240 media-grid-zoom media-grid-fling search-typing
    scripts/build.sh bed25979 main

GTK 4.14.5 is the one of Ubuntu 24.04 (Mesa 25.2.8). GTK 4.20.1 with Pango 1.56.3 and Mesa 25.2.8 comes from the image ubuntu:25.10: `apt-get install --no-install-recommends libgtk-4-1 mesa-vulkan-drivers` in a container, `docker export NAME | tar -x -C $R/questing usr/lib usr/share/vulkan usr/share/fontconfig`. scripts/gtk420.sh starts the same binary with the loader and all libraries of 25.10. The binary itself was compiled against the headers of 4.14, not again against those of 4.20.
Display: Xorg with the dummy driver and xorg-dummy.conf, 1920x1440 at 108 Hz.
