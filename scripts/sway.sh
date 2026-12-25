# sway.sh DIR SCALE [W H] : starts a headless sway, writes its display and socket to DIR/env
d=$1; mkdir -p $d; export XDG_RUNTIME_DIR=$d WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 XDG_CURRENT_DESKTOP=sway; chmod 700 $d; unset DISPLAY WAYLAND_DISPLAY
cat > $d/config <<C
xwayland disable
output HEADLESS-1 mode ${3:-1920}x${4:-1440}@60Hz scale $2
default_border none
default_floating_border none
for_window [app_id=".*"] floating enable
for_window [title=".*"] floating enable
seat * hide_cursor 0
exec sh -c 'echo "export XDG_RUNTIME_DIR=$d WAYLAND_DISPLAY=\$WAYLAND_DISPLAY SWAYSOCK=\$SWAYSOCK" > $d/env'
C
sway -c $d/config > $d/log 2>&1 & echo $! > $d/pid; for i in $(seq 50); do [ -s $d/env ] && break; sleep 0.1; done; cat $d/env
