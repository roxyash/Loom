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
