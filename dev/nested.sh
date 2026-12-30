#!/bin/sh
# Run Green Hour in a second Hyprland, inside a window. Close the window to stop.
# The NO_SD flags keep it from replacing the real session's systemd/dbus environment.
here=$(dirname "$(readlink -f "$0")")
export HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_TARGET=1
unset HYPRLAND_INSTANCE_SIGNATURE
export GREEN_HOUR_NESTED=1
# "nested.sh notifications" gives it a message bus of its own, so that apps in it
# can send notifications here. Music players outside it are not seen then.
if [ "$1" = notifications ]; then
    export GREEN_HOUR_OWN_BUS=1
    exec dbus-run-session Hyprland -c "$here/hyprland.lua"
fi
exec Hyprland -c "$here/hyprland.lua"
