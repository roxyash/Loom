#!/bin/bash
# still.sh PKG SECONDS x11|wayland TAG [ARGS or NAME=VALUE...] : wake ups of every thread (voluntary context switches) and memory of a window that does not change
: "${R:=$HOME/r}"; pkg=$1 secs=$2 sys=$3 tag=$4; shift 4; o=$R/still/$tag; rm -rf $o; mkdir -p $o; envs=(); args=(); for a in "$@"; do case $a in *=*) envs+=("$a");; *) args+=("$a");; esac; done
export GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
if [ $sys = x11 ]; then Xvfb -displayfd 3 -screen 0 1400x1000x24 3> $o/display > /dev/null 2>&1 & x=$!; for i in $(seq 50); do [ -s $o/display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $o/display); unset WAYLAND_DISPLAY
else S=$(mktemp -d /tmp/sw.XXXXXX); bash $HOME/kit/sway.sh $S 1 > /dev/null; . $S/env; x=$(cat $S/pid); unset DISPLAY; fi
cd $R/pkg/$pkg; env "${envs[@]}" ./LoomDesktop ${DOC:-$R/hand/hand.loom} --size ${SIZE:-900x700} "${args[@]}" > $o/log 2>&1 & p=$!
[ "${TWO:-}" = 1 ] && { sleep 3; w=$(xdotool search --onlyvisible --name Hand | head -1); xdotool mousemove --window $w 208 32 click 1; sleep 2; echo "windows $(xdotool search --onlyvisible --name . 2>/dev/null | wc -l)" >> $o/log; }
sleep 10; snap() { for t in /proc/$p/task/*; do echo "$(basename $t) $(tr ' ' _ < $t/comm) $(awk '/^voluntary/{print $2}' $t/status) $(awk '{print $14+$15}' $t/stat)"; done | sort; }
snap > $o/a; sleep $secs; snap > $o/b; grep -E "^(Pss|Pss_Anon|Rss):" /proc/$p/smaps_rollup > $o/mem; grep VmHWM /proc/$p/status >> $o/mem
python3 -I - $o $secs $tag <<'P'
import sys
o,s,tag=sys.argv[1],float(sys.argv[2]),sys.argv[3]
rd=lambda f:{l.split()[0]:l.split()[1:] for l in open(f"{o}/{f}")}
a,b=rd("a"),rd("b"); w={}; cpu=0
for t,(n,v,c) in b.items():
    d=int(v)-int(a.get(t,(n,0,0))[1]); cpu+=int(c)-int(a.get(t,(n,0,0))[2]); k=n.rstrip("0123456789-:"); w[k]=w.get(k,0)+d
print(tag,"wake ups/s %.2f"%(sum(w.values())/s),{k:round(v/s,2) for k,v in sorted(w.items(),key=lambda x:-x[1]) if v},"cpu ms/s %.2f"%(cpu*10/s),"threads",len(b),"|"," ".join(f"{l.split()[0]} {int(l.split()[1])/1024:.1f} MB" for l in open(o+"/mem")))
P
kill $p; sleep .3; kill $x
