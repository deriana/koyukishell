import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// Every workspace side by side, with what is open on each.
PanelWindow {
    id: root

    readonly property bool shown: Panels.open === "overview"
    property real reveal: shown ? 1 : 0
    property int selected: 1
    property var held: null // the window being dragged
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

    function carry(window: var, at: point): void {
        held = window;
        ghost.x = at.x - ghost.width / 2;
        ghost.y = at.y - ghost.height / 2;
        const inside = grid.mapFromItem(null, at.x, at.y);
        const card = grid.childAt(inside.x, inside.y);
        if (card?.workspace)
            selected = card.workspace;
        else
            selected = window.workspace?.id ?? selected;
    }

    function drop(done: bool): void {
        const window = held;
        held = null;
        if (done && window && window.workspace?.id !== selected)
            Workspaces.moveWindow(window.address, selected);
    }

    function step(by: int): void {
        const at = spaces.indexOf(selected) + by;
        selected = spaces[(at + spaces.length) % spaces.length];
    }

    screen: Panels.screen
    visible: shown || reveal > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "koyuki-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: if (shown) {
        held = null;
        selected = Workspaces.active;
        pointer.rest = null;
        pointer.ready = false;
        settle.restart();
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

        // Two fingers on a touchpad, or the wheel, move the selection.
        property real gone: 0
        property bool ready: false // not until the swipe that opened this is over

        anchors.fill: parent
        onClicked: Panels.close()
        onWheel: event => {
            if (Touch.lifted(event.angleDelta))
                return;
            settle.restart();
            if (!ready)
                return;
            const x = event.angleDelta.x, y = event.angleDelta.y;
            const by = Math.abs(x) > Math.abs(y) ? x : y;
            // A wheel sends whole notches of 120, a touchpad many small parts.
            const far = Math.abs(by) >= 120 ? 120 : 200;
            gone = gone * by < 0 ? by : gone + by;
            if (Math.abs(gone) >= far) {
                root.step(gone < 0 ? 1 : -1);
                gone = 0;
            }
        }
    }

    Timer {
        id: settle

        interval: 250
        onTriggered: {
            pointer.gone = 0;
            pointer.ready = true;
        }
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
                onWindowDragged: (window, at) => root.carry(window, at)
                onWindowDropped: done => root.drop(done)
                onWindowPicked: address => root.leave(() => Workspaces.focusWindow(address))
            }
        }
    }

    // Follows the pointer while a window is dragged.
    Rectangle {
        id: ghost

        readonly property string appId: root.held?.wayland?.appId ?? ""

        visible: root.held !== null
        width: ghostRow.implicitWidth + Theme.px(28)
        height: Theme.px(48)
        radius: Theme.radius(16)
        bottomLeftRadius: Theme.radius(5)
        color: Theme.solid
        border.width: Theme.px(2)
        border.color: Theme.accent

        Row {
            id: ghostRow

            anchors.centerIn: parent
            spacing: Theme.px(10)

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.px(24)
                source: Apps.iconOf(ghost.appId)
                visible: source.toString() !== ""
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: Apps.nameOf(ghost.appId)
            }
        }
    }
}
