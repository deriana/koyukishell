pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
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
    readonly property string locked: Config.theme.lockWallpaper || current // the one on the lock screen
    readonly property string source: stillOf(current)
    readonly property string lockSource: stillOf(locked)
    readonly property string video: Config.theme.motion && moves(current) ? sourceOf(current) : ""
    readonly property string lockVideo: Config.theme.motion && moves(locked) ? sourceOf(locked) : ""
    // Whether something may move at all now. What covers a screen is up to that screen.
    readonly property bool awake: !Idle.away && (Config.theme.motionOnBattery || !UPower.onBattery)

    // Stills of moving ones, by path: false while one is being made. The ones made
    // before are not known at the start, so they are simply expected to be there.
    property var stills: ({})
    readonly property string stillFolder: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/koyuki/stills"
    // Small copies of the large pictures, by path: true once there is one.
    property var thumbs: ({})
    readonly property string thumbFolder: stillFolder.replace(/stills$/, "thumbs")
    property string folder: Config.theme.folder

    function sourceOf(id: string): string {
        return bundled.find(w => w.id === id)?.source ?? urlOf(id);
    }

    function moves(id: string): bool {
        return /\.(mp4|webm|mkv|mov|gif)$/i.test(id);
    }

    // Everything that only needs a picture takes this one.
    function stillOf(id: string): string {
        if (!moves(id))
            return sourceOf(id);
        return stills[id] === false ? "" : urlOf(`${stillFolder}/${Qt.md5(id)}.jpg`);
    }

    // For showing it small. The original until the copy is made.
    function thumbOf(id: string): string {
        return thumbs[id] ? urlOf(`${thumbFolder}/${Qt.md5(id)}.jpg`) : stillOf(id);
    }

    // Where a picture's file is, also for the bundled ones.
    function pathOf(id: string): string {
        return id ? decodeURIComponent(sourceOf(id).replace(/^file:\/\//, "")) : "";
    }

    function urlOf(path: string): string {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    function search(text: string): list<var> {
        const wanted = text.trim().toLowerCase();
        return wanted ? all.filter(w => w.name.toLowerCase().includes(wanted)) : all;
    }

    // where: home, lock or both.
    function apply(id: string, where = "both"): void {
        const lock = where === "home" ? locked : id;
        if (where !== "lock")
            Config.theme.wallpaper = id;
        Config.theme.lockWallpaper = lock === Config.theme.wallpaper ? "" : lock;
        Config.save();
    }

    function refresh(): void {
        lister.running = true;
    }

    Component.onCompleted: refresh()

    // Prints the folder first, then the pictures in it, newest first.
    Process {
        id: lister

        command: ["sh", "-c", 'd=${1:-$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Wallpapers}; echo "$d"; find -L "$d" -maxdepth 3 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.mp4" -o -iname "*.webm" -o -iname "*.mkv" -o -iname "*.mov" -o -iname "*.gif" \\) -printf "%T@ %p\\n" 2>/dev/null | sort -rn | cut -d" " -f2-', "sh", Config.theme.folder]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l);
                root.folder = lines.shift() ?? "";
                root.found = lines.map(path => ({ id: path, name: path.split("/").pop().replace(/\.\w+$/, "").replace(/[-_]+/g, " "), source: root.urlOf(path), moving: root.moves(path) }));
                stiller.look();
                thumber.look();
            }
        }
    }

    // Takes a still out of every moving one that has none, or an old one. One second in,
    // since many fade in from black; short ones give their first.
    Process {
        id: stiller

        function look(): void {
            const wanted = [...new Set([root.current, root.locked, ...root.found.map(w => w.id)])].filter(root.moves);
            if (running || wanted.length === 0)
                return;
            command = ["sh", "-c", `mkdir -p "$1"; cd "$1" || exit; shift
                while [ $# -gt 1 ]; do
                    if [ -f "$1" ] && ! [ "$2" -nt "$1" ]; then :; else
                        echo "- $2"
                        for at in 1 0; do
                            nice ffmpeg -nostdin -v error -y -ss $at -i "$2" -frames:v 1 -q:v 3 "part-$1" && [ -s "part-$1" ] && mv "part-$1" "$1" && break
                        done
                        [ -f "$1" ] && echo "+ $2"
                    fi
                    shift 2
                done`, "sh", root.stillFolder, ...wanted.reduce((all, id) => [...all, Qt.md5(id) + ".jpg", id], [])];
            running = true;
        }

        stdout: SplitParser {
            onRead: line => root.stills = Object.assign({}, root.stills, { [line.slice(2)]: line[0] === "+" })
        }
    }

    // Makes the small copies, one after the other and only where one is missing or old.
    Process {
        id: thumber

        function look(): void {
            const wanted = root.found.filter(w => !w.moving && !root.thumbs[w.id]).map(w => w.id);
            if (running || wanted.length === 0)
                return;
            command = ["sh", "-c", `command -v magick > /dev/null || exit 0
                mkdir -p "$1"; cd "$1" || exit; shift
                while [ $# -gt 1 ]; do
                    [ -f "$1" ] && ! [ "$2" -nt "$1" ] || { nice magick -limit thread 2 "$2[0]" -auto-orient -thumbnail 960x960^ -quality 86 "part-$1" 2> /dev/null && mv "part-$1" "$1"; }
                    [ -f "$1" ] && echo "$2"
                    shift 2
                done`, "sh", root.thumbFolder, ...wanted.reduce((all, id) => [...all, Qt.md5(id) + ".jpg", id], [])];
            running = true;
        }

        // Together, since every change is looked at by every picture.
        property list<string> made: []

        stdout: SplitParser {
            onRead: line => {
                thumber.made.push(line);
                gather.start();
            }
        }
    }
    Timer {
        id: gather

        interval: 250
        onTriggered: {
            root.thumbs = thumber.made.reduce((all, id) => Object.assign(all, { [id]: true }), Object.assign({}, root.thumbs));
            thumber.made = [];
        }
    }

    // Finds the colour that stands for a picture without a palette of its own.
    component Toner: ColorQuantizer {
        property string picture: ""
        property string key: "tone" // where it is kept

        source: picture === "" || root.bundled.some(w => w.id === picture) ? "" : root.stillOf(picture)
        depth: 4
        rescaleSize: 96
        onColorsChanged: {
            const tone = Palette.toneOf(colors.map(c => c.toString().replace(/^#ff(?=.{6}$)/i, "#")));
            if (tone && tone !== Config.theme[key]) {
                Config.theme[key] = tone;
                Config.save();
            }
        }
    }

    Toner {
        picture: root.current
    }
    Toner {
        picture: Config.theme.lockWallpaper
        key: "lockTone"
    }
}
