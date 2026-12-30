import QtQuick
import qs.config

Rectangle {
    id: root

    property bool on: false

    signal flipped

    implicitWidth: Theme.px(50)
    implicitHeight: Theme.px(28)
    radius: Theme.radius(14)
    color: on ? Theme.accent : Theme.tint(0.26)
    opacity: enabled ? 1 : 0.45

    Behavior on color {
        ColorAnimation {
            duration: Theme.quick
        }
    }

    Cut {
        x: root.on ? parent.width - width - Theme.px(4) : Theme.px(4)
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.px(20)
        height: width
        round: 10
        tight: 3
        color: root.on ? Theme.ink : Theme.text

        Behavior on x {
            NumberAnimation {
                duration: Theme.quick
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.flipped()
    }
}
