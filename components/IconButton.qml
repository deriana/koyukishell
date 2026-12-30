import QtQuick
import qs.config

Rectangle {
    id: root

    property alias icon: glyph.name
    property alias iconSize: glyph.size
    property alias iconWeight: glyph.weight
    property alias slashed: glyph.slashed
    property alias iconColor: glyph.color
    property real side: 38
    property real round: 13
    property bool lit: false // it turns something on, and that is on

    signal clicked

    implicitWidth: Theme.px(side)
    implicitHeight: Theme.px(side)
    radius: Theme.radius(round)
    color: mouse.containsMouse && enabled ? Theme.tint(0.16) : Theme.tint(lit ? 0.09 : 0)
    opacity: enabled ? 1 : 0.45

    Behavior on color {
        ColorAnimation {
            duration: Theme.hover
        }
    }

    Icon {
        id: glyph

        anchors.centerIn: parent
        name: ""
        size: 20
        weight: 2.2
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
