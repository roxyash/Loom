#!/bin/bash
# gtk-setup.sh : the GTK program, frame meter and scene data as in verify-clock scripts/setup.md, GTK 4.20 out of the image ubuntu:25.10
. ~/kit/env.sh; cd /home/user/Loom; [ -d ~/nat ] || { git worktree add -q --detach ~/nat bed25979; git archive origin/native-linux-final Benchmarks/NativeBaseline | tar -x -C ~/nat; }
cd ~/nat/Benchmarks/NativeBaseline; cp ~/ref/clock/scripts/meter.cpp FrameMeter/meter.cpp
cmake -S Gtk4 -B out/gtk -G Ninja -DCMAKE_BUILD_TYPE=Release > ~/r/log/gtk.log 2>&1 && cmake --build out/gtk >> ~/r/log/gtk.log 2>&1; echo gtk $?
cmake -S FrameMeter -B out/meter -G Ninja -DCMAKE_BUILD_TYPE=Release > ~/r/log/meter.log 2>&1 && cmake --build out/meter >> ~/r/log/meter.log 2>&1; echo meter $?
( docker rm -f q >/dev/null 2>&1; docker run --name q --network host -e http_proxy -e https_proxy ubuntu:25.10 sh -c 'apt-get update -q && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends libgtk-4-1 mesa-vulkan-drivers' > ~/r/log/questing.log 2>&1; echo questing $?; mkdir -p ~/r/questing; docker export q | tar -x -C ~/r/questing usr/lib usr/share/vulkan usr/share/fontconfig; echo export $? ) &
(cd Exporter && nice swift build -c release > ~/r/log/exporter.log 2>&1; echo exporter $?; cd ..; Exporter/.build/release/SceneExporter out/data 240 media-grid-zoom > ~/r/log/data.log 2>&1; echo data $?; ls out/data)
wait
