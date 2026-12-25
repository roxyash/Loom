# proof-app.sh BUNDLE LIB DOC OUT : the program in a real X window, five taps, trace of every frame
. ~/kit/env.sh; export DISPLAY=:77 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1) LD_LIBRARY_PATH=$R/lib-$2 CARRY_TRACE=1; unset WAYLAND_DISPLAY
: > $4; Xvfb :77 -screen 0 900x700x24 >/dev/null 2>&1 & x=$!; sleep 1.5
$R/bundle-$1/LoomDesktop $3 >> $4 2>&1 & p=$!; sleep 6
w=$(xdotool search --onlyvisible --pid $p | tail -1); [ -n "$w" ] || w=$(xdotool search --onlyvisible --name . | tail -1); eval $(xdotool getwindowgeometry --shell $w); echo "window $w ${WIDTH}x$HEIGHT at $X,$Y"
for i in 1 2 3 4 5; do xdotool mousemove $((X+WIDTH/2)) $((Y+HEIGHT/2)); sleep 0.6; echo "T TAP $i" >> $4; xdotool click 1; sleep 1.6; done
eval "$5"
import -window root ${4%.txt}.png 2>/dev/null; kill -0 $p 2>/dev/null && echo alive || { wait $p; echo "ended with $?"; }; kill $p $x 2>/dev/null; wait 2>/dev/null
