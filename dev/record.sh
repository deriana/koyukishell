#!/bin/sh
# The recorder only knows real screens. For the test window this turns a place in
# it into the place on the real screen, and records there. The window has to stay
# in view, as the recording shows whatever is on that part of the screen.
inner=$HYPRLAND_INSTANCE_SIGNATURE
pid=$(hyprctl instances -j | jq -r --arg i "$inner" '.[] | select(.instance == $i).pid')
for i in $(hyprctl instances -j | jq -r '.[].instance'); do
    [ "$i" = "$inner" ] && continue
    at=$(hyprctl -i "$i" clients -j | jq -r --argjson p "$pid" '.[] | select(.pid == $p) | "\(.at[0]) \(.at[1])"' | head -n 1)
    [ -n "$at" ] && outer=$i && break
done
[ -n "$outer" ] || exit 1
WAYLAND_DISPLAY=$(hyprctl instances -j | jq -r --arg i "$outer" '.[] | select(.instance == $i).wl_socket')
export WAYLAND_DISPLAY
region=$4 # -w region -region WxH+X+Y ...
size=${region%%+*}
place=${region#*+}
x=$((${place%+*} + ${at% *}))
y=$((${place#*+} + ${at#* }))
shift 4
exec gpu-screen-recorder -w region -region "$size+$x+$y" "$@"
