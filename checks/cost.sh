# cost.sh side dist scene frames run : main thread Ir per scripted frame, from a dump at each Bench.tick
S=/tmp/claude-0/-home-user-Loom/80823142-ee53-53b9-b8d8-dcdaad0878ce/scratchpad
o=$S/cost/$3.$5.$1; rm -rf $o; mkdir -p $o; cd $2
setsid xvfb-run -a -s '-screen 0 1920x1440x24' valgrind --tool=callgrind --separate-threads=yes --dump-before='$s11LoomDesktop5BenchC4tickSdyF' --callgrind-out-file=$o/cg ./LoomDesktop --bench $3 --frames $4 --json $o/out.json > $o/log 2>&1 &
p=$!; last=$((31+$4+1)); end=$((SECONDS+${6:-400}))
until [ -e $o/cg.$((last+1))-01 ] || [ $SECONDS -gt $end ] || ! kill -0 $p 2>/dev/null; do sleep 1; ls $o | grep -E 'cg\.[0-9]+-(0[2-9]|[1-9][0-9])$' | sed "s#^#$o/#" | xargs -r rm -f; done
kill -- -$p; sleep 1; kill -9 -- -$p 2>/dev/null
python3 - $o $4 <<'PY' > $o.txt
import sys,re,os
o,n=sys.argv[1],int(sys.argv[2]); v=[]
for i in range(1,33+n+1):
    try: t=open(f"{o}/cg.{i}-01").read()
    except OSError: break
    v.append(int(re.search(r'^(?:totals|summary): (\d+)',t,re.M).group(1)))
# dump k ends right before tick k, tick 31 has index 0, so dump 32 (v[31]) is scripted frame 0
f=v[31:31+n]
print(len(v),len(f),sum(f)//max(1,len(f))); print(*f)
PY
rm -rf $o/cg.*
