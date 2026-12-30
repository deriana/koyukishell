pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config

// Hyprland's own options, as far as they belong to this shell: colours, movement,
// and whatever was changed in the settings.
Singleton {
    id: root

    // Started by bin/koyuki, as the shell of the whole desktop.
    readonly property bool whole: Quickshell.env("KOYUKI_DESKTOP") === "1"
    readonly property list<string> known: ["general.layout", "general.gaps_in", "general.gaps_out", "general.border_size", "general.resize_on_border", "decoration.shadow.enabled", "decoration.dim_inactive", "decoration.dim_strength", "animations.enabled", "input.follow_mouse", "input.kb_layout", "input.kb_variant", "input.kb_options", "input.repeat_rate", "input.repeat_delay", "input.sensitivity", "input.accel_profile", "input.touchpad.natural_scroll", "input.touchpad.tap_to_click", "input.touchpad.disable_while_typing", "input.touchpad.scroll_factor"]
    property var live: ({}) // as Hyprland has them now
    property list<var> screens: [] // { name, about, mode, modes, scale }
    property var trial: null // a screen change to agree to: { name, before, left }

    // Only here so that the shell starts it.
    function begin(): void {
        apply();
        place();
    }

    function option(key: string): var {
        return Config.hyprland.options[key] ?? live[key];
    }

    function changed(key: string): bool {
        return Config.hyprland.options[key] !== undefined;
    }

    function set(values: var): void {
        Config.hyprland.options = Object.assign({}, Config.hyprland.options, values);
        Config.saveSoon();
        soon.restart();
    }

    // Back to what the Hyprland config says, which only reading it anew tells.
    function clear(keys: list<string>): void {
        const left = Object.assign({}, Config.hyprland.options);
        keys.forEach(k => delete left[k]);
        Config.hyprland.options = left;
        Config.save();
        reload();
    }

    function reload(): void {
        Quickshell.execDetached(["hyprctl", "reload", "config-only"]);
    }

    // Hyprland wants rgba(rrggbbaa).
    function hex(colour: color): string {
        const two = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return `rgba(${two(colour.r)}${two(colour.g)}${two(colour.b)}${two(colour.a)})`;
    }

    function lua(value: var): string {
        return typeof value === "string" ? JSON.stringify(value) : String(value);
    }

    function monitor(name: string, mode: string, scale: real): string {
        // Hyprland counts in steps of 1/120, and else only takes those that leave whole pixels.
        return `hl.config({ debug = { disable_scale_checks = true } }) hl.monitor({ output = ${lua(name)}, mode = ${lua(mode)}, position = "auto", scale = ${Math.round(scale * 120) / 120} })`;
    }

    // "anew" once Hyprland has read its config, which brought back the everyday keys.
    function apply(anew = false): void {
        const parts = [];
        if (anew && whole)
            parts.push(`if not koyuki_own then dofile(${lua(Quickshell.shellPath("hypr/desktop.lua"))}) end`);
        parts.push(`koyuki_pace = ${({ slow: 1.7, fast: 0.55 })[Config.hyprland.pace] ?? 1}`);
        parts.push(`dofile(${lua(Quickshell.shellPath("hypr/motion.lua"))})`);
        const edge = Config.hyprland.gradient ? `{ colors = { "${hex(Theme.homePalette.accent)}", "${hex(Theme.second)}" }, angle = 60 }` : `"${hex(Theme.homePalette.accent)}"`;
        parts.push(`hl.config({ general = { col = { active_border = ${edge}, inactive_border = "${hex(Theme.homePalette.edge)}" } }, decoration = { rounding = ${Math.round(22 * Config.theme.rounding)} } })`);
        parts.push(`koyuki_floating = ${Config.hyprland.floating}`);
        parts.push(`dofile(${lua(Quickshell.shellPath("hypr/floating.lua"))})`);
        const own = Object.entries(Config.hyprland.options).filter(([key]) => known.includes(key));
        if (own.length > 0) // together: a keyboard layout and its variant only make sense as a pair
            parts.push(`hl.config({ ${own.map(([key, value]) => `[${lua(key)}] = ${lua(value)}`).join(", ")} })`);
        // A window alone on a workspace may have a gap of its own.
        const gap = Config.hyprland.options["general.gaps_out"];
        if (gap !== undefined)
            ["w[tv1]s[false]", "f[1]s[false]"].forEach(w => parts.push(`hl.workspace_rule({ workspace = "${w}", gaps_out = ${gap} })`));
        if (whole) {
            parts.push(`hl.unbind("SUPER + T"); hl.bind("SUPER + T", hl.dsp.exec_cmd(${lua(Config.apps.terminal)}))`);
            for (const [name, s] of Object.entries(Config.display.screens))
                parts.push(monitor(name, s.mode, s.scale));
        }
        send.command = ["hyprctl", "eval", parts.join("\n")];
        send.running = true;
    }

    // Koyuki has a scale of its own, whatever the everyday config says. Screens that
    // have it already are left alone.
    function place(): void {
        if (!whole)
            return;
        readScreens.placing = true;
        readScreens.running = true;
    }
    function placeNow(): void {
        if (trial)
            return;
        const wrong = screens.filter(s => !Config.display.screens[s.name] && Math.abs(s.scale - Config.display.scale) > 0.01);
        if (wrong.length === 0)
            return;
        Quickshell.execDetached(["hyprctl", "eval", wrong.map(s => monitor(s.name, s.mode, Config.display.scale)).join("\n")]);
        look.restart();
    }

    // A screen change is undone by itself, in case nothing can be seen any more.
    function tryScreen(name: string, mode: string, scale: real): void {
        const now = screens.find(s => s.name === name);
        if (!now)
            return;
        // Copied: an entry of the list would follow it to the new values.
        const before = { name: now.name, mode: now.mode, scale: now.scale };
        trial = { name: name, mode: mode, scale: scale, before: trial?.before ?? before };
        countdown.left = 12;
        countdown.restart();
        Quickshell.execDetached(["hyprctl", "eval", monitor(name, mode, scale)]);
        look.restart();
    }

    function keepScreen(): void {
        Config.display.screens = Object.assign({}, Config.display.screens, { [trial.name]: { mode: trial.mode, scale: trial.scale } });
        Config.save();
        trial = null;
        countdown.stop();
    }

    function undoScreen(): void {
        Quickshell.execDetached(["hyprctl", "eval", monitor(trial.before.name, trial.before.mode, trial.before.scale)]);
        trial = null;
        countdown.stop();
        look.restart();
    }

    function resetScreens(): void {
        Config.display.screens = ({});
        Config.save();
        Quickshell.execDetached(["hyprctl", "reload"]);
        look.restart();
    }

    function refresh(): void {
        read.running = true;
        readScreens.running = true;
    }

    readonly property alias left: countdown.left

    Timer {
        id: countdown

        property int left: 0

        interval: 1000
        repeat: true
        onTriggered: if (--left <= 0)
            root.undoScreen()
    }
    Timer {
        id: look

        interval: 500
        onTriggered: root.refresh()
    }

    Connections {
        target: Quickshell
        function onScreensChanged(): void {
            root.place(); // one was plugged in
        }
    }
    Connections {
        target: Theme
        function onPaletteChanged(): void {
            soon.restart();
        }
    }
    Connections {
        target: Config.theme
        function onRoundingChanged(): void {
            soon.restart();
        }
    }
    Connections {
        target: Config.hyprland
        function onFloatingChanged(): void {
            soon.restart();
        }
        function onGradientChanged(): void {
            soon.restart();
        }
        function onOptionsChanged(): void {
            soon.restart(); // also by hand, in config.json
        }
        function onPaceChanged(): void {
            soon.restart();
        }
    }
    Connections {
        target: Config.apps
        function onTerminalChanged(): void {
            soon.restart();
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "configreloaded") {
                soon.anew = true;
                soon.restart();
            }
        }
    }
    Timer {
        id: soon

        property bool anew: false

        interval: 60
        onTriggered: {
            if (send.running) {
                restart();
                return;
            }
            root.apply(anew);
            if (anew)
                root.place();
            anew = false;
        }
    }
    Process {
        id: send

        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "ok")
                console.warn("Hyprland:", text.trim())
        }
        onExited: read.running = true
    }
    Process {
        id: read

        command: ["hyprctl", "repl", `local out = {} for _, k in ipairs({ ${root.known.map(k => `"${k}"`).join(", ")} }) do local v = hl.get_config(k) if type(v) == "table" then v = v.top end out[#out + 1] = k .. "=" .. type(v) .. "=" .. tostring(v) end return table.concat(out, "\\n")`]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = {};
                for (const line of text.split("\n")) {
                    const [key, kind, ...rest] = line.split("=");
                    const value = rest.join("=");
                    if (root.known.includes(key) && kind !== "nil")
                        now[key] = kind === "number" ? Number(value) : kind === "boolean" ? value === "true" : value;
                }
                root.live = now;
            }
        }
    }
    Process {
        id: readScreens

        property bool placing: false

        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.screens = JSON.parse(text).map(m => ({ name: m.name, about: [m.make, m.model].filter(t => t).join(" "), mode: `${m.width}x${m.height}@${m.refreshRate.toFixed(2)}`, modes: [...new Set(m.availableModes.map(x => x.replace(/Hz$/, "")))], scale: Math.round(m.scale * 100) / 100, width: m.width, height: m.height, rate: Math.round(m.refreshRate) }));
                } catch (e) {
                    root.screens = [];
                }
                if (readScreens.placing) {
                    readScreens.placing = false;
                    root.placeNow();
                }
            }
        }
    }
}
