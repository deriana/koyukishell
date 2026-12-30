pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray

// Apps that go on without a window, such as Discord or Steam.
Singleton {
    id: root

    readonly property list<var> items: [...SystemTray.items.values]
    readonly property bool calls: items.some(i => i.status === Status.NeedsAttention)
    property var asked: null // whose menu to begin with, once the popup opens

    function nameOf(item: var): string {
        // Chromium numbers its own and puts the name in the tooltip.
        const id = /^chrome_status_icon/.test(item.id) ? "" : item.id;
        return item.title && item.title !== item.id ? item.title : item.tooltipTitle || (id ? Apps.nameOf(id) : item.title || "An app");
    }

    // The names it may go by, most telling first.
    function namesOf(item: var): list<string> {
        return [item.id, item.title, item.tooltipTitle].filter(n => n && !/^chrome_status_icon/.test(n));
    }

    function entryOf(item: var): var {
        for (const name of namesOf(item)) {
            const low = name.toLowerCase();
            // "kcalc" is org.kde.kcalc, and some only give the name people see.
            const entry = Apps.all.find(a => a.id.toLowerCase() === low) ?? Apps.all.find(a => a.id.toLowerCase().split(".").pop() === low || a.name.toLowerCase() === low) ?? Apps.entryOf(name);
            if (entry && !entry.noDisplay)
                return entry;
        }
        return null;
    }

    function windowOf(item: var): var {
        const entry = entryOf(item);
        const names = [...namesOf(item), entry?.id, entry?.startupClass].filter(n => n).map(n => n.toLowerCase());
        return Hyprland.toplevels.values.find(w => names.includes((w.wayland?.appId ?? "").toLowerCase())) ?? null;
    }

    // Brings the app up: its window if there is one. Else it is told of the click, and
    // since many only know a menu (Steam), started again, which opens the one that runs.
    function start(item: var): void {
        const there = windowOf(item);
        if (there) {
            Workspaces.focusWindow(there.address);
            return;
        }
        if (!item.onlyMenu)
            item.activate();
        again.item = item;
        again.restart();
    }

    Timer {
        id: again

        property var item: null

        interval: 700
        onTriggered: {
            const entry = root.items.includes(item) && !root.windowOf(item) ? root.entryOf(item) : null;
            if (entry)
                Apps.run(entry);
            item = null;
        }
    }

    function calling(item: var): bool {
        return item.status === Status.NeedsAttention;
    }
}
