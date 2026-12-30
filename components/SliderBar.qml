import QtQuick
import qs.config

// A thin track with a small cut thumb. Reports moves; the owner sets the value.
Item {
    id: root

    property real value: 0 // 0 to 1
    property real step: 0.05
    property bool wheels: true // off where the wheel scrolls a page
    readonly property bool dragging: mouse.pressed
    // Follows the pointer while dragging, so a slow device does not make it jump.
    property real held: 0
    readonly property real shown: Math.max(0, Math.min(1, dragging ? held : value))

    signal moved(real value)
    signal released(real value)

    implicitHeight: Theme.px(20)
    opacity: enabled ? 1 : 0.45

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.px(6)
        radius: Theme.radius(3)
        color: Theme.tint(0.22)

        Rectangle {
            width: thumb.x + thumb.width / 2
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }
    }

    Cut {
        id: thumb

        anchors.verticalCenter: parent.verticalCenter
        x: root.shown * (root.width - width)
        width: Theme.px(14)
        height: width
        round: 7
        tight: 2
        color: Theme.text
    }

    MouseArea {
        id: mouse

        function at(px: real): real {
            return Math.max(0, Math.min(1, (px - thumb.width / 2) / (width - thumb.width)));
        }

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: event => {
            root.held = at(event.x);
            root.moved(root.held);
        }
        onPositionChanged: event => {
            root.held = at(event.x);
            root.moved(root.held);
        }
        onReleased: root.released(root.held)
        onWheel: wheel => {
            wheel.accepted = root.wheels;
            if (!root.wheels || Touch.lifted(wheel.angleDelta))
                return;
            const next = Math.max(0, Math.min(1, root.value + root.step * wheel.angleDelta.y / 120));
            root.moved(next);
            root.released(next);
        }
    }
}
