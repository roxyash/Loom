. ~/kit/env.sh; cd ~/r; JOBS=${JOBS:-3} bash ~/kit/tools/count.sh "$@" > log/count-$TAG.txt 2>&1; date +%T; cat log/count-$TAG.txt | cut -c1-300
