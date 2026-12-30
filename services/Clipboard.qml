pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history, kept by cliphist. Pinned items are also saved as files,
// so they outlive both "clear all" and cliphist's own limit.
Singleton {
    id: root

    // A test session must bring its own history: clearing it here would
    // otherwise clear the one in daily use.
    readonly property string db: Quickshell.env("CLIPHIST_DB_PATH") ?? ""
    readonly property bool ready: !Session.nested || db !== ""
    readonly property string pinDir: db ? db + "-pins" : Quickshell.statePath("pins")
    readonly property string thumbDir: `${Quickshell.env("XDG_RUNTIME_DIR")}/green-hour-clips-${Quickshell.env("WAYLAND_DISPLAY")}`
    readonly property var pins: store.pins
    readonly property int loose: history.filter(e => !pinFor(e)).length
    // Pinned first, then newest first.
    readonly property list<var> all: [...pins.map(p => describe(p.id, p.preview, p.file)), ...history.filter(e => !pinFor(e))]
    property list<var> history: []

    function describe(id: string, preview: string, file: string): var {
        const entry = { key: (file ? "pin" : "item") + id, id: id, preview: preview, file: file, kind: "text", text: preview.trim(), note: "Text", mime: "text/plain" };
        const picture = preview.match(/^\[\[ binary data (.+) (\w+) (\d+)x(\d+) \]\]$/);
        if (picture)
            Object.assign(entry, { kind: "picture", text: "Image", note: `${picture[3]} × ${picture[4]}, ${picture[2].toUpperCase()}, ${picture[1]}`, mime: "image/" + picture[2] });
        else if (/^#([0-9a-f]{3}|[0-9a-f]{6})$/i.test(entry.text))
            Object.assign(entry, { kind: "colour", note: "Colour" });
        else if (/^(https?|ftp):\/\/\S+$/.test(entry.text))
            Object.assign(entry, { kind: "link", note: "Link" });
        else if (/^file:\/\/\S+$/.test(entry.text))
            Object.assign(entry, { kind: "file", text: decodeURIComponent(entry.text.split("/").pop()), note: "File" });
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

    function search(text: string): list<var> {
        const wanted = text.trim().toLowerCase();
        return wanted ? all.filter(e => `${e.text} ${e.note}`.toLowerCase().includes(wanted)) : all;
    }

    function refresh(): void {
        if (ready)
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

    function copy(entry: var): void {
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
        if (ready)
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
            onStreamFinished: root.history = text.split("\n").filter(l => l.includes("\t")).map(l => {
                const at = l.indexOf("\t");
                return root.describe(l.slice(0, at), l.slice(at + 1), "");
            })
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
