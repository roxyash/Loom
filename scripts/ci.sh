# the Linux steps of xplat.yml, job loom-desktop, on the package of tree-test
cd ~/r/tree-test/Devkit/desktop; L=~/r/log; mkdir -p dist/shots $L/ci
s() { n=$1; shift; "$@" > $L/ci/$n.log 2>&1; echo "$n rc $? $(tail -n1 $L/ci/$n.log | cut -c1-160)"; }
(cd dist; s home LoomDesktop/LoomDesktop --shot shots/home.png; s welcome LoomDesktop/LoomDesktop LoomDesktop/demo/welcome.loom --click 60,220 --click 200,220 --type Loom --scroll 200,500,0,-200 --shot shots/welcome.png)
s backdrop python3 Tests/backdrop/check.py dist/LoomDesktop &
s ime python3 Tests/ime/check.py replay dist/LoomDesktop &
s drop python3 Tests/drop/check.py dist/LoomDesktop &
s selection python3 Tests/selection/check.py dist/LoomDesktop & wait
cat > $L/ci/window.sh <<'W'
LoomDesktop/LoomDesktop LoomDesktop/demo/welcome.loom &
app=$!
window=$(timeout 60 xdotool search --sync --onlyvisible --name 'Loom on GPUI' | head -1)
sleep 3
import -window root shots/window.png
xdotool mousemove --window "$window" 60 220 click 1
sleep 1
import -window root shots/window-pressed.png
kill -0 "$app"
kill "$app"
W
cd dist; s window xvfb-run -a -s '-screen 0 1280x1024x24' bash -e $L/ci/window.sh
compare -metric AE shots/window.png shots/window-pressed.png null: > $L/ci/compare.log 2>&1; echo "compare rc $? (1 wanted) $(cat $L/ci/compare.log)"
