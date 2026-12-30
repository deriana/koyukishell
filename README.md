# Green Hour

A Quickshell desktop shell for Hyprland.

Try it without touching the running desktop:

    ~/.config/quickshell/green-hour/dev/nested.sh

Inside the test window the mod key is `ALT`: `ALT+T` terminal, `ALT+Q` close,
`ALT+1..0` workspaces, `ALT+SPACE` launcher, `ALT+V` clipboard, `ALT+W` wallpaper,
`ALT+S` screenshot, `ALT+TAB` all workspaces, `ALT+R` restart the shell. Saved changes load by themselves,
but a new file or type sometimes needs that restart.

In the clipboard panel Enter copies files as files, and Shift+Enter as their paths.

Settings live in `config.json` and reload when saved.

## Bar popups

Click the visualizer for music, the clock for the calendar, and the right pill
for volume, quick settings, notifications and power. Escape or a click outside
closes them. From a script or key bind:

    qs -c green-hour ipc call bar toggle quick

Names: `music`, `calendar`, `volume`, `quick`, `battery`, `notifications`, `power`, and the
quick settings pages `wifi`, `bluetooth` and `sound`.

In the test window Lock, Sleep, Restart and Shut down do nothing. Wi-Fi,
Bluetooth, volume and brightness are real.

Night light needs `hyprsunset`.
