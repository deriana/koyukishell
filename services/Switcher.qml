pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Switching between windows on every workspace, last used first.
Singleton {
    id: root

    property list<string> recent: [] // addresses
    property list<var> windows: []
    property int index: 0
    property bool busy: false
    property string chosen: ""

    function ordered(): list<var> {
        const place = w => {
            const at = recent.indexOf(w.address);
            // Not used since the shell started: after those that were, in Hyprland's order.
            return at >= 0 ? at : 1000 + (w.lastIpcObject.focusHistoryID ?? 1000);
        };
        return [...Hyprland.toplevels.values].filter(w => w.workspace && w.wayland).sort((a, b) => place(a) - place(b));
    }

    function note(): void {
        const address = Hyprland.activeToplevel?.address;
        if (address)
            recent = [address, ...recent.filter(a => a !== address)].slice(0, 100);
    }

    // The first press starts it, on the window used before this one.
    function step(by: int): void {
        if (!busy) {
            note();
            windows = ordered();
            if (windows.length === 0)
                return;
            busy = true;
            const here = Hyprland.activeToplevel && windows[0] === Hyprland.activeToplevel;
            index = here ? (by + windows.length) % windows.length : 0;
            // A quick tap switches without showing anything.
            wait.restart();
        } else if (windows.length > 0) {
            index = (index + by + windows.length) % windows.length;
        }
    }

    function finish(): void {
        if (!busy)
            return;
        const window = windows[index];
        const open = Panels.open === "switcher";
        stop();
        if (!window)
            return;
        chosen = window.address;
        // Closing the panel gives focus back to the last window first.
        after.interval = open ? 40 : 1;
        after.restart();
    }

    function stop(): void {
        wait.stop();
        busy = false;
        if (Panels.open === "switcher")
            Panels.close();
    }

    // On the way to another workspace, windows there can have focus for a moment.
    Timer {
        id: settle

        interval: 100
        onTriggered: root.note()
    }
    Timer {
        id: wait

        interval: 120
        onTriggered: Panels.show("switcher")
    }
    Timer {
        id: after

        onTriggered: Workspaces.focusWindow(root.chosen)
    }

    Connections {
        target: Hyprland
        function onActiveToplevelChanged(): void {
            settle.restart();
        }
    }
    // One that closes while choosing leaves the row.
    Connections {
        target: Hyprland.toplevels
        function onValuesChanged(): void {
            if (!root.busy)
                return;
            const left = root.windows.filter(w => Hyprland.toplevels.values.includes(w));
            if (left.length === root.windows.length)
                return;
            root.windows = left;
            root.index = Math.max(0, Math.min(root.index, left.length - 1));
            if (left.length === 0)
                root.stop();
        }
    }
    Connections {
        target: Panels
        function onOpenChanged(): void {
            if (root.busy && Panels.open !== "" && Panels.open !== "switcher")
                root.stop();
        }
    }
}
