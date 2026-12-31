<img src="assets/logo/koyuki.svg" width="96" alt="">

# Koyuki Shell

A desktop for Hyprland, made with Quickshell: bar, launcher, notifications, lock screen, login
screen and settings, in colours taken from the wallpaper.

![The desktop](docs/desktop.webp)

| | |
| --- | --- |
| ![Home screen](docs/home.webp) Home screen | ![Launcher](docs/launcher.webp) Launcher |
| ![Quick settings](docs/quick-settings.webp) Quick settings | ![Calendar](docs/calendar.webp) Calendar, with holidays and weather |
| ![Wallpaper](docs/wallpaper.webp) Wallpapers, still or moving | ![Workspaces](docs/workspaces.webp) All workspaces |
| ![Settings](docs/settings.webp) Settings, here with two screens | ![Lock screen](docs/lock.webp) Lock screen |
| ![Music](docs/music.webp) Music, with lyrics | |

## What is in it

- **Bar** with workspaces, a visualizer, clock and calendar, processor, temperature, memory,
  volume, network and battery, each with a popup
- **Launcher** for apps and the shell's own tools, **clipboard** history, **emoji**, colour picker
- **Wallpapers**: pictures, videos and GIFs, apart for desktop and lock screen. Search
  [Wallhaven](https://wallhaven.cc), or look around in what is popular, new or random
- **Colours** from the wallpaper, or one of four palettes, dark or light, also for terminals, GTK,
  Qt, btop, Zed and Spotify
- **Screenshots** and screen recording, of the screen, a window or an area
- **Wi-Fi, Bluetooth, VPN, hotspot**, sound, night light and power modes
- **Music** with the cover as a turning record, timed lyrics, and the volume of the app
- **Lock screen** with password or fingerprint, the weather, what came in, the song that plays and its
  lyrics, and a **login screen** that follows it
- **Background apps** such as Discord or Steam behind one button in the bar. A click opens the app,
  the arrow its menu
- **Home screen** with the time, the weather and the next day off on the wallpaper, out of the way
  while windows are open
- **Public holidays** in the calendar, by your time zone or for a country you pick, from
  [Nager.Date](https://date.nager.at). Click a date for more about it
- **Weather** in the calendar, the bar, the home and the lock screen, from [Open-Meteo](https://open-meteo.com), for where your connection
  is ([GeoJS](https://www.geojs.io)) or a city you set under Settings, Widgets
- **Devices**: a word when a charger, headphones, Bluetooth or a USB device comes or goes
- **More than one screen**: a map to arrange them, a main one, mirroring, and [workspaces that go to
  either](#more-than-one-screen)
- **Settings** in a window, so there is no need to edit files

## Install

It needs Hyprland 0.57 or later, which reads Lua, and Quickshell.

    git clone https://github.com/deriana/koyukishell.git ~/.config/quickshell/koyuki
    ln -s ~/.config/quickshell/koyuki/bin/koyuki ~/.local/bin/koyuki
    koyuki needs        # lists what is not installed yet

Look first, without changing anything. Either in a window, see [Test window](#test-window), or on
the running desktop:

    koyuki on           # until "koyuki off" or the next login
    koyuki off

Then for good:

    koyuki install      # its own Hyprland config, and it starts at login
    koyuki uninstall    # the config from before again

`install` keeps `~/.config/hypr` as `~/.config/hypr.before-koyuki`. Only the keyboard layout is
taken over from it, so look there for other things of your own, such as start-up programs.

### Your own changes

These two files are yours, and an update of the shell leaves them alone:

| File | |
| --- | --- |
| `~/.config/koyuki/settings.lua` | apps, keyboard, gaps, see `hypr/settings.lua` for all of it |
| `~/.config/koyuki/hyprland.lua` | any Hyprland config, loaded last |

### When something breaks

- A mistake in your files is shown on the screen, and the rest works on.
- If the shell does not start, a terminal opens that says why and what to do.
- If its Hyprland config is broken, `SUPER+T` still opens a terminal, `SUPER+Q` closes a window and
  `SUPER+SHIFT+E` logs out.
- `CTRL+SUPER+ALT+R` starts the shell again. A locked screen stays locked.

After `install`, changes to the shell's files count from the next restart. That way an update, or
work on them, does not disturb the desktop.

## Keys

| Keys | |
| --- | --- |
| `SUPER` alone | launcher |
| `SUPER+T`, `W`, `E`, `C` | terminal, browser, files, editor |
| `SUPER+Q`, `F`, `P` | close, full screen, pin |
| `SUPER+ALT+Space` | float |
| `SUPER+arrows`, with `SHIFT` | go to a window, move it |
| `SUPER+1..0` | workspace; with `SHIFT` send a window there, with `ALT` go along |
| `SUPER+M`, `D`, `CTRL+SHIFT+Escape` | music, chat, btop over the rest |
| `SUPER+TAB`, four fingers up | all workspaces |
| `ALT+TAB` | switch windows |
| `SUPER+N`, `SUPER+K`, `SUPER+A` | notifications, quick settings, reminders |
| `SUPER+V`, `SUPER+.` | clipboard, emoji |
| `Print`, `SUPER+SHIFT+S` | screenshot |
| `CTRL+ALT+R`, `SUPER+SHIFT+C` | record, pick a colour |
| `SUPER+I`, `SUPER+SHIFT+W` | settings, wallpapers |
| `SUPER+L`, `CTRL+ALT+Delete` | lock, power menu |
| right click on the wallpaper | menu with apps, wallpaper, settings |
| four fingers sideways | next workspace |
| three fingers any way | move the window that way |
| four fingers down | leave all workspaces, or lock |

The rest is in `hypr/keys.lua` and under Settings, Shortcuts. With `koyuki on`, keys for windows,
workspaces and apps stay as your own config has them. Closing the lid sleeps, as logind does it,
and the screen is locked first.

## Settings

`SUPER+I`, the button beside the brightness slider, or "settings" in the launcher. They live in
`config.json`, which also reloads when it is edited by hand.

`config.json` is not in git. Settings, About keeps a copy of it, and of what is yours in
`~/.config/koyuki`, in Documents and brings one back. So do `koyuki backup` and `koyuki restore
file`. Pictures are not in the copy. Settings, Apps chooses what opens after a login.

Keyboard, touchpad and window options show what the Hyprland config says. Only what is changed
here goes over it, and Reset gives it back. Screens are the exception: on the real desktop they
start at a scale of 100%. A new screen scale goes back by itself after 12
seconds unless it is kept. The settings window comes along to other workspaces; `SUPER+P` lets go of
it. From a script: `qs -c koyuki ipc call settings open Bar`.

### More than one screen

![Two screens in the settings](docs/settings.webp)

With a second screen connected, Settings, Display has:

| | |
| --- | --- |
| Extend, Mirror, Only one | how the screens are used. Mirror shows the picture of the one with the most pixels, or of the one you choose |
| The map | drag the screens to where they stand on your desk, then press Apply |
| Main screen | new windows open there, dialogs stay with their app. Without one, they open on the screen in use |
| For each screen | scale, resolution, refresh rate and turn |

Changes to the screens go back by themselves after 12 seconds unless they are kept. They are remembered
for that screen, whichever socket it is in.

**Workspaces** are not tied to a screen. There is one row of them, and each screen shows one. What you
do counts for the screen in use, which is the one with the pointer.

| You ask for a workspace that | What happens |
| --- | --- |
| no screen shows | it comes to the screen in use, and the other one stays as it is |
| the other screen shows, with windows | the two screens swap. The number that was here before swaps them back |
| the other screen shows, empty | it comes here, and the other screen gets another empty one |

In the bar, a workspace with an outline, a small screen and a number is the one that screen shows. The
numbers are those of the map.

| Keys | |
| --- | --- |
| `SUPER+1..0` | bring a workspace to the screen in use |
| four fingers sideways, `SUPER+Page Up` and `Page Down` | the next one, past what the other screen shows |
| `SUPER+SHIFT+arrows` | move a window, also over the edge to the next screen |

Closing the laptop while another screen is on turns only the laptop's screen off. If the last screen
that is on is unplugged, the laptop's comes back, and the windows with it.

### Tiling or floating

Windows open side by side. Settings, Windows has three ways to do that (Dwindle, Master and
Scrolling), or lets them open floating instead, over each other. `SUPER+ALT+Space`
floats a single one. Drag any edge or corner to size a window; `SUPER` with the left button moves
it from anywhere, with the right one sizes it.

### See-through windows

Settings, Appearance, Glass sets how see-through windows are and whether what is behind them is
blurred. Terminals keep the opacity from their own settings, so that their text stays sharp. With
a screen scale below 100%, foot is only blurred in part.

## Home screen

The clock on the wallpaper can sit in a corner or in the middle, and shows the date, the weather and,
in the week before it, the next day off. It hides while windows are open, unless that is turned off
under Settings, Home screen.

## Holidays and weather

| What | Asked from | Gets |
| --- | --- | --- |
| Public holidays | [Nager.Date](https://date.nager.at), when the calendar or the clock on the wallpaper needs them | country and year |
| Days off around them, only for Indonesia | Google's public holiday calendar | nothing |
| Weather | [Open-Meteo](https://open-meteo.com), every half hour | the place, to about a kilometre |
| The place, unless you set one | [GeoJS](https://www.geojs.io), every six hours | your internet address |

The country comes from the time zone. Both, and the degrees, are under Settings, Widgets. To have
no weather at all, press Change and leave the city empty; holidays can be set to None.

## Colours for other apps

After `koyuki install`, other programs follow the wallpaper too. Settings, Appearance turns it off.

| Program | |
| --- | --- |
| Terminals | by themselves; fish needs the link under [Terminal](#terminal) |
| GTK, Qt with `qtengine` | by themselves; the file from before is kept as `.before-koyuki` |
| GTK 4 while it is open | by itself, if there is a C compiler: a small module is built from `colours/gtk-live.c` |
| btop | choose the theme `koyuki` |
| Zed | choose the theme `Koyuki` |
| Firefox | `koyuki firefox on`, then open it again; `koyuki firefox off` undoes it |
| Spotify | `spicetify config current_theme koyuki color_scheme koyuki && spicetify apply` |

Firefox gets its window, menus, new tab and settings in the shell's colours, and websites stay as they
are. It reads colours only when it starts, so after a new wallpaper it follows from the next start. The
style is a folder `chrome/koyuki` in its profile, with one line each in `userChrome.css`,
`userContent.css` and `user.js`; what those had before stays.

## Profile

Quick settings start with a card: your picture, your name, how long the computer has been on, and a
banner. A click on it opens Settings, Profile, where all of them can be changed. The banner is the
wallpaper, a picture or GIF of your own, or none. The picture is `~/.face`, which the login screen
and new terminals show too; the one before is kept, so it can be brought back. Choosing a file needs
`zenity`, and `imagemagick` cuts the picture to a square.

## Reminders

The alarm clock in the bar, or `SUPER+A`. Write what and when in one line, in English or Indonesian:

    call home 19:00             rapat besok 9:00
    tea in 10m                  angkat jemuran 2 jam lagi
    gym every mon, fri 6pm      obat tiap hari jam 7 malam
    drink water every 1h 08:00-21:00

Without a time it is only a to-do. "New reminder" has the same as a form: title, day, time, weekdays, how
often, and a sound of its own. A click on one there is opens it in that form.
When one is due, the notification can mark it done or ask again in ten minutes. What came due while
the computer was off is said at the next start.

Focus is a pomodoro timer, by itself or for one of the to-dos, with lengths and rounds to set. It
counts down in the bar. Settings, Plugins has the sounds, which can be files of your own, and whether
they also ring in quiet mode. "Remind me" there silences all of them and keeps the list and the timer;
Reminders under Settings, Widgets turns the whole thing off. Everything is in `~/.config/koyuki/reminders.json`. From a script:

    qs ipc -c koyuki call reminders add "tea in 10m"

## Plugins

Reminders is a plugin: a folder that can be turned off under Settings, Plugins, and that the rest of
the shell does without. Your own go in `~/.config/koyuki/plugins/name/`:

- `plugin.json`: `{ "name": "Hello", "about": "Says hello", "icon": "leaf" }`, with an icon from
  `components/Icon.qml`.
- `Main.qml`: a `QtObject` or `Scope` that lives as long as the plugin is on. It has a `property string
  folder`, and `barIcon`, `barText` and `barLit` for the bar.
- `Popup.qml`, if it opens something: a `BarPopup` with a `required property var plugin`, which is the
  object from `Main.qml`.
- `Options.qml`, if it has settings: shown under its name, with the same `plugin`.

They can import everything the shell has, such as `qs.config` and `qs.components`. One with a fault says
so in the settings and is left out. A plugin can do whatever a program can, so turn on only those you
trust.

## Wallpapers

`SUPER+SHIFT+W` opens the wallpapers. The compass beside the search shows Wallhaven without a
search. Put your own in the wallpaper folder, also an mp4, webm, mkv, mov or gif.

The picture in the middle fills the screen and lends the panel its colours, so it can be judged before
anything changes. Left and right, the wheel or two fingers leaf through them, up and down choose
between desktop, lock screen and both, `Enter` puts it up and `Escape` leaves things as they were.

A video has no sound, and rests
behind a full screen window, on that screen only, while locked, and while nobody is there. Needs
`qt6-multimedia`, and `ffmpeg` for the still that is shown when it cannot play.

## Login screen

A theme for SDDM with the picture and the colours of the lock screen, which it follows.

    koyuki login preview
    koyuki login on
    koyuki login off

`on` asks for sudo once. The theme goes to `/usr/share/sddm/themes/koyuki` and is chosen in
`/etc/sddm.conf.d/zz-koyuki.conf`; no other SDDM file is changed, so `off` brings the earlier
theme back. What it shows is in `/var/lib/koyuki`, which belongs to you and which the shell
keeps up to date. It is a still, unless moving is turned on under Settings, Lock screen.

## Terminal

While Koyuki runs, fish greets with your picture, `~/.face`, in kitty and Ghostty (needs
`imagemagick`), and elsewhere with one made of text in the colours of the shell. `koyuki_fetch` shows it
with the computer beside, which needs `fastfetch`. While another shell runs, fish greets as it did
before.

    ln -s ~/.config/quickshell/koyuki/terminal/koyuki.fish ~/.config/fish/conf.d/

The one made of text is `terminal/art.txt`; any text will do.

kitty is the terminal for `SUPER+T` if it is installed, or else foot; Settings, Apps has the others.
For the look of the shell in kitty, put this in `~/.config/kitty/kitty.conf`:

    include ../quickshell/koyuki/terminal/kitty.conf

## Bar popups

The button at the lower left of the music panel puts the cover beside it as a turning record, with
the volume of that app, shuffle and repeat. The one at the lower right shows the lyrics. Both are in
Settings, Sound too.
The lyrics come from [LRCLIB](https://lrclib.net), which is sent the title, artist and length of the song
while the lyrics are on screen. They are off until you turn them on.

Click the visualizer or the song for music, the clock for the calendar, and the right pill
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

## Test window

Try it without touching the running desktop:

    ~/.config/quickshell/koyuki/dev/nested.sh

Inside the test window the mod key is `ALT`: `ALT+T` terminal, `ALT+Q` close,
`ALT+1..0` workspaces, `ALT` alone or `ALT+SPACE` launcher, `ALT+V` clipboard, `ALT+W` wallpaper,
`ALT+Up`/`ALT+Down` volume (with `SHIFT` brightness), `ALT+U` mute, `ALT+S` screenshot, `ALT+L`
lock, `ALT+I` settings, `ALT+M` notifications (`SHIFT` sends a trial one), `SUPER+TAB` or `ALT+O`
all workspaces, `ALT+N` switch windows (`SHIFT` goes back), `ALT+G` float a window, `ALT+R` restart the shell. Saved
changes load by themselves, but a new file or type sometimes needs that restart.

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

## Logo

| | |
| --- | --- |
| <img src="assets/logo/koyuki.svg" width="64" alt="The logo"> | `assets/logo/koyuki.svg`, a rabbit with a prompt for a face, after the hairpin Koyuki wears |
| <img src="assets/logo/koyuki-mark.svg" width="64" alt="The mark"> | `assets/logo/koyuki-mark.svg`, the same in one colour |

The rabbit is also the launcher's button in the bar, in the colours of the bar. Settings, Widgets has a
grid instead. The pictures above were taken before it, and still show the snowflake it replaced.

Part of the **Koyuki Ecosystem** — all sharing the same rabbit family:

- **[Koyuki Shell](https://github.com/deriana/koyukishell)** — Hyprland desktop shell *(this repo)*
- **[KoyukiPlay](https://github.com/deriana/koyukiplay)** — native C++20 media playback & SIMD audio DSP engine
- **[KoyukiWatch](https://github.com/deriana/koyukiwatch)** — local & multi-source desktop media app
- **[KoyukiPet](https://github.com/deriana/koyukipet)** — Live2D AI desktop companion
- **[KoyukiStudy](https://github.com/deriana/koyukistudy-fe)** ([API](https://github.com/deriana/koyukistudy-be)) — offline-first JLPT Japanese study app with Live2D AI sensei & VOICEVOX

## Credits

Emoji names are from gemoji (MIT), © GitHub, Inc.

## License

[MIT](LICENSE). The wallpaper "Stairs" is not part of that: it was found on Wallhaven and belongs to
its artist.
