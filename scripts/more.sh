. ~/kit/env.sh; cd ~; a=()
for i in 2 3 4 5; do for s in media-grid-fling media-grid-zoom; do a+=(base:$s:AGAIN=$i send:$s:AGAIN=$i); done; done
JOBS=4 bash ~/kit/tools/count.sh "${a[@]}" > ~/r/log/more.out 2>&1; echo MORE DONE >> ~/r/log/more.out
