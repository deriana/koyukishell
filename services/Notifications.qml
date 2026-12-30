pragma Singleton

import QtQuick
import Quickshell

// The notification list. For now it only holds samples in the test session:
// one program at a time can receive notifications, and that is still Caelestia.
Singleton {
    id: root

    property list<var> items: []

    function dismiss(item: var): void {
        items = items.filter(n => n.id !== item.id);
    }

    function clear(): void {
        items = [];
    }

    function ago(time: real, now: real): string {
        const minutes = Math.floor((now - time) / 60000);
        return minutes < 1 ? "now" : minutes < 60 ? minutes + "m" : minutes < 1440 ? Math.floor(minutes / 60) + "h" : Math.floor(minutes / 1440) + "d";
    }

    function addSamples(): void {
        const now = Date.now();
        items = [
            { id: 1, title: "Rin", body: "New wallpaper looks great", time: now - 2 * 60000, icon: "chat" },
            { id: 2, title: "Screenshot saved", body: "~/Pictures/1824.png", time: now - 12 * 60000, icon: "picture" },
            { id: 3, title: "28 updates", body: "Packages are ready", time: now - 60 * 60000, icon: "package" }
        ];
    }

    Connections {
        target: Session
        function onNestedChanged(): void {
            if (Session.nested)
                root.addSamples();
        }
    }

    Component.onCompleted: if (Session.nested)
        addSamples()
}
