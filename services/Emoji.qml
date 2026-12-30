pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Emoji by name, the ones used most recently first.
Singleton {
    id: root

    property list<var> all: [] // { id, name, words }
    readonly property list<var> recent: store.recent.map(id => all.find(e => e.id === id)).filter(e => e)

    function load(): void {
        if (all.length === 0)
            all = JSON.parse(list.text()).map(e => ({ id: e[0], name: e[1], words: e[2] }));
    }

    // Every word has to start some word of the emoji; matches in the name go first.
    function search(text: string): list<var> {
        const wanted = text.trim().toLowerCase().split(/\s+/).filter(w => w);
        if (wanted.length === 0) {
            const used = store.recent;
            return [...recent, ...all.filter(e => !used.includes(e.id))];
        }
        const starts = (where, w) => (" " + where).includes(" " + w);
        const first = [], rest = [];
        for (const e of all) {
            const name = e.name.toLowerCase();
            if (wanted.every(w => starts(name, w)))
                first.push(e);
            else if (wanted.every(w => starts(name, w) || starts(e.words, w)))
                rest.push(e);
        }
        return [...first, ...rest];
    }

    function use(emoji: var): void {
        store.recent = [emoji.id, ...store.recent.filter(id => id !== emoji.id)].slice(0, 20);
        file.writeAdapter();
        Quickshell.execDetached(["wl-copy", "--", emoji.id]);
        Osd.say(`${emoji.id}  Copied`);
    }

    FileView {
        id: list

        path: Quickshell.shellPath("assets/emoji.json")
        blockLoading: true
    }
    FileView {
        id: file

        path: Quickshell.statePath("emoji.json")
        blockLoading: true
        printErrors: false // missing until the first use

        JsonAdapter {
            id: store

            property list<string> recent: []
        }
    }
}
