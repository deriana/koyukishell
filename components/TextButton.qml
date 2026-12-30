import QtQuick
import qs.config

Cut {
    id: root

    property string text: ""
    property bool primary: false
    property bool danger: false
    readonly property color ink: primary ? Theme.ink : danger ? Theme.alert : Theme.text

    signal clicked

    implicitWidth: label.implicitWidth + Theme.px(28)
    implicitHeight: Theme.px(38)
    opacity: enabled ? 1 : 0.45
    color: primary ? (area.containsMouse ? Qt.tint(Theme.accent, Theme.tint(0.16)) : Theme.accent) : Theme.tint(area.containsMouse ? 0.17 : 0.1)

    Behavior on color {
        ColorAnimation {
            duration: Theme.hover
        }
    }

    Label {
        id: label

        anchors.centerIn: parent
        text: root.text
        color: root.ink
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
