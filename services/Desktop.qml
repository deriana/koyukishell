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
    // Every connected one, the laptop's own first: { name, number, about, label, builtIn, off,
    // mirror, x, y, w, h, turn, mode, modes, scale, width, height, rate }. w and h as windows count.
    property list<var> screens: []
    property var trial: null // a screen change to agree to: { wants, before }
    // The output that new windows open on, while there is another one too.
    readonly property string mainOutput: {
        const on = screens.filter(s => !s.off && !s.mirror);
        return on.length > 1 && Config.display.main ? on.find(s => idOf(s) === Config.display.main)?.name ?? "" : "";
    }
    property bool lidShut: false
    property bool wasShut: false // the laptop's own screen may be off because of that
    property string sent: ""
    property var seen: null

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

    // A screen by what it is, not by its socket: another one may be put in there.
    function idOf(s: var): string {
        return s.builtIn || !s.about || screens.some(o => o.name !== s.name && o.label === s.label) ? s.name : s.label;
    }
    function choiceFor(s: var): var {
        return (trial ? trial.wants[s.name] : undefined) ?? Config.display.screens[idOf(s)];
    }

    // All of it each time, since Hyprland keeps what is left out as it was.
    function monitor(name: string, w: var): string {
        // Hyprland counts in steps of 1/120, and else only takes those that leave whole pixels.
        const at = w.x === undefined ? "auto" : `${Math.round(w.x)}x${Math.round(w.y)}`;
        return `hl.monitor({ output = ${lua(name)}, disabled = ${!!w.off}, mode = ${lua(w.mode)}, position = "${at}", scale = ${Math.round(w.scale * 120) / 120}, transform = ${w.turn ?? 0}, mirror = ${lua(w.source ?? "")} })`;
    }
    // Those that come on go first, so that there is always one.
    function sendScreens(wants: list<var>): void {
        const parts = wants.slice().sort((a, b) => !!a.off - !!b.off).map(w => monitor(w.name, w));
        Quickshell.execDetached(["hyprctl", "eval", ["hl.config({ debug = { disable_scale_checks = true } })", ...parts].join("\n")]);
        look.restart();
    }

    // The nearest spot for "it" that touches one of the others and covers none. Edges
    // that nearly line up do, within "pull".
    function snap(it: var, others: list<var>, pull = 0): point {
        if (others.length === 0)
            return Qt.point(it.x, it.y);
        const line = (at, size, from, length) => {
            const near = [from, from + length - size, from + (length - size) / 2].find(v => Math.abs(v - at) <= pull) ?? at;
            const touch = Math.min(size, length) / 4;
            return Math.round(Math.max(from - size + touch, Math.min(from + length - touch, near)));
        };
        const spots = [];
        for (const o of others) {
            const x = line(it.x, it.w, o.x, o.w), y = line(it.y, it.h, o.y, o.h);
            spots.push([o.x + o.w, y], [o.x - it.w, y], [x, o.y + o.h], [x, o.y - it.h]);
        }
        const free = spots.filter(([x, y]) => !others.some(o => x < o.x + o.w && x + it.w > o.x && y < o.y + o.h && y + it.h > o.y));
        const far = ([x, y]) => Math.hypot(x - it.x, y - it.y);
        const best = (free.length > 0 ? free : spots).sort((a, b) => far(a) - far(b))[0];
        return Qt.point(best[0], best[1]);
    }

    // What every connected screen should be like now, which is what was chosen as far as
    // it can be: a closed laptop is dark while another screen is on, one screen always
    // is on, and there are no holes between them for the pointer to get stuck at.
    function wanted(): list<var> {
        const list = screens.map(s => {
            const c = choiceFor(s);
            const shut = s.builtIn && lidShut;
            return {
                name: s.name,
                screen: s,
                chosen: !!c,
                shut: shut,
                off: shut || (c ? !!c.off : s.off && !(s.builtIn && wasShut)),
                mirror: c ? !!c.mirror : !!s.mirror,
                mode: c?.mode ?? (s.off ? "preferred" : s.mode),
                scale: c?.scale ?? Config.display.scale,
                turn: c?.turn ?? (c ? 0 : s.turn),
                x: c?.x,
                y: c?.y
            };
        });
        if (list.every(w => w.off)) {
            const back = list.some(w => !w.shut) ? list.filter(w => !w.shut) : list;
            back.forEach(w => w.off = false);
        }
        const lit = list.filter(w => !w.off);
        const source = lit.find(w => !w.mirror) ?? lit[0];
        for (const w of list) {
            w.mirror = w.mirror && w !== source && !w.off;
            w.source = w.mirror ? source.name : "";
        }
        const fixed = lit.filter(w => !w.mirror && w.x !== undefined).sort((a, b) => a.x + a.y - b.x - b.y);
        const done = [];
        for (const w of fixed) {
            const [across, down] = w.mode === "preferred" ? [w.screen.width, w.screen.height] : w.mode.split("@")[0].split("x").map(Number);
            const scale = Math.round(w.scale * 120) / 120; // as Hyprland will have it
            w.w = Math.ceil((w.turn % 2 ? down : across) / scale);
            w.h = Math.ceil((w.turn % 2 ? across : down) / scale);
            const at = snap(w, done);
            w.x = at.x;
            w.y = at.y;
            done.push(w);
        }
        const left = Math.min(...fixed.map(w => w.x)), top = Math.min(...fixed.map(w => w.y));
        for (const w of fixed) {
            w.x -= left;
            w.y -= top;
        }
        return list;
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
        parts.push(`koyuki_main = ${lua(mainOutput)}`);
        parts.push(`dofile(${lua(Quickshell.shellPath("hypr/main.lua"))})`);
        const own = Object.entries(Config.hyprland.options).filter(([key]) => known.includes(key));
        if (own.length > 0) // together: a keyboard layout and its variant only make sense as a pair
            parts.push(`hl.config({ ${own.map(([key, value]) => `[${lua(key)}] = ${lua(value)}`).join(", ")} })`);
        // A window alone on a workspace may have a gap of its own.
        const gap = Config.hyprland.options["general.gaps_out"];
        if (gap !== undefined)
            ["w[tv1]s[false]", "f[1]s[false]"].forEach(w => parts.push(`hl.workspace_rule({ workspace = "${w}", gaps_out = ${gap} })`));
        if (whole) {
            parts.push(`hl.unbind("SUPER + T"); hl.bind("SUPER + T", hl.dsp.exec_cmd(${lua(Config.apps.terminal)}))`);
        }
        send.command = ["hyprctl", "eval", parts.join("\n")];
        send.running = true;
    }

    // Koyuki has a scale of its own, whatever the everyday config says. Screens that
    // are right already are left alone.
    function place(anew = false): void {
        if (!whole)
            return;
        if (anew)
            sent = "";
        readScreens.placing = true;
        readScreens.running = true;
    }
    function placeNow(): void {
        news();
        const list = wanted();
        const wrong = list.filter(w => {
            const s = w.screen;
            if (w.off || s.off)
                return w.off !== s.off;
            if (w.mirror || s.mirror)
                return w.source !== s.mirror;
            return Math.abs(s.scale - w.scale) > 0.01 || w.turn !== s.turn || w.mode !== "preferred" && w.mode !== s.mode || w.x !== undefined && (w.x !== s.x || w.y !== s.y);
        });
        // Not over and over, should a screen refuse.
        const all = JSON.stringify([screens.map(s => s.name), wrong.map(w => monitor(w.name, w))]);
        if (wrong.length === 0 || all === sent)
            return;
        sent = all;
        // With all that have a place: Hyprland moves those it was not told one for.
        sendScreens(list.filter(w => wrong.includes(w) || w.chosen));
        if (!lidShut)
            wasShut = false;
    }
    // Says so when a screen comes or goes.
    function news(): void {
        const now = {};
        screens.forEach(s => now[s.name] = s.about);
        if (seen) {
            for (const s of screens.filter(s => !(s.name in seen)))
                if (Config.display.screens[idOf(s)])
                    Devices.tell("display", `${s.about} connected`);
                else
                    Devices.note(s.about, "Screen connected. Arrange it under Settings, Display.", "video-display");
            for (const name of Object.keys(seen).filter(n => !(n in now)))
                Devices.tell("display", `${seen[name]} removed`);
        }
        seen = now;
    }

    // A screen change is undone by itself, in case nothing can be seen any more.
    // "changes" by name, such as { "HDMI-A-1": { scale: 1.5 } }.
    function tryScreens(changes: var): void {
        const wants = {}, before = [];
        // One that is alone stands at 0, 0, which says nothing about its place beside others.
        const several = screens.filter(s => !s.off && !s.mirror).length > 1;
        for (const s of screens) {
            const c = choiceFor(s);
            const own = { mode: s.off ? c?.mode ?? "preferred" : s.mode, scale: s.scale, turn: s.turn, off: c ? !!c.off : s.off && !s.builtIn, mirror: c ? !!c.mirror : !!s.mirror };
            const here = !s.off && !s.mirror;
            if (several && here || c?.x !== undefined) {
                own.x = several && here ? s.x : c.x;
                own.y = several && here ? s.y : c.y;
            }
            wants[s.name] = Object.assign(own, changes[s.name]);
            before.push({ name: s.name, mode: s.off ? "preferred" : s.mode, scale: s.scale, turn: s.turn, off: s.off, source: s.mirror, x: here ? s.x : undefined, y: here ? s.y : undefined });
        }
        trial = { wants: wants, before: trial?.before ?? before };
        countdown.left = 12;
        countdown.restart();
        sendScreens(wanted());
    }

    function keepScreen(): void {
        const kept = Object.assign({}, Config.display.screens);
        for (const s of screens)
            if (trial.wants[s.name])
                kept[idOf(s)] = trial.wants[s.name];
        trial = null;
        countdown.stop();
        Config.display.screens = kept;
        Config.save();
    }

    function undoScreen(): void {
        const there = trial.before.filter(b => screens.some(s => s.name === b.name));
        trial = null;
        countdown.stop();
        sendScreens(there);
        soonPlace.restart(); // one may have been unplugged since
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
    onMainOutputChanged: soon.restart()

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
            soonPlace.restart(); // one was plugged in, or out
        }
    }
    Timer {
        id: soonPlace

        interval: 300
        onTriggered: root.place()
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
            if (/^monitor(added|removed)/.test(event.name))
                soonPlace.restart(); // also one that is off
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
                root.place(true);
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

        command: ["sh", "-c", 'hyprctl monitors all -j; echo; echo "lid $(cat ${KOYUKI_LID:-/proc/acpi/button/lid/*/state} 2> /dev/null)"']
        stdout: StdioCollector {
            onStreamFinished: {
                const end = text.lastIndexOf("\nlid ");
                root.lidShut = /closed/.test(text.slice(end));
                if (root.lidShut)
                    root.wasShut = true;
                try {
                    const list = JSON.parse(text.slice(0, end)).filter(m => m.name !== "FALLBACK");
                    const own = m => /^(eDP|LVDS|DSI)/.test(m.name);
                    list.sort((a, b) => own(b) - own(a) || a.id - b.id);
                    root.screens = list.map((m, i) => ({
                                name: m.name,
                                number: i + 1,
                                builtIn: own(m),
                                about: own(m) ? "Built-in screen" : [m.make, m.model].filter(t => t).join(" ") || m.name,
                                label: [m.make, m.model, m.serial].filter(t => t).join(" "),
                                off: m.disabled,
                                mirror: list.find(o => String(o.id) === m.mirrorOf)?.name ?? "",
                                x: m.x,
                                y: m.y,
                                w: Math.round((m.transform % 2 ? m.height : m.width) / m.scale),
                                h: Math.round((m.transform % 2 ? m.width : m.height) / m.scale),
                                turn: m.transform,
                                mode: `${m.width}x${m.height}@${m.refreshRate.toFixed(2)}`,
                                modes: [...new Set(m.availableModes.map(x => x.replace(/Hz$/, "")))],
                                scale: Math.round(m.scale * 100) / 100,
                                width: m.width,
                                height: m.height,
                                rate: Math.round(m.refreshRate)
                            }));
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
