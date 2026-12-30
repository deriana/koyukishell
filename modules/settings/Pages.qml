pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.services

// What the settings window shows: pages of rows, each with a way to read and to
// change something. A row's kind says how it looks; see SettingRow.
Singleton {
    id: root

    // From config.json.
    function own(group: string, key: string): var {
        return {
            get: () => Config[group][key],
            set: v => {
                Config[group][key] = v;
                Config.saveSoon();
            },
            changed: () => Config[group][key] !== Config.defaults[group][key],
            reset: () => Config[group][key] = Config.defaults[group][key]
        };
    }

    // An option of Hyprland's, left as its config has it until it is changed here.
    function hypr(key: string, read = v => v, write = v => v): var {
        return {
            get: () => read(Desktop.option(key)),
            set: v => Desktop.set({ [key]: write(v) }),
            changed: () => Desktop.changed(key),
            keys: [key]
        };
    }

    function head(label: string): var {
        return { kind: "head", label: label };
    }
    function flip(label: string, source: var, more = {}): var {
        return Object.assign({ kind: "flip", label: label }, source, more);
    }
    function range(label: string, source: var, min: real, max: real, unit = "", step = 1, more = {}): var {
        return Object.assign({ kind: "range", label: label, min: min, max: max, unit: unit, step: step }, source, more);
    }
    // Options as [id, name], or a function that gives them.
    function pick(label: string, source: var, options: var, more = {}): var {
        return Object.assign({ kind: "pick", label: label, options: options }, source, more);
    }
    function wid(label: string, key: string, asKey = "", options = []): var {
        const look = asKey ? own("bar", asKey) : null;
        const on = own("bar", key);
        return Object.assign({ kind: "wid", label: label, look: look, options: options }, on, {
            changed: () => on.changed() || look !== null && look.changed(),
            reset: () => {
                on.reset();
                look?.reset();
            }
        });
    }
    function text(label: string, get: var): var {
        return { kind: "text", label: label, get: get };
    }
    function keys(label: string, ...caps): var {
        return { kind: "keys", label: label, caps: caps };
    }

    function percentOf(group: string, key: string): var {
        const it = own(group, key);
        return Object.assign({}, it, { get: () => Math.round(it.get() * 100), set: v => it.set(v / 100) });
    }

    // A page's rows that differ from what they were.
    function changedOn(page: var): bool {
        return page.rows.some(r => r.changed?.() ?? false);
    }
    function reset(page: var): void {
        const theirs = [];
        for (const row of page.rows) {
            if (!(row.changed?.() ?? false))
                continue;
            if (row.keys)
                theirs.push(...row.keys);
            row.reset?.();
        }
        Config.save();
        if (theirs.length > 0)
            Desktop.clear(theirs);
    }

    function duration(seconds: real): string {
        const days = Math.floor(seconds / 86400), hours = Math.floor(seconds / 3600) % 24, minutes = Math.floor(seconds / 60) % 60;
        return [days ? `${days} d` : "", hours ? `${hours} h` : "", days ? "" : `${minutes} min`].filter(t => t).join(" ");
    }

    readonly property var layouts: ({
            us: { "input.kb_layout": "us", "input.kb_variant": "" },
            dvorak: { "input.kb_layout": "us", "input.kb_variant": "dvorak" },
            id: { "input.kb_layout": "id", "input.kb_variant": "" },
            jp: { "input.kb_layout": "jp", "input.kb_variant": "" }
        })
    readonly property list<var> marks: [["numbers", "Numbers"], ["kanji", "Kanji"], ["dots", "Dots"]]

    readonly property list<var> all: [
        {
            name: "Profile", icon: "person", rows: [
                { kind: "part", part: "profile", label: "Picture, banner and name", words: "photo avatar face user account foto profil", changed: () => Config.profile.name !== "" || Config.profile.banner !== "wallpaper", reset: () => Object.assign(Config.profile, { name: "", banner: "wallpaper" }) },
                flip("Show in quick settings", own("profile", "card")),
                { kind: "note", label: "The picture is also on the login screen, in new terminals, and wherever else ~/.face is used." }
            ]
        },
        {
            name: "Display", icon: "display", rows: [
                { kind: "part", part: "screens", label: "Screen scale", words: "resolution refresh rate hz monitor second dual external extend mirror arrange rotate hdmi layar", changed: () => Object.keys(Config.display.screens).length > 0, reset: () => Desktop.resetScreens() },
                Object.assign(pick("Size of bar and panels", own("theme", "scale"), [[0.9, "90%"], [1, "100%"], [1.1, "110%"], [1.25, "125%"]]), { kind: "drop", own: { min: 70, max: 160, get: () => Math.round(Config.theme.scale * 100), set: v => own("theme", "scale").set(v / 100) } }),
                head("Light"),
                range("Brightness", { get: () => Brightness.percent, set: v => Brightness.set(v) }, 10, 100, "%", 1, { needs: () => Brightness.available }),
                flip("Night light", { get: () => NightLight.on, set: () => NightLight.toggle() }, { needs: () => NightLight.installed }),
                range("Warmth", Object.assign(own("display", "nightTemperature"), { get: () => Math.round((6000 - Config.display.nightTemperature) / 35), set: v => {
                        Config.display.nightTemperature = 6000 - v * 35;
                        Config.saveSoon();
                    } }), 10, 100, "%"),
                pick("Turns on", own("display", "nightAuto"), [[false, "By hand"], [true, "18:00 to 06:00"]], { needs: () => NightLight.installed })
            ]
        },
        {
            name: "Appearance", icon: "palette", rows: [
                { kind: "part", part: "picture", label: "Wallpaper" },
                flip("Dark mode", own("theme", "dark")),
                { kind: "part", part: "colours", label: "Colours", words: "palette accent theme", changed: () => Config.theme.palette !== Config.defaults.theme.palette, reset: () => Config.theme.palette = Config.defaults.theme.palette },
                flip("Colour other apps", own("theme", "apps"), { when: () => AppColours.own, words: "terminal gtk qt btop zed spotify" }),
                head("Moving wallpapers"),
                flip("Let them move", own("theme", "motion"), { words: "video gif live gerak animated" }),
                flip("On battery too", own("theme", "motionOnBattery"), { when: () => UPower.displayDevice?.isLaptopBattery ?? false, needs: () => Config.theme.motion }),
                head("Shape"),
                range("Roundness", percentOf("theme", "rounding"), 0, 100, "%", 5),
                flip("Window shadows", hypr("decoration.shadow.enabled")),
                { kind: "drop", label: "Font", get: () => Config.theme.font, set: v => own("theme", "font").set(v), changed: own("theme", "font").changed, reset: own("theme", "font").reset, options: () => SystemInfo.fonts.map(f => [f, f.replace(" Nerd Font", "")]) },
                head("Glass"),
                range("Opacity of panels", percentOf("theme", "opacity"), 80, 100, "%"),
                flip("Blur behind panels", own("theme", "blur"), { needs: () => Config.theme.opacity < 1 }),
                range("Opacity of windows", percentOf("hyprland", "opacity"), 60, 100, "%", 1, { when: () => AppColours.own, words: "transparent firefox apps" }),
                flip("Blur behind windows", own("hyprland", "blur"), { words: "terminal firefox apps" }),
                range("Blur strength", own("theme", "blurBy"), 4, 32, " px", 1, { needs: () => Theme.frosted || Config.hyprland.blur }),
                { kind: "note", label: "Terminals have an opacity of their own, in their settings." }
            ]
        },
        {
            name: "Windows", icon: "tiles", rows: [
                { kind: "part", part: "tiles", label: "Preview" },
                pick("New windows", own("hyprland", "floating"), [[false, "Tiling"], [true, "Floating"]], { words: "mode kde plasma windows mengambang" }),
                pick("Layout", hypr("general.layout"), [["dwindle", "Dwindle"], ["master", "Master"], ["scrolling", "Scrolling"]], { words: "tiling niri columns", needs: () => !Config.hyprland.floating }),
                flip("Resize at the edges", hypr("general.resize_on_border"), { words: "mouse drag border" }),
                range("Gap between windows", hypr("general.gaps_in"), 0, 20, " px"),
                range("Gap to screen edge", hypr("general.gaps_out"), 0, 40, " px"),
                range("Border", hypr("general.border_size"), 0, 6, " px"),
                pick("Border colour", own("hyprland", "gradient"), [[true, "Gradient"], [false, "One colour"]], { words: "gradasi" }),
                head("Focus"),
                flip("Focus follows pointer", hypr("input.follow_mouse", v => v > 0, v => v ? 1 : 0)),
                flip("Dim inactive windows", hypr("decoration.dim_inactive")),
                range("Dim strength", hypr("decoration.dim_strength", v => Math.round((v ?? 0) * 100), v => v / 100), 10, 60, "%", 5, { needs: () => Desktop.option("decoration.dim_inactive") }),
                head("Motion"),
                flip("Animations", hypr("animations.enabled")),
                pick("Speed", own("hyprland", "pace"), [["slow", "Slow"], ["normal", "Normal"], ["fast", "Fast"]], { needs: () => Desktop.option("animations.enabled") })
            ]
        },
        {
            name: "Workspaces", icon: "grid", rows: [
                range("How many", own("workspaces", "count"), 1, 10),
                { kind: "note", label: "More appear when they are used." },
                pick("Shown as", own("workspaces", "marks"), marks),
                flip("Show empty workspaces", own("workspaces", "showEmpty")),
                flip("List open apps on hover", own("workspaces", "peek"))
            ]
        },
        {
            name: "Bar", icon: "panel", rows: [
                pick("Position", own("bar", "position"), [["top", "Top"], ["bottom", "Bottom"], ["left", "Left"], ["right", "Right"]]),
                pick("Style", own("bar", "style"), [["pills", "Pills"], ["full", "Full width"]]),
                { kind: "button", label: "What it shows", shown: () => "Open Widgets", act: () => Settings.show("Widgets") }
            ]
        },
        {
            name: "Widgets", icon: "widgets", rows: [
                head("Start"),
                wid("App launcher", "launcher", "launcherAs", [["logo", "Logo"], ["grid", "Grid"]]),
                Object.assign(wid("Workspaces", "workspaces"), { look: own("workspaces", "marks"), options: marks }),
                head("Middle"),
                wid("Visualizer", "visualizer", "visualizerAs", [["bars", "Bars"], ["thin", "Thin"], ["dots", "Dots"]]),
                Object.assign(wid("Song", "song", "songAs", [["title", "Title"], ["both", "With artist"]]), { words: "music lagu judul playing" }),
                wid("Clock", "clockOn", "clock", [["24h", "24 h"], ["12h", "12 h"], ["seconds", "Seconds"]]),
                wid("Date", "dateOn", "date", [["day", "Day"], ["short", "Short"], ["long", "Long"]]),
                head("End"),
                wid("Processor", "cpu", "cpuAs", [["percent", "Percent"], ["meter", "Meter"], ["speed", "GHz"]]),
                Object.assign(wid("Temperature", "temperature", "temperatureAs", [["degrees", "Degrees"], ["meter", "Meter"]]), { words: "heat suhu" }),
                wid("Memory", "memory", "memoryAs", [["percent", "Percent"], ["meter", "Meter"], ["gb", "GB"]]),
                wid("Swap", "swap"),
                wid("Storage", "storage", "storageAs", [["percent", "Percent"], ["free", "Free GB"]]),
                Object.assign(wid("Fan", "fan"), { words: "kipas" }),
                wid("Graphics speed", "graphics"),
                wid("Network speed", "network"),
                Object.assign(wid("Background apps", "tray", "trayAs", [["button", "One button"], ["icons", "Icons"]]), { words: "tray discord steam latar" }),
                wid("Volume", "volume", "volumeAs", [["both", "Both"], ["icon", "Icon"], ["number", "Number"]]),
                wid("Microphone", "mic"),
                wid("Chat", "chat"),
                wid("Wi-Fi", "wifi", "wifiAs", [["icon", "Icon"], ["name", "Name"]]),
                wid("Bluetooth", "bluetooth", "bluetoothAs", [["icon", "Icon"], ["name", "Name"]]),
                wid("Battery", "battery", "batteryAs", [["percent", "Percent"], ["icon", "Icon"], ["time", "Time left"]]),
                wid("Notifications", "bell", "bellAs", [["dot", "Dot"], ["count", "Count"]]),
                {
                    kind: "wid", label: "Reminders", look: null, options: [], words: "pengingat todo pomodoro focus water plugin",
                    get: () => Plugins.isOn("reminders"),
                    set: v => Plugins.set("reminders", v),
                    changed: () => !Plugins.isOn("reminders"),
                    reset: () => Plugins.set("reminders", true)
                },
                wid("Power button", "power"),
                head("Weather"),
                { kind: "part", part: "weather", label: "Weather", words: "cuaca city kota temperature forecast rain" },
                { kind: "note", label: "It shows in the calendar. Open-Meteo is asked for it and gets the place, GeoJS finds that by your connection.", when: () => !Weather.set },
                pick("Degrees", own("weather", "unit"), [["c", "Celsius"], ["f", "Fahrenheit"]], { when: () => Weather.set }),
                flip("On the lock screen", own("weather", "lock"), { when: () => Weather.set, words: "weather cuaca" }),
                flip("In the bar", own("bar", "weather"), { when: () => Weather.set, words: "weather cuaca" }),
                head("Calendar"),
                Object.assign({ kind: "drop", label: "Public holidays", words: "libur tanggal merah cuti kalender country" }, own("calendar", "holidays"), { options: () => {
                        Holidays.listCountries();
                        return [["auto", Holidays.here ? `By time zone (${Holidays.nameOf(Holidays.here)})` : "By time zone"], ["none", "None"], ...Holidays.countries.map(c => [c.countryCode, c.name])];
                    } }),
                { kind: "note", label: "From Nager.Date, and for Indonesia Google's calendar too. They only get the country and the year." }
            ]
        },
        {
            name: "Plugins", icon: "plugin", rows: [
                { kind: "part", part: "plugins", label: "Plugins", words: "reminders reminder pomodoro focus todo water sound pengingat suara extension" },
                { kind: "note", label: "Your own go in ~/.config/koyuki/plugins. They can do whatever a program can, so only turn on those you trust." }
            ]
        },
        {
            name: "Home screen", icon: "clock", rows: [
                flip("Clock on the wallpaper", own("home", "clock"), { words: "widget jam desktop" }),
                flip("Hide behind windows", own("home", "alone"), { needs: () => Config.home.clock, words: "empty kosong sembunyi" }),
                pick("Place", own("home", "place"), [["top-left", "Top left"], ["top-right", "Top right"], ["center", "Middle"], ["bottom-left", "Bottom left"], ["bottom-right", "Bottom right"]], { needs: () => Config.home.clock, words: "position posisi kiri kanan tengah" }),
                pick("Size", own("home", "size"), [["small", "Small"], ["medium", "Medium"], ["large", "Large"]], { needs: () => Config.home.clock }),
                flip("Date", own("home", "date"), { needs: () => Config.home.clock }),
                flip("Weather", own("home", "weather"), { needs: () => Config.home.clock, words: "cuaca" }),
                flip("Days off", own("home", "holidays"), { needs: () => Config.home.clock, words: "libur holiday" }),
                { kind: "note", label: "A day off shows in the week before it. The weather and the country are set under Widgets." }
            ]
        },
        {
            name: "Lock screen", icon: "lock", rows: [
                { kind: "part", part: "lock", label: "Lock now" },
                pick("Position", own("lock", "place"), [["center", "Middle"], ["left", "Left"]], { words: "center tengah kiri" }),
                pick("Clock size", own("lock", "size"), [["small", "Small"], ["medium", "Medium"], ["large", "Large"]]),
                flip("Date", own("lock", "date")),
                flip("Blur the wallpaper", own("lock", "blur")),
                pick("Notifications", own("lock", "notes"), [["count", "How many"], ["text", "Show text"], ["off", "Off"]], { words: "messages privacy notifikasi" }),
                flip("Music", own("lock", "music"), { words: "song player media lagu" }),
                flip("Lyrics", own("lock", "lyrics"), { words: "lirik", needs: () => Config.lock.music && Config.sound.lyrics }),
                { kind: "note", label: "Turn the lyrics on in Sound first.", when: () => Config.lock.music && !Config.sound.lyrics },
                head("Locking"),
                pick("Lock after", own("idle", "lockAfter"), [[5, "5 min"], [10, "10 min"], [30, "30 min"], [0, "Never"]]),
                pick("Then turn the screen off", own("idle", "screenOff"), [[30, "30 s"], [60, "1 min"], [300, "5 min"], [0, "Never"]]),
                flip("Lock when going to sleep", own("idle", "lockOnSleep")),
                head("Login screen"),
                { kind: "note", label: "The one before the desktop can look like this too. In a terminal: koyuki login on", when: () => !Login.installed },
                { kind: "note", label: "It follows the lock screen.", when: () => Login.installed },
                flip("Play a moving wallpaper there", own("theme", "motionAtLogin"), { when: () => Login.installed, words: "sddm video" })
            ]
        },
        {
            name: "Notifications", icon: "bell", rows: [
                flip("Quiet mode", own("notifications", "quiet")),
                flip("Show message text", own("notifications", "bodies")),
                flip("Play a sound", own("notifications", "chime")),
                flip("Say when a device is plugged in", own("notifications", "devices")),
                head("Pop-ups"),
                pick("Position", own("notifications", "position"), [["top-right", "Top right"], ["top", "Top"], ["bottom-right", "Bottom right"]]),
                pick("Stay for", own("notifications", "stay"), [[3, "3 s"], [5, "5 s"], [10, "10 s"]]),
                { kind: "button", label: "Try it", shown: () => "Send a test", act: () => Notifications.test(), needs: () => !Config.notifications.quiet },
                head("Apps"),
                { kind: "part", part: "noteApps", label: "Apps that pop up", words: "mute" }
            ]
        },
        {
            name: "Sound", icon: "speaker", rows: [
                { kind: "part", part: "sound", label: "Output, input and apps", words: "volume microphone speaker headphones" },
                head("Keys and scrolling"),
                pick("One step", own("sound", "step"), [[2, "2%"], [5, "5%"], [10, "10%"]]),
                head("Music"),
                flip("Record beside the player", own("sound", "record"), { words: "vinyl cover visualizer piringan" }),
                flip("Lyrics beside the player", own("sound", "lyrics"), { words: "lirik lrclib song words" })
            ]
        },
        {
            name: "Network", icon: "wifi", rows: [
                flip("Airplane mode", { get: () => Connectivity.airplane, set: v => Connectivity.setAirplane(v) }),
                flip("Wi-Fi", { get: () => Connectivity.wifiOn, set: v => Connectivity.setWifi(v) }),
                { kind: "part", part: "wifi", label: "Networks", words: "password connect" },
                head("VPN"),
                { kind: "part", part: "vpn", label: "VPN", words: "netbird openvpn wireguard" },
                head("Hotspot"),
                { kind: "part", part: "hotspot", label: "Hotspot", words: "share" }
            ]
        },
        {
            name: "Bluetooth", icon: "bluetooth", rows: [
                flip("Bluetooth", { get: () => Connectivity.bluetoothOn, set: v => Connectivity.setBluetooth(v) }, { needs: () => Connectivity.adapter !== null }),
                { kind: "part", part: "bluetooth", label: "Devices", words: "pair visible" }
            ]
        },
        {
            name: "Input", icon: "keyboard", rows: [
                head("Keyboard"),
                pick("Layout", {
                    get: () => Object.keys(layouts).find(k => Object.entries(layouts[k]).every(([key, v]) => Desktop.option(key) === v)) ?? "",
                    set: v => Desktop.set(layouts[v]),
                    changed: () => Desktop.changed("input.kb_layout"),
                    keys: ["input.kb_layout", "input.kb_variant"]
                }, [["us", "US"], ["dvorak", "Dvorak"], ["id", "ID"], ["jp", "JP"]]),
                pick("Caps Lock acts as", hypr("input.kb_options"), [["", "Caps"], ["caps:escape", "Escape"], ["ctrl:nocaps", "Ctrl"]]),
                range("Key repeat", hypr("input.repeat_rate"), 10, 60, " /s"),
                range("Repeat delay", hypr("input.repeat_delay"), 150, 800, " ms", 50),
                head("Pointer"),
                range("Speed", hypr("input.sensitivity", v => Math.round((v ?? 0) * 50 + 50), v => (v - 50) / 50), 0, 100, "%"),
                flip("Acceleration", hypr("input.accel_profile", v => v !== "flat", v => v ? "adaptive" : "flat")),
                head("Touchpad"),
                range("Scrolling speed", hypr("input.touchpad.scroll_factor", v => Math.round((v ?? 1) * 100), v => v / 100), 10, 200, "%", 5),
                flip("Natural scrolling", hypr("input.touchpad.natural_scroll")),
                flip("Tap to click", hypr("input.touchpad.tap_to_click")),
                flip("Ignore touchpad while typing", hypr("input.touchpad.disable_while_typing"))
            ]
        },
        {
            name: "Shortcuts", icon: "command", rows: [
                { kind: "note", label: "On the real desktop. The test window has ALT instead of Super." },
                head("Shell"),
                keys("App launcher", "Super"),
                keys("Notifications", "Super", "N"),
                keys("Quick settings", "Super", "K"),
                keys("Reminders", "Super", "A"),
                keys("Settings", "Super", "I"),
                keys("Clipboard", "Super", "V"),
                keys("Emoji", "Super", "."),
                keys("Wallpaper", "Super", "Shift", "W"),
                keys("Screenshot", "Print"),
                keys("Record the screen", "Ctrl", "Alt", "R"),
                keys("Pick a colour", "Super", "Shift", "C"),
                keys("Lock screen", "Super", "L"),
                keys("Power menu", "Ctrl", "Alt", "Delete"),
                keys("Restart the shell", "Ctrl", "Super", "Alt", "R"),
                ...(AppColours.own ? [] : [keys("Shell from before", "Ctrl", "Super", "Shift", "R")]),
                head("Apps"),
                keys("Terminal", "Super", "T"),
                keys("Browser", "Super", "W"),
                keys("Files", "Super", "E"),
                keys("Editor", "Super", "C"),
                head("Windows"),
                keys("Close window", "Super", "Q"),
                keys("Full screen", "Super", "F"),
                keys("Float window", "Super", "Alt", "Space"),
                keys("Move focus", "Super", "Arrows"),
                keys("Move window", "Super", "Shift", "Arrows"),
                keys("Switch windows", "Alt", "Tab"),
                head("Workspaces"),
                keys("Go to workspace", "Super", "1-0"),
                keys("Move window there", "Super", "Alt", "1-0"),
                keys("See all workspaces", "Super", "Tab"),
                head("Touchpad"),
                keys("See all workspaces", "4 fingers up"),
                keys("Leave them, or lock", "4 fingers down"),
                keys("Next workspace", "4 fingers sideways"),
                keys("Move window that way", "3 fingers any way")
            ]
        },
        {
            name: "Apps", icon: "package", rows: [
                head("Opens by default"),
                { kind: "drop", label: "Browser", get: () => Defaults.now("browser"), set: v => Defaults.set("browser", v), options: () => Defaults.options("browser").map(o => [o.id, o.name]) },
                { kind: "drop", label: "Files", get: () => Defaults.now("files"), set: v => Defaults.set("files", v), options: () => Defaults.options("files").map(o => [o.id, o.name]) },
                { kind: "drop", label: "Text", get: () => Defaults.now("editor"), set: v => Defaults.set("editor", v), options: () => Defaults.options("editor").map(o => [o.id, o.name]) },
                { kind: "drop", label: "Video", get: () => Defaults.now("video"), set: v => Defaults.set("video", v), options: () => Defaults.options("video").map(o => [o.id, o.name]) },
                { kind: "drop", label: "Pictures", get: () => Defaults.now("pictures"), set: v => Defaults.set("pictures", v), options: () => Defaults.options("pictures").map(o => [o.id, o.name]) },
                { kind: "note", label: "For links and files, in every app. Super + W, E and C keep opening what the Hyprland config says." },
                head("Terminal"),
                pick("For Super + T and terminal apps", own("apps", "terminal"), () => Defaults.terminals.map(t => [t, t])),
                head("After a login"),
                { kind: "part", part: "loginApps", label: "Open after a login", words: "autostart startup mulai otomatis" },
                { kind: "note", label: "These open once Koyuki is the desktop for good.", when: () => !AppColours.own }
            ]
        },
        {
            name: "Power", icon: "battery", rows: [
                { kind: "meter", label: "Battery", get: () => Battery.percent / 100, shown: () => `${Battery.percent}%`, when: () => Battery.present },
                text("Time left", () => !Battery.draining ? (Battery.device?.timeToFull > 0 ? `${duration(Battery.device.timeToFull)} until full` : "Plugged in") : Battery.device.timeToEmpty > 0 ? `About ${duration(Battery.device.timeToEmpty)}` : "Not known yet"),
                pick("Profile", { get: () => PowerProfiles.profile, set: v => PowerProfiles.profile = v }, () => [[PowerProfile.PowerSaver, "Saver"], [PowerProfile.Balanced, "Balanced"], [PowerProfile.Performance, "Performance"]].filter(p => p[0] !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)),
                head("When nobody is there"),
                flip("Caffeine", { get: () => Idle.awake, set: v => Idle.awake = v }, { words: "stay awake keep on" }),
                flip("Dim the screen first", own("idle", "dim")),
                pick("Sleep after", own("idle", "sleepAfter"), [[15, "15 min"], [30, "30 min"], [60, "1 h"], [0, "Never"]]),
                pick("Closing the lid", own("idle", "lid"), [["sleep", "Sleep"], ["lock", "Lock"], ["nothing", "Nothing"]]),
                head("Battery"),
                Object.assign(flip("Stop charging early", { get: () => Battery.limited, set: v => Battery.setLimited(v) }), { when: () => Battery.limitable, detail: () => `At ${Battery.limit}%` }),
                range("Low battery warning", own("battery", "low"), 5, 30, "%", 5)
            ]
        },
        {
            name: "About", icon: "info", rows: [
                { kind: "part", part: "me", label: "This computer" },
                text("System", () => SystemInfo.facts.system ?? ""),
                text("Kernel", () => SystemInfo.facts.kernel ?? ""),
                text("Desktop", () => SystemInfo.facts.desktop ?? ""),
                text("Koyuki Shell", () => SystemInfo.facts.version ?? ""),
                text("Command line", () => SystemInfo.facts.shell ?? ""),
                text("Up for", () => duration(Number(SystemInfo.facts.up ?? 0))),
                head("Hardware"),
                text("Processor", () => SystemInfo.facts.chip ?? ""),
                { kind: "meter", label: "Storage", get: () => {
                        const [used, size] = (SystemInfo.facts.disk ?? "0 1").split(/\s+/).map(Number);
                        return used / size;
                    }, shown: () => (SystemInfo.facts.disk ?? "").split(/\s+/).map(b => Math.round(Number(b) / 1e9)).join(" / ") + " GB" },
                { kind: "meter", label: "Memory", get: () => SystemUsage.memory, shown: () => `${SystemUsage.usedGb.toFixed(1)} / ${SystemUsage.totalGb.toFixed(1)} GB` },
                { kind: "button", label: "Updates", shown: () => SystemInfo.checking ? "Checking…" : SystemInfo.updates || "Check for updates", act: () => SystemInfo.checkUpdates(), needs: () => !SystemInfo.checking },
                head("Your settings"),
                { kind: "button", label: "Keep a copy in Documents", shown: () => "Save a copy", act: () => Backup.save(), needs: () => !Backup.busy, words: "backup export cadangan ekspor" },
                { kind: "drop", label: "Bring back a copy", none: "Choose", get: () => "", set: v => Backup.restore(v), options: () => Backup.copies.map(c => [c.path, c.name]), when: () => Backup.copies.length > 0, words: "restore import impor" },
                { kind: "note", label: "", says: () => Backup.said, when: () => Backup.said !== "" }
            ]
        }
    ]
}
