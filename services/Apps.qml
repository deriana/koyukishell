pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Installed apps: searching, opening, and which ones get used most.
Singleton {
    id: root

    readonly property var all: DesktopEntries.applications.values.filter(a => !a.noDisplay && a.name)
    readonly property var kinds: ({
            WebBrowser: "Web browser",
            TerminalEmulator: "Terminal",
            FileManager: "Files",
            TextEditor: "Text editor",
            IDE: "Code editor",
            Development: "Development",
            Game: "Games",
            InstantMessaging: "Chat",
            Music: "Music",
            AudioVideo: "Media",
            Graphics: "Graphics",
            Office: "Office",
            Network: "Internet",
            Settings: "Settings",
            System: "System",
            Utility: "Utility"
        })

    // Reading the list makes these look again once the app entries have loaded.
    function entryOf(appId: string): DesktopEntry {
        return DesktopEntries.applications.values.length > 0 ? DesktopEntries.heuristicLookup(appId) : null;
    }

    function nameOf(appId: string): string {
        return entryOf(appId)?.name ?? appId;
    }

    function iconOf(appId: string): string {
        const icon = entryOf(appId)?.icon;
        return icon ? Quickshell.iconPath(icon, true) : "";
    }

    function kind(app: DesktopEntry): string {
        const known = Object.keys(kinds).find(k => app.categories.includes(k));
        return known ? kinds[known] : app.genericName;
    }

    // Lower is better; -1 is no match.
    function rank(app: DesktopEntry, wanted: string): int {
        const name = app.name.toLowerCase();
        const about = [app.genericName, kind(app), ...app.keywords].join(" ").toLowerCase();
        if (name.startsWith(wanted))
            return 0;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(wanted)))
            return 1;
        if (name.includes(wanted))
            return 2;
        if (about.split(/\s+/).some(w => w.startsWith(wanted)))
            return 3;
        // Letters in order, so "vsc" finds Visual Studio Code.
        let at = -1;
        for (const letter of wanted.replace(/\s/g, "")) {
            at = name.indexOf(letter, at + 1);
            if (at < 0)
                return -1;
        }
        return wanted.length > 1 ? 4 : -1;
    }

    function search(text: string): list<var> {
        const wanted = text.trim().toLowerCase();
        const uses = store.uses;
        return all.map(app => ({ app: app, rank: wanted ? rank(app, wanted) : 0 })).filter(r => r.rank >= 0).sort((a, b) => a.rank - b.rank || (uses[b.app.id] ?? 0) - (uses[a.app.id] ?? 0) || a.app.name.localeCompare(b.app.name)).map(r => r.app);
    }

    function launch(app: DesktopEntry): void {
        store.uses = Object.assign({}, store.uses, { [app.id]: (store.uses[app.id] ?? 0) + 1 });
        file.writeAdapter();
        run(app);
    }

    function run(app: DesktopEntry): void {
        if (app.runInTerminal)
            Quickshell.execDetached({ command: [Config.apps.terminal, "-e", ...app.command], workingDirectory: app.workingDirectory });
        else
            app.execute();
    }

    FileView {
        id: file

        path: Quickshell.statePath("apps.json")
        blockLoading: true
        printErrors: false // missing until the first launch

        JsonAdapter {
            id: store

            property var uses: ({})
        }
    }
}
