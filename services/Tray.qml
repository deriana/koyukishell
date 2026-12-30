pragma Singleton

import QtQuick
import Quickshell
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

    function calling(item: var): bool {
        return item.status === Status.NeedsAttention;
    }
}
