import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

// What a right click on the wallpaper opens, where the pointer is.
PanelWindow {
    id: root

    readonly property bool shown: Panels.open === "desktop"
    property real reveal: shown ? 1 : 0
    property int at: -1 // the row the keyboard is on
    readonly property list<var> rows: [
        { icon: "terminal", name: "Terminal", keys: "Super T", run: () => Quickshell.execDetached([Defaults.terminal]) },
        { icon: "folder", name: "Files", keys: "Super E", run: () => Quickshell.execDetached(["xdg-open", Quickshell.env("HOME")]) },
        { icon: "apps", name: "All apps", keys: "Super", run: () => Panels.show("launcher") },
        null,
        { icon: "picture", name: "Wallpaper", keys: "Super Shift W", run: () => Panels.show("wallpaper") },
        { icon: "display", name: "Display", keys: "", run: () => Settings.show("Display") },
        { icon: "sliders", name: "Settings", keys: "Super I", run: () => Settings.show() },
        null,
        { icon: "grid", name: "Screenshot", keys: "Print", run: () => Screenshot.start(false) },
        { icon: "lock", name: "Lock", keys: "Super L", run: () => Lock.lock() }
    ]

    function pick(row: var): void {
        Panels.close();
        row.run();
    }
    function step(by: int): void {
        let next = at;
        do
            next = (next + by + rows.length + (next < 0 && by < 0 ? 1 : 0)) % rows.length;
        while (!rows[next]);
        at = next;
    }

    screen: Panels.screen
    visible: shown || reveal > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "koyuki-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: GlassRegion {
        card: card
        on: root.reveal > 0.5
    }
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: if (shown)
        at = -1

    Behavior on reveal {
        NumberAnimation {
            duration: root.shown ? 140 : 90
            easing.type: Easing.OutCubic
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Panels.close()
    }

    Rectangle {
        id: card

        // Beside the pointer, on the side where there is room.
        readonly property bool leftward: Panels.at.x + width + Theme.px(12) > root.width
        readonly property bool upward: Panels.at.y + height + Theme.px(12) > root.height

        x: Math.max(Theme.px(12), leftward ? Panels.at.x - width : Panels.at.x)
        y: Math.max(Theme.px(12), upward ? Panels.at.y - height : Panels.at.y)
        width: Theme.px(280)
        height: list.implicitHeight + Theme.px(16)
        radius: Theme.radius(20)
        topLeftRadius: Theme.radius(leftward || upward ? 20 : 6)
        color: Theme.panel
        border.width: Theme.dark ? 0 : 1
        border.color: Theme.tint(0.16)
        opacity: root.reveal
        scale: 0.96 + 0.04 * root.reveal
        transformOrigin: leftward ? (upward ? Item.BottomRight : Item.TopRight) : upward ? Item.BottomLeft : Item.TopLeft
        focus: true

        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape)
                Panels.close();
            else if ([Qt.Key_Down, Qt.Key_Tab].includes(event.key))
                root.step(1);
            else if ([Qt.Key_Up, Qt.Key_Backtab].includes(event.key))
                root.step(-1);
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key) && root.at >= 0)
                root.pick(root.rows[root.at]);
        }

        Column {
            id: list

            x: Theme.px(8)
            y: Theme.px(8)
            width: parent.width - x * 2

            Repeater {
                model: root.rows.length

                Item {
                    id: entry

                    required property int index
                    readonly property var row: root.rows[index]
                    readonly property bool on: root.at === index

                    width: list.width
                    height: Theme.px(row ? 40 : 13)

                    Rectangle {
                        visible: !entry.row
                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.px(10)
                        width: parent.width - x * 2
                        height: 1
                        color: Theme.tint(0.16)
                    }
                    Cut {
                        visible: entry.row !== null
                        anchors.fill: parent
                        round: 13
                        color: entry.on ? Theme.accent : "transparent"

                        Icon {
                            id: glyph

                            anchors.verticalCenter: parent.verticalCenter
                            x: Theme.px(12)
                            name: entry.row?.icon ?? ""
                            size: 19
                            color: entry.on ? Theme.ink : Theme.accent
                        }
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Theme.px(42)
                            text: entry.row?.name ?? ""
                            color: entry.on ? Theme.ink : Theme.text
                        }
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.px(12)
                            text: entry.row?.keys ?? ""
                            size: 12
                            color: entry.on ? Theme.ink2 : Theme.dim
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: entry.row !== null
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: root.at = entry.index
                        onExited: if (root.at === entry.index)
                            root.at = -1
                        onClicked: root.pick(entry.row)
                    }
                }
            }
        }
    }
}
