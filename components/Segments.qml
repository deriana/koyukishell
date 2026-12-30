import QtQuick
import qs.config

// A few choices side by side, one of them in use.
Rectangle {
    id: root

    property list<var> options: [] // { id, name }
    property string current: ""

    signal picked(id: string)

    implicitWidth: row.implicitWidth + Theme.px(6)
    implicitHeight: Theme.px(40)
    radius: Theme.radius(14)
    color: Theme.field

    Row {
        id: row

        x: Theme.px(3)
        y: Theme.px(3)

        Repeater {
            model: root.options

            Cut {
                id: option

                required property var modelData
                readonly property bool on: modelData.id === root.current

                width: label.implicitWidth + Theme.px(24)
                height: Theme.px(34)
                round: 11
                tight: 4
                color: on ? Theme.accent : Theme.tint(area.containsMouse ? 0.1 : 0)

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.hover
                    }
                }

                Label {
                    id: label

                    anchors.centerIn: parent
                    text: option.modelData.name
                    size: 14
                    color: option.on ? Theme.ink : Theme.text
                }
                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(option.modelData.id)
                }
            }
        }
    }
}
