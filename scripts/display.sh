#!/bin/bash
# display.sh : Xorg with the dummy driver on :80, 1920x1440 at 108 Hz
export DISPLAY=:80; xdpyinfo >/dev/null 2>&1 && exit 0
setsid nohup Xorg :80 -config ${1:-$HOME/nat/Benchmarks/NativeBaseline/xorg-dummy.conf} -noreset -nolisten tcp > ~/r/log/xorg.log 2>&1 < /dev/null &
for i in $(seq 50); do xdpyinfo >/dev/null 2>&1 && break; sleep 0.2; done; xdpyinfo | grep dimensions
