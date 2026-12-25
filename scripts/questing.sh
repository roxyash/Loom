#!/bin/bash
# questing.sh : GTK 4.20 and Mesa of Ubuntu 25.10 out of its image into $R/questing
docker rm -f questing >/dev/null 2>&1; docker run --name questing --network host -e http_proxy -e https_proxy -e HTTP_PROXY -e HTTPS_PROXY ubuntu:25.10 sh -c 'apt-get update -q && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends libgtk-4-1 mesa-vulkan-drivers' > ~/r/log/questing.log 2>&1; echo questing $?
mkdir -p ~/r/questing; docker export questing | tar -x -C ~/r/questing usr/lib usr/share/vulkan usr/share/fontconfig; echo export $?
