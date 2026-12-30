pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history, kept by cliphist. Pinned items are also saved as files,
// so they outlive both "clear all" and cliphist's own limit.
Singleton {
    id: root

    // A separate history gets separate pins.
    readonly property string db: Quickshell.env("CLIPHIST_DB_PATH") ?? ""
    readonly property string pinDir: db && db !== Quickshell.env("HOME") + "/.cache/cliphist/db" ? db + "-pins" : Quickshell.statePath("pins")
    readonly property string thumbDir: `${Quickshell.env("XDG_RUNTIME_DIR")}/koyuki-clips-${Quickshell.env("WAYLAND_DISPLAY")}`
    readonly property var pins: store.pins
    readonly property int loose: history.filter(e => !pinFor(e)).length
    // Pinned first, then newest first.
    readonly property var all: [...pins.map(p => describe(p.id, p.preview, p.file)), ...history.filter(e => !pinFor(e))]
    readonly property var history: listed.map(l => describe(l.id, l.preview, ""))
    property var listed: []
    property string raw: "" // what those were read from
    property var existing: [] // paths in the history that are there now

    signal read

    // The files an item stands for: file managers copy them as paths, one a line.
    function pathsIn(preview: string): list<string> {
        if (!/^(\/|file:\/\/\/)/.test(preview) || preview.endsWith("…"))
            return [];
        return preview.trim().split(/\s+(?=\/|file:\/\/\/)/).map(p => {
            try {
                return p.startsWith("file://") ? decodeURIComponent(p.slice(7)) : p;
            } catch (error) {
                return p;
            }
        });
    }

    function describe(id: string, preview: string, file: string): var {
        const entry = { key: (file ? "pin" : "item") + id, id: id, preview: preview, file: file, kind: "text", text: preview.trim(), note: "Text", mime: "text/plain" };
        const paths = pathsIn(preview);
        if (paths.length > 0 && paths.every(p => existing.includes(p)))
            return Object.assign(entry, { kind: "file", paths: paths, text: paths.map(p => p.split("/").pop() || p).join(", "), note: paths.length > 1 ? paths.length + " files" : "File" });
        const picture = preview.match(/^\[\[ binary data (.+) (\w+) (\d+)x(\d+) \]\]$/);
        if (picture)
            Object.assign(entry, { kind: "picture", text: "Image", note: `${picture[3]} × ${picture[4]}, ${picture[2].toUpperCase()}, ${picture[1]}`, mime: "image/" + picture[2] });
        else if (/^#([0-9a-f]{3}|[0-9a-f]{6})$/i.test(entry.text))
            Object.assign(entry, { kind: "colour", note: "Colour" });
        else if (/^(https?|ftp):\/\/\S+$/.test(entry.text))
            Object.assign(entry, { kind: "link", note: "Link" });
        else if (preview.startsWith("[[ binary data"))
            Object.assign(entry, { kind: "file", text: "Binary data", note: preview.slice(15, -3), mime: "" });
        else if (!entry.text)
            entry.text = "Blank text";
        return entry;
    }

    // Copying the same text again gives it a new id, so whole texts match too.
    function pinFor(entry: var): var {
        const whole = entry.kind !== "picture" && !entry.preview.endsWith("…");
        return pins.find(p => p.id === entry.id || whole && p.preview === entry.preview);
    }

    function search(text: string): var {
        const wanted = text.trim().toLowerCase();
        return wanted ? all.filter(e => `${e.text} ${e.note} ${e.preview}`.toLowerCase().includes(wanted)) : all;
    }

    function refresh(): void {
        lister.running = true;
    }

    // Runs a shell script with arguments, then calls done() if it worked.
    function run(script: string, args: list<string>, done: var): void {
        const job = jobs.createObject(root, { command: ["sh", "-c", script, "sh", ...args] });
        job.exited.connect(code => {
            if (code === 0 && done)
                done();
            else if (code !== 0)
                console.warn("Clipboard: command failed:", script);
            job.destroy();
            root.refresh();
        });
        job.running = true;
    }

    function copy(entry: var, asText: bool): void {
        // The one form that Thunar and Nautilus paste.
        if (entry.paths && !asText) {
            const uris = entry.paths.map(p => "file://" + p.split("/").map(encodeURIComponent).join("/"));
            Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | wl-copy --type x-special/gnome-copied-files', "sh", ["copy", ...uris].join("\n")]);
            return;
        }
        const type = entry.mime ? ["--type", entry.mime] : [];
        // "Sensitive" keeps a pinned item from being added to the history again.
        if (entry.file)
            Quickshell.execDetached(["sh", "-c", 'f=$1; shift; exec wl-copy --sensitive "$@" < "$f"', "sh", entry.file, ...type]);
        else
            Quickshell.execDetached(["sh", "-c", 'i=$1; shift; cliphist decode "$i" | wl-copy "$@"', "sh", entry.id, ...type]);
    }

    function pin(entry: var): void {
        const file = `${pinDir}/${Date.now()}-${entry.id}`;
        run('mkdir -p -m 700 "$3" && cliphist decode "$1" > "$2" && [ -s "$2" ]', [entry.id, file, pinDir], () => save([{ id: entry.id, preview: entry.preview, file: file }, ...pins]));
    }

    // Goes back to the history, even if that has been cleared since.
    function unpin(entry: var): void {
        run('{ cliphist decode "$1" >/dev/null 2>&1 || cliphist store < "$2"; } && rm -f "$2"', [entry.id, entry.file], () => save(pins.filter(p => p.file !== entry.file)));
    }

    function remove(entry: var): void {
        if (entry.file)
            save(pins.filter(p => p.file !== entry.file));
        run('printf "%s\\t" "$1" | cliphist delete; rm -f "$2/$1" ${3:+"$3"}', [entry.id, thumbDir, entry.file], null);
    }

    function clear(): void {
        run('cliphist wipe && rm -rf "$1"', [thumbDir], null);
    }

    function save(list: var): void {
        store.pins = list;
        file.writeAdapter();
    }

    Component {
        id: jobs

        Process {}
    }

    Process {
        id: lister

        command: ["cliphist", "-preview-width", "400", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Mostly nothing was copied since, and hundreds of items take a while.
                if (text === root.raw) {
                    root.read();
                    return;
                }
                root.raw = text;
                root.listed = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const at = l.indexOf("\t");
                    return { id: l.slice(0, at), preview: l.slice(at + 1) };
                });
                const paths = new Set([].concat(...[...root.listed, ...root.pins].map(e => root.pathsIn(e.preview))));
                looker.command = ["sh", "-c", 'for p; do [ -e "$p" ] && printf "%s\\n" "$p"; done; :', "sh", ...paths];
                looker.running = true;
                root.read();
            }
        }
    }

    Process {
        id: looker

        stdout: StdioCollector {
            onStreamFinished: {
                const there = text.split("\n").filter(p => p);
                if (there.join("\n") !== root.existing.join("\n"))
                    root.existing = there;
            }
        }
    }

    FileView {
        id: file

        path: root.pinDir + "/pins.json"
        blockLoading: true
        printErrors: false // missing until the first pin

        JsonAdapter {
            id: store

            property var pins: []
        }
    }
}
