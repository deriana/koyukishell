import QtQuick
import Quickshell.Widgets
import qs.config

// A slider over a run of colours. "value" goes from 0 to 1.
Item {
    id: root

    property real value: 0
    property list<color> colours: []

    signal moved(value: real)

    implicitHeight: Theme.px(40)

    ClippingRectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.px(16)
        radius: Theme.radius(8)
        color: "transparent"

        Row {
            anchors.fill: parent

            Repeater {
                model: Math.max(0, root.colours.length - 1)

                Rectangle {
                    required property int index

                    width: parent.width / (root.colours.length - 1)
                    height: parent.height
                    gradient: Gradient {
                        orientation: Gradient.Horizontal

                        GradientStop {
                            position: 0
                            color: root.colours[index]
                        }
                        GradientStop {
                            position: 1
                            color: root.colours[index + 1]
                        }
                    }
                }
            }
        }
    }

    Cut {
        x: (parent.width - width) * Math.max(0, Math.min(1, root.value))
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.px(24)
        height: Theme.px(24)
        round: 12
        tight: 4
        color: Theme.text
        border.width: Theme.px(3)
        border.color: Theme.solid
    }

    MouseArea {
        function set(at: real): void {
            root.moved(Math.max(0, Math.min(1, (at - Theme.px(12)) / (width - Theme.px(24)))));
        }

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: event => set(event.x)
        onPositionChanged: event => set(event.x)
    }
}
