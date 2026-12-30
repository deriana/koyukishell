#!/bin/sh
# Run Green Hour in a second Hyprland, inside a window. Close the window to stop.
# The NO_SD flags keep it from replacing the real session's systemd/dbus environment.
here=$(dirname "$(readlink -f "$0")")
export HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_TARGET=1
unset HYPRLAND_INSTANCE_SIGNATURE
exec Hyprland -c "$here/hyprland.lua"
