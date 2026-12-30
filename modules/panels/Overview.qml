import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

// Every workspace side by side, with what is open on each.
PanelWindow {
    id: root

    readonly property bool shown: Panels.open === "overview"
    property real reveal: shown ? 1 : 0
    property int selected: 1
    property var next: null // what to do once closed
    // One empty workspace is always on offer.
    readonly property list<int> spaces: {
        const list = [...Workspaces.shown];
        if (list.every(id => Workspaces.windowsOn(id).length > 0)) {
            let next = 1;
            while (list.includes(next))
                next++;
            list.push(next);
        }
        return list.sort((a, b) => a - b);
    }
    readonly property int columns: Math.min(5, spaces.length)
    readonly property int rows: Math.ceil(spaces.length / columns)
    readonly property real gap: Theme.px(26)
    readonly property real captions: Theme.px(64)
    readonly property real cardWidth: Math.min(Theme.px(330), (width - Theme.px(120) - (columns - 1) * gap) / columns, ((height - Theme.px(80) - (rows - 1) * gap) / rows - captions) * width / Math.max(1, height))
    readonly property real cardHeight: cardWidth * height / Math.max(1, width)

    // Hyprland gives focus back to the last window as this closes, and its
    // workspace with it, so going elsewhere has to wait until this is gone.
    function leave(then: var): void {
        next = then;
        Panels.close();
        after.start();
    }

    function go(id: int): void {
        if (id === Workspaces.active)
            Panels.close();
        else
            leave(() => Workspaces.go(id));
    }

    function step(by: int): void {
        const at = spaces.indexOf(selected) + by;
        selected = spaces[(at + spaces.length) % spaces.length];
    }

    screen: Panels.screen
    visible: shown || reveal > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "green-hour-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: if (shown) {
        selected = Workspaces.active;
        pointer.rest = null;
        Hyprland.refreshMonitors();
        Hyprland.refreshToplevels();
        keys.forceActiveFocus();
    }

    Timer {
        id: after

        interval: 40
        onTriggered: {
            const then = root.next;
            root.next = null;
            then?.();
        }
    }

    Behavior on reveal {
        enabled: root.next === null

        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    // Window places are only sent when asked for.
    Connections {
        target: Hyprland
        enabled: root.shown
        function onRawEvent(event: HyprlandEvent): void {
            if (/^(openwindow|closewindow|movewindow|changefloatingmode|fullscreen)$/.test(event.name))
                places.restart();
        }
    }
    Timer {
        id: places

        interval: 60
        onTriggered: Hyprland.refreshToplevels()
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.shade, 0.82)
        opacity: root.reveal
    }
    MouseArea {
        id: pointer

        // Opening under a resting pointer must not change the selection.
        property var rest: null

        function moved(at: point): bool {
            if (rest === null)
                rest = at;
            return Math.abs(at.x - rest.x) + Math.abs(at.y - rest.y) > 3;
        }

        anchors.fill: parent
        onClicked: Panels.close()
    }

    Item {
        id: keys

        focus: true
        Keys.onPressed: event => {
            const steps = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Backtab]: -1, [Qt.Key_Tab]: 1 };
            if (event.key === Qt.Key_Escape)
                Panels.close();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.go(root.selected);
            else if (event.key in steps)
                root.step(steps[event.key]);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                const at = root.spaces.indexOf(root.selected) + (event.key === Qt.Key_Down ? root.columns : -root.columns);
                if (at >= 0 && at < root.spaces.length)
                    root.selected = root.spaces[at];
            } else if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9)
                root.go(event.key === Qt.Key_0 ? 10 : event.key - Qt.Key_0);
            else
                return;
            event.accepted = true;
        }
    }

    Grid {
        id: grid

        anchors.centerIn: parent
        columns: root.columns
        spacing: root.gap
        opacity: root.reveal
        scale: 0.97 + 0.03 * root.reveal

        Repeater {
            model: ScriptModel {
                values: root.spaces
            }

            OverviewCard {
                required property int modelData

                workspace: modelData
                width: root.cardWidth
                height: root.cardHeight + root.captions
                previewHeight: root.cardHeight
                live: root.visible
                selected: modelData === root.selected
                onHovered: at => {
                    if (pointer.moved(at))
                        root.selected = modelData;
                }
                onPicked: root.go(modelData)
                onWindowPicked: address => root.leave(() => Workspaces.focusWindow(address))
            }
        }
    }
}
