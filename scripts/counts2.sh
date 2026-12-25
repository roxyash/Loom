# counts.sh : waits for each package, then counts; order matters, 3 at a time
export R=$HOME/r
one() { pkg=${1%%:*}; for i in $(seq 1200); do [ -e $R/pkg/$pkg/commit ] && break; sleep 3; done; sleep 2; JOBS=1 bash ~/kit/tools/count.sh $1; }
export -f one
printf '%s\n' "$@" | xargs -P 2 -I{} bash -c 'one {}'
echo DONE
