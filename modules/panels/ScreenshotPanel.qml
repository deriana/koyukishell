import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

// The frozen screen with a frame on it: drag a new one, move it, or pull a corner.
PanelWindow {
    id: root

    readonly property bool shown: Panels.open === "screenshot"
    property string mode: "area" // area, window, screen
    property rect area: Qt.rect(0, 0, 0, 0)
    property bool kept: false // the picture is still needed after closing
    // Pixels in the picture for each one here; a scaled screen has more, or fewer.
    readonly property real density: picture.status === Image.Ready ? picture.implicitWidth / width : 1

    function within(r: rect): rect {
        const x = Math.max(0, r.x), y = Math.max(0, r.y);
        return Qt.rect(x, y, Math.min(width, r.x + r.width) - x, Math.min(height, r.y + r.height) - y);
    }

    function setMode(to: string): void {
        mode = to;
        if (to === "area")
            area = Qt.rect(width / 4, height / 4, width / 2, height / 2);
        else if (to === "window" && Screenshot.windows.length > 0)
            area = within(Screenshot.windows[0]);
        else
            area = Qt.rect(0, 0, width, height);
    }

    function finish(save: bool): void {
        if (area.width < 8 || area.height < 8)
            return;
        const x = Math.round(area.x * density), y = Math.round(area.y * density);
        Screenshot.take(Qt.rect(x, y, Math.round((area.x + area.width) * density) - x, Math.round((area.y + area.height) * density) - y), save);
        kept = true;
        Panels.close();
    }

    function record(): void {
        if (area.width < 32 || area.height < 32)
            return;
        Recorder.start(Qt.rect(area.x + screen.x, area.y + screen.y, area.width, area.height), Screenshot.sound);
        Panels.close();
    }

    screen: Panels.screen
    visible: shown
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "green-hour-screenshot"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: {
        if (shown) {
            kept = false;
            picture.source = "file://" + Screenshot.frozen;
            setMode(Screenshot.video ? "screen" : "area");
            keys.forceActiveFocus();
        } else {
            picture.source = "";
            if (!kept)
                Screenshot.forget();
        }
    }
    onWidthChanged: if (shown)
        setMode(mode)

    Image {
        id: picture

        anchors.fill: parent
        cache: false
        smooth: false
    }

    // Everything outside the frame is dimmed.
    Repeater {
        model: 4 // above, below, left, right

        Rectangle {
            required property int index
            readonly property rect a: root.area

            x: index === 3 ? a.x + a.width : 0
            y: index === 0 ? 0 : index === 1 ? a.y + a.height : a.y
            width: index < 2 ? root.width : index === 2 ? a.x : root.width - a.x - a.width
            height: index === 0 ? a.y : index === 1 ? root.height - a.y - a.height : a.height
            color: Qt.alpha(Theme.shade, 0.62)
        }
    }

    Item {
        id: keys

        focus: true
        Keys.onPressed: event => {
            const far = event.modifiers & Qt.ShiftModifier ? 1 : 10;
            const steps = { [Qt.Key_Left]: [-far, 0], [Qt.Key_Right]: [far, 0], [Qt.Key_Up]: [0, -far], [Qt.Key_Down]: [0, far] };
            if (event.key === Qt.Key_Escape)
                Panels.close();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                Screenshot.video ? root.record() : root.finish(true);
            else if (!Screenshot.video && event.key === Qt.Key_C && event.modifiers & Qt.ControlModifier)
                root.finish(false);
            else if (event.key in steps && root.mode === "area")
                root.area = Qt.rect(Math.max(0, Math.min(root.width - root.area.width, root.area.x + steps[event.key][0])), Math.max(0, Math.min(root.height - root.area.height, root.area.y + steps[event.key][1])), root.area.width, root.area.height);
            else
                return;
            event.accepted = true;
        }
    }

    MouseArea {
        id: drag

        property point start
        property rect before
        property bool moving: false

        // Which corner is under the pointer: "lt", "rt", "lb", "rb" or none.
        function corner(x: real, y: real): string {
            const a = root.area, near = Theme.px(16);
            const across = Math.abs(x - a.x) < near ? "l" : Math.abs(x - a.x - a.width) < near ? "r" : "";
            const down = Math.abs(y - a.y) < near ? "t" : Math.abs(y - a.y - a.height) < near ? "b" : "";
            return across && down ? across + down : "";
        }

        function inside(x: real, y: real): bool {
            const a = root.area;
            return x > a.x && x < a.x + a.width && y > a.y && y < a.y + a.height;
        }

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: {
            if (root.mode !== "area")
                return Qt.PointingHandCursor;
            const at = pressed ? "" : corner(mouseX, mouseY);
            return at === "lt" || at === "rb" ? Qt.SizeFDiagCursor : at ? Qt.SizeBDiagCursor : (pressed ? moving : inside(mouseX, mouseY)) ? Qt.SizeAllCursor : Qt.CrossCursor;
        }
        onPressed: event => {
            if (root.mode !== "area")
                return;
            const at = corner(event.x, event.y), a = root.area;
            before = a;
            moving = !at && inside(event.x, event.y);
            // A corner is pulled away from the one across from it.
            start = at ? Qt.point(at[0] === "l" ? a.x + a.width : a.x, at[1] === "t" ? a.y + a.height : a.y) : Qt.point(event.x, event.y);
        }
        onPositionChanged: event => {
            const x = Math.max(0, Math.min(width, event.x)), y = Math.max(0, Math.min(height, event.y));
            if (root.mode === "window") {
                const under = Screenshot.windows.find(r => x >= r.x && x < r.x + r.width && y >= r.y && y < r.y + r.height);
                if (under)
                    root.area = root.within(under);
            } else if (root.mode === "area" && pressed) {
                root.area = moving ? Qt.rect(Math.max(0, Math.min(width - before.width, before.x + x - start.x)), Math.max(0, Math.min(height - before.height, before.y + y - start.y)), before.width, before.height) : Qt.rect(Math.min(x, start.x), Math.min(y, start.y), Math.abs(x - start.x), Math.abs(y - start.y));
            }
        }
    }

    Rectangle {
        x: root.area.x
        y: root.area.y
        width: root.area.width
        height: root.area.height
        color: "transparent"
        border.width: 2
        border.color: Theme.accent

        Repeater {
            model: root.mode === "area" ? 4 : 0

            // Rounded outward, tight on the inside.
            Rectangle {
                required property int index
                readonly property bool atRight: index % 2 === 1
                readonly property bool atLow: index > 1

                x: (atRight ? parent.width : 0) - width / 2
                y: (atLow ? parent.height : 0) - height / 2
                width: Theme.px(18)
                height: width
                radius: Theme.radius(9)
                topLeftRadius: Theme.radius(atRight && atLow ? 3 : 9)
                topRightRadius: Theme.radius(!atRight && atLow ? 3 : 9)
                bottomLeftRadius: Theme.radius(atRight && !atLow ? 3 : 9)
                bottomRightRadius: Theme.radius(!atRight && !atLow ? 3 : 9)
                color: Theme.accent
            }
        }

        Cut {
            x: 0
            y: root.area.y > Theme.px(48) ? -Theme.px(44) : Theme.px(12)
            width: size.implicitWidth + Theme.px(24)
            height: Theme.px(32)
            round: 11
            tight: 4
            color: Theme.solid

            Label {
                id: size

                anchors.centerIn: parent
                text: `${Math.round(root.area.width * root.density)} × ${Math.round(root.area.height * root.density)}`
            }
        }
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.px(36)
        width: tools.implicitWidth + Theme.px(20)
        height: Theme.px(64)
        radius: Theme.radius(24)
        color: Theme.solid
        border.width: Theme.dark ? 0 : 1
        border.color: Theme.tint(0.16)
        // Out of the way while dragging past it.
        opacity: drag.pressed && root.mode === "area" ? 0.25 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.hover
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        Row {
            id: tools

            anchors.centerIn: parent
            spacing: Theme.px(10)

            Segments {
                anchors.verticalCenter: parent.verticalCenter
                options: [{ id: "area", name: "Area" }, { id: "window", name: "Window" }, { id: "screen", name: "Screen" }]
                current: root.mode
                onPicked: id => root.setMode(id)
            }
            TextButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: !Screenshot.video
                text: "Copy"
                onClicked: root.finish(false)
            }
            TextButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: !Screenshot.video
                text: "Save"
                primary: true
                onClicked: root.finish(true)
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Screenshot.video
                icon: "speaker"
                iconSize: 21
                iconColor: Screenshot.sound ? Theme.text : Theme.dim
                slashed: !Screenshot.sound
                onClicked: Screenshot.sound = !Screenshot.sound
            }
            TextButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Screenshot.video
                text: "Record"
                primary: true
                onClicked: root.record()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: !Recorder.recording
                icon: Screenshot.video ? "picture" : "record"
                iconSize: 21
                onClicked: Screenshot.video = !Screenshot.video
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                iconSize: 19
                onClicked: Panels.close()
            }
        }
    }
}
