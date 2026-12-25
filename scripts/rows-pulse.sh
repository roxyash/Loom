# rows-pulse.sh : pictures with rows reused while the first tile pulses, without and with the repair, and the 1000 high reference
. ~/kit/env.sh; cd $R/tree-fix; f=Devkit/desktop/Sources/LoomDesktop/Painter.swift
run() { bash ~/kit/rows-build.sh $1 && mkdir -p $R/pulse-$1 && PROBE=$R/pulse-$1 bash ~/kit/rows-test.sh $1 pulse-$1 1 ProbeTests/testPulse; }
run pulsefix; git show 6e5d415f:$f > $f; run pulsemain; git checkout -q $f; rm Devkit/desktop/Tests/LoomDesktopTests/ProbeTests.swift; git status --short
python3 -I -W ignore - $R <<'P'
import sys
from PIL import Image, ImageChops
R=sys.argv[1]
def d(a,b): return sum(1 for p in ImageChops.difference(a,b).getdata() if max(p)>2)
for n in [16,17,18,19,20,21,22,23,24,26,28,30,32]:
    g=lambda w,k: Image.open(f'{R}/pulse-{w}/{n}-{k}.png').convert('RGB').crop((0,0,460,640))
    o,w,t=g('pulsemain','pr'),g('pulsefix','pr'),g('pulsefix','tall')
    print(n,'main/repair',d(o,w),'main/tall',d(o,t),'repair/tall',d(w,t))
P
