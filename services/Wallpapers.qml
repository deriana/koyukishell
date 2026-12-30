pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../config/palette.js" as Palette

// The bundled pictures, the ones in the wallpaper folder, and the one in use.
Singleton {
    id: root

    readonly property list<var> bundled: [
        { id: "stairs", name: "Stairs", file: "stairs.png" },
        { id: "torii-lake", name: "Torii lake", file: "torii-lake.webp" },
        { id: "sea-at-dusk", name: "Sea at dusk", file: "sea-at-dusk.webp" },
        { id: "autumn-field", name: "Autumn field", file: "autumn-field.webp" }
    ].map(w => ({ id: w.id, name: w.name, source: Qt.resolvedUrl("../assets/wallpapers/" + w.file).toString() }))
    property list<var> found: []
    readonly property list<var> all: [...bundled, ...found]
    readonly property string current: Config.theme.wallpaper
    readonly property string source: sourceOf(current)
    property string folder: Config.theme.folder

    function sourceOf(id: string): string {
        return bundled.find(w => w.id === id)?.source ?? urlOf(id);
    }

    function urlOf(path: string): string {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    function search(text: string): list<var> {
        const wanted = text.trim().toLowerCase();
        return wanted ? all.filter(w => w.name.toLowerCase().includes(wanted)) : all;
    }

    function apply(id: string): void {
        Config.theme.wallpaper = id;
        Config.save();
    }

    function refresh(): void {
        lister.running = true;
    }

    Component.onCompleted: refresh()

    // Prints the folder first, then the pictures in it, newest first.
    Process {
        id: lister

        command: ["sh", "-c", 'd=${1:-$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Wallpapers}; echo "$d"; find -L "$d" -maxdepth 3 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) -printf "%T@ %p\\n" 2>/dev/null | sort -rn | cut -d" " -f2-', "sh", Config.theme.folder]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l);
                root.folder = lines.shift() ?? "";
                root.found = lines.map(path => ({ id: path, name: path.split("/").pop().replace(/\.\w+$/, "").replace(/[-_]+/g, " "), source: root.urlOf(path) }));
            }
        }
    }

    // Finds the colour that stands for a picture without a palette of its own.
    ColorQuantizer {
        source: root.bundled.some(w => w.id === root.current) ? "" : root.source
        depth: 4
        rescaleSize: 96
        onColorsChanged: {
            const tone = Palette.toneOf(colors.map(c => c.toString().replace(/^#ff(?=.{6}$)/i, "#")));
            if (tone && tone !== Config.theme.tone) {
                Config.theme.tone = tone;
                Config.save();
            }
        }
    }
}
