pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Which app opens what. Kept by the system, so every program follows it.
Singleton {
    id: root

    readonly property list<var> kinds: [
        { id: "browser", types: ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"] },
        { id: "files", types: ["inode/directory"] },
        { id: "editor", types: ["text/plain"] },
        { id: "video", types: ["video/mp4", "video/x-matroska", "video/webm"] },
        { id: "pictures", types: ["image/png", "image/jpeg", "image/webp"] }
    ]
    property var found: ({}) // by kind: { now, apps }
    property list<string> terminals: []
    // The one chosen, or while that is not installed, the first there is.
    readonly property string terminal: terminals.length === 0 || terminals.includes(Config.apps.terminal) ? Config.apps.terminal : terminals[0]

    Component.onCompleted: look.running = true

    function refresh(): void {
        read.running = true;
        look.running = true;
    }

    function nameOf(id: string): string {
        return DesktopEntries.applications.values.length > 0 ? DesktopEntries.byId(id.replace(/\.desktop$/, ""))?.name ?? "" : "";
    }

    function now(kind: string): string {
        return found[kind]?.now ?? "";
    }

    function options(kind: string): list<var> {
        const seen = [];
        return (found[kind]?.apps ?? []).map(id => ({ id: id, name: nameOf(id) })).filter(o => o.name && !seen.includes(o.name) && seen.push(o.name));
    }

    function set(kind: string, app: string): void {
        found = Object.assign({}, found, { [kind]: Object.assign({}, found[kind], { now: app }) });
        write.command = ["xdg-mime", "default", app, ...kinds.find(k => k.id === kind).types];
        write.running = true;
    }

    Process {
        id: write

        onExited: read.running = true
    }
    Process {
        id: read

        command: ["sh", "-c", 'export LC_ALL=C; for t; do echo "@$t"; gio mime "$t"; done', "sh", ...root.kinds.map(k => k.types[0])]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = {};
                for (const part of text.split(/^@/m).slice(1)) {
                    const lines = part.split("\n");
                    const kind = root.kinds.find(k => k.types[0] === lines[0].trim());
                    if (kind)
                        all[kind.id] = { now: lines[1]?.match(/: (\S+\.desktop)/)?.[1] ?? "", apps: [...new Set(lines.filter(l => l.startsWith("\t")).map(l => l.trim()))] };
                }
                root.found = all;
            }
        }
    }
    Process {
        id: look

        command: ["sh", "-c", "for t in kitty foot alacritty ghostty wezterm konsole gnome-terminal ptyxis xterm; do command -v $t > /dev/null && echo $t; done"]
        stdout: StdioCollector {
            onStreamFinished: root.terminals = text.trim().split("\n").filter(t => t)
        }
    }
}
