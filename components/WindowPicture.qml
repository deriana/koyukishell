import QtQuick
import Quickshell.Wayland

// A live picture of a window. A recording ends without a word when the window
// changes size, so this begins again then, and when it has nothing to show.
ScreencopyView {
    id: root

    required property var window // from Hyprland.toplevels
    property bool active: false
    readonly property string measure: `${window?.lastIpcObject.size}`

    captureSource: active && !again.running ? window?.wayland ?? null : null
    live: true

    onMeasureChanged: if (active)
        again.restart()

    Timer {
        id: again

        interval: 300
    }
    Timer {
        interval: 500
        repeat: true
        running: root.active && !root.hasContent && !again.running
        onTriggered: again.restart()
    }
}
