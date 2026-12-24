#!/usr/bin/env bash
set -euo pipefail
echo 'Acquire::Retries "3"; Acquire::http::Timeout "20"; Acquire::https::Timeout "20";' | sudo tee /etc/apt/apt.conf.d/99retry
for attempt in 1 2 3 4; do
    if sudo timeout -k 5 120 apt-get update && sudo timeout -k 5 300 apt-get install -y ffmpeg libasound2-dev libfontconfig-dev libwayland-dev libx11-xcb-dev libxcb-randr0-dev libxcb-xfixes0-dev libxkbcommon-dev libxkbcommon-x11-dev mesa-vulkan-drivers pkg-config x11-apps xdotool xvfb; then exit 0; fi
    sudo dpkg --configure -a || true
done
exit 1
