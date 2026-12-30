pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Parts that can be left out: folders in plugins/ here, and in ~/.config/koyuki/plugins.
// Each has a plugin.json and a Main.qml, and may have a Popup.qml and an Options.qml. They are
// loaded by address, so one with a fault is only missing. See "Plugins" in the README.
Singleton {
    id: root

    property list<var> found: [] // { id, name, about, icon, folder, popup, options }
    property var running: ({}) // by id, the object from Main.qml
    property var faults: ({}) // by id
    readonly property list<var> active: found.filter(p => running[p.id])

    function isOn(id: string): bool {
        return Config.plugins.on.includes(id);
    }
    function set(id: string, on: bool): void {
        Config.plugins.on = [...Config.plugins.on.filter(p => p !== id), ...(on ? [id] : [])];
        Config.save();
    }
    function urlOf(plugin: var, file: string): string {
        return Wallpapers.urlOf(`${plugin.folder}/${file}`);
    }
    // Makes something out of a plugin's file, or says why not.
    function make(plugin: var, file: string, parent: var, values: var): var {
        const part = Qt.createComponent(urlOf(plugin, file));
        const made = part.status === Component.Ready ? part.createObject(parent, values) : null;
        if (!made) {
            console.warn(`Plugin ${plugin.id}:`, part.errorString());
            faults = Object.assign({}, faults, { [plugin.id]: part.errorString().split("\n")[0].replace(/^file:\S*\//, "") });
        }
        return made;
    }

    function begin(): void {
        look.running = true;
    }
    function settle(): void {
        const now = Object.assign({}, running), gone = [];
        for (const plugin of found) {
            if (isOn(plugin.id) && !now[plugin.id]) {
                const main = make(plugin, "Main.qml", root, { folder: plugin.folder });
                if (main)
                    now[plugin.id] = main;
            } else if (!isOn(plugin.id) && now[plugin.id]) {
                gone.push(now[plugin.id]);
                delete now[plugin.id];
            }
        }
        running = now;
        // Once nothing shows them any more.
        if (gone.length > 0)
            Qt.callLater(() => gone.forEach(g => g.destroy(500)));
    }

    Connections {
        target: Config.plugins
        function onOnChanged(): void {
            root.settle();
        }
    }
    Process {
        id: look

        command: ["sh", "-c", `for d in "$1"/plugins/*/ "\${XDG_CONFIG_HOME:-$HOME/.config}"/koyuki/plugins/*/; do
                [ -f "$d/plugin.json" ] && [ -f "$d/Main.qml" ] || continue
                d=\${d%/}; [ -f "$d/Popup.qml" ] && p=1 || p=0; [ -f "$d/Options.qml" ] && o=1 || o=0
                echo "$p$o $d $(tr '\\n' ' ' < "$d/plugin.json")"
            done`, "sh", Quickshell.shellDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = [];
                for (const line of text.split("\n").filter(l => l)) {
                    const at = line.indexOf(" {"), folder = line.slice(3, at), id = folder.split("/").pop();
                    let about = null;
                    try {
                        about = JSON.parse(line.slice(at));
                    } catch (error) {}
                    if (about && !all.some(p => p.id === id))
                        all.push({ id: id, name: about.name ?? id, about: about.about ?? "", icon: about.icon ?? "package", folder: folder, popup: line[0] === "1", options: line[1] === "1" });
                }
                root.found = all;
                root.settle();
            }
        }
    }
}
