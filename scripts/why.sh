# why.sh TEST : backtraces of every place that ends the kept scene (Rust debug library)
cd ~/r/tree-port/Devkit/desktop; export LD_LIBRARY_PATH=$HOME/r/lib-dbg VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
cat > ~/r/why.lldb <<'X'
settings set target.disable-aslr false
breakpoint set -r "stage::(carry::Carry|replay::Replay)>?::lose$"
breakpoint command add 1 -o "bt 12"
breakpoint modify --auto-continue true 1
run
quit
X
timeout 100 /opt/swift/usr/bin/lldb -b -s ~/r/why.lldb -- $(ls -d .build/debug/*PackageTests.xctest) LoomDesktopTests.SceneCarryTests/$1 > ~/r/log/why-$1.txt 2>&1
python3 -I - ~/r/log/why-$1.txt <<'X'
import sys,re,collections
c=collections.Counter(); cur=[]
for l in open(sys.argv[1]):
    m=re.search(r'frame #(\d+): 0x\w+ \S+`(.*)',l)
    if not m: continue
    if m[1]=='0' and cur: c[' <- '.join(cur)]+=1; cur=[]
    if int(m[1])<12: cur.append(m[2].split(' at ')[0][:70]+' '+(m[2].split(' at ')[1] if ' at ' in m[2] else ''))
if cur: c[' <- '.join(cur)]+=1
for k,n in c.most_common(8): print(n,k[:1500],'\n')
X
