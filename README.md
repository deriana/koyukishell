# Koyuki Shell

A Quickshell desktop shell for Hyprland.

## On the real desktop

    koyuki on      # Koyuki Shell instead of Caelestia, in the running session
    koyuki off     # back to Caelestia, also CTRL+SUPER+SHIFT+R

`koyuki` is `bin/koyuki`, linked from `~/.local/bin`. Windows stay open, and `~/.config/hypr` is
not changed: `hypr/desktop.lua` is laid over it until `off` or the next login, which starts
Caelestia as always. If Koyuki Shell does not start, Caelestia comes back by itself.

Keys for windows, workspaces and apps stay the same. These are Koyuki Shell's:

| Keys | |
| --- | --- |
| `SUPER` alone | launcher |
| `SUPER+TAB`, four fingers up | all workspaces |
| `ALT+TAB` | switch windows |
| `SUPER+N`, `SUPER+K` | notifications, quick settings |
| `SUPER+V`, `SUPER+.` | clipboard, emoji |
| `Print`, `SUPER+SHIFT+S` | screenshot |
| `CTRL+ALT+R`, `SUPER+SHIFT+C` | record, pick a colour |
| `SUPER+I` | settings |
| `SUPER+L`, `CTRL+ALT+Delete` | lock, power menu |
| four fingers down | leave all workspaces, or sleep |
| `CTRL+SUPER+ALT+R` | restart the shell |

Closing the lid sleeps, as logind does it, and the screen is locked first.

## Test window

Try it without touching the running desktop:

    ~/.config/quickshell/koyuki/dev/nested.sh

Inside the test window the mod key is `ALT`: `ALT+T` terminal, `ALT+Q` close,
`ALT+1..0` workspaces, `ALT` alone or `ALT+SPACE` launcher, `ALT+V` clipboard, `ALT+W` wallpaper,
`ALT+Up`/`ALT+Down` volume (with `SHIFT` brightness), `ALT+U` mute, `ALT+S` screenshot, `ALT+L` lock, `ALT+I` settings, `ALT+M` notifications (`SHIFT` sends a trial one), `SUPER+TAB` or `ALT+O` all workspaces, `ALT+N` switch windows (`SHIFT` goes back), `ALT+R` restart the shell. Saved changes load by themselves,
but a new file or type sometimes needs that restart.

On a touchpad, hold `ALT` and move two fingers: up and down for all workspaces,
sideways to switch. Inside that view two fingers alone move the selection.

In the clipboard panel Enter copies files as files, and Shift+Enter as their paths.

Locking by itself, turning the screen off and sleeping are off in the test window. Their
times are under `idle` in `config.json`.

The launcher also finds the shell's own tools: type "emoji", "colour", "record" or
"screenshot". Videos go to Recordings in the videos folder. In the test window a video
shows whatever is on that part of the real screen, so keep the window in view.

Only one program can receive notifications, and that stays the real desktop. To
try them here with real apps, start the window with `dev/nested.sh notifications`.

## Settings

`SUPER+I`, the button beside the brightness slider, or "settings" in the launcher. They live in
`config.json`, which also reloads when it is edited by hand.

Keyboard, touchpad and window options show what the Hyprland config says. Only what is changed
here goes over it, and Reset gives it back. Screens are the exception: on the real desktop they
start at a scale of 100%. A new screen scale goes back by itself after 12
seconds unless it is kept. From a script: `qs -c koyuki ipc call settings open Bar`.

## Moving wallpapers

Put an mp4, webm, mkv, mov or gif in the wallpaper folder. Clicking a wallpaper shows it up
close, with buttons for the desktop, the lock screen or both. A video has no sound, and rests behind a full screen
window, on that screen only, while locked, and while nobody is there. Needs `qt6-multimedia`, and
`ffmpeg` for the still that is shown when it cannot play.

## Login screen

A theme for SDDM that looks like the lock screen and follows it.

    koyuki login preview
    koyuki login on
    koyuki login off

`on` asks for sudo once. The theme goes to `/usr/share/sddm/themes/koyuki` and is chosen in
`/etc/sddm.conf.d/zz-koyuki.conf`; no other SDDM file is changed, so `off` brings the earlier
theme back. What it shows is in `/var/lib/koyuki`, which belongs to you and which the shell
keeps up to date. It is a still, unless moving is turned on under Settings, Lock screen.

## Terminal

While Koyuki runs, fish opens without a greeting, and `koyuki_fetch` shows a picture and the
computer in the colours of the shell. That needs `fastfetch`. While another shell runs, fish
greets as it did before.

    ln -s ~/.config/quickshell/koyuki/terminal/koyuki.fish ~/.config/fish/conf.d/

The picture is `terminal/art.txt`; any text will do.

## Bar popups

Click the visualizer for music, the clock for the calendar, and the right pill
for the system, volume, quick settings, notifications and power. Escape or a click outside
closes them. From a script or key bind:

    qs -c koyuki ipc call bar toggle quick

Names: `music`, `calendar`, `system`, `volume`, `quick`, `battery`, `notifications`, `power`, and the
quick settings pages `wifi`, `bluetooth`, `vpn`, `hotspot` and `sound`.

In the test window Lock covers only that window, and Sleep, Restart and Shut down do nothing. Wi-Fi,
Bluetooth, VPN, hotspot, volume and brightness are real.

The bar starts with processor, temperature and memory. Swap, storage, fan, graphics speed and
network speed can be added under Settings, Widgets. A click on any of them shows everything, and
the busiest programs.

Caffeine, in the quick settings, stops the computer from dimming, locking or sleeping by itself.
A cup in the bar shows that it is on. It ends when the shell restarts.

Night light needs `hyprsunset`.

Emoji names are from gemoji (MIT), © GitHub, Inc.

The look follows the "Green Hour" design.
