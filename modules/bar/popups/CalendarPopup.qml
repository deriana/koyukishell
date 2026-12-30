import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

BarPopup {
    id: root

    property int shift: 0 // months away from this one
    readonly property date today: clock.date
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() + 6) % 7 // weeks start on Monday
    readonly property int size: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()

    onShownChanged: shift = 0

    SystemClock {
        id: clock

        precision: SystemClock.Hours
    }

    ColumnLayout {
        width: parent.width
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(-4)
            Layout.preferredHeight: Theme.px(44)

            IconButton {
                icon: "left"
                iconColor: Theme.accent
                onClicked: root.shift--
            }
            Item {
                Layout.fillWidth: true
            }
            Rectangle {
                implicitWidth: title.implicitWidth + Theme.px(28)
                implicitHeight: Theme.px(38)
                radius: Theme.radius(13)
                color: back.containsMouse ? Theme.tint(0.16) : "transparent"

                Label {
                    id: title

                    anchors.centerIn: parent
                    text: Qt.formatDate(root.first, "MMMM yyyy")
                    size: 17
                }
                MouseArea {
                    id: back

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shift = 0
                }
            }
            Item {
                Layout.fillWidth: true
            }
            IconButton {
                icon: "right"
                iconColor: Theme.accent
                onClicked: root.shift++
            }
        }

        Grid {
            id: grid

            readonly property real cell: width / 7

            Layout.fillWidth: true
            columns: 7
            rowSpacing: Theme.px(2)

            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                Label {
                    required property string modelData
                    required property int index

                    width: grid.cell
                    height: Theme.px(28)
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    size: 14
                    color: index > 4 ? Theme.alert : Theme.sub
                }
            }

            Repeater {
                model: Math.ceil((root.lead + root.size) / 7) * 7

                Item {
                    id: day

                    required property int index
                    readonly property date when: new Date(root.first.getFullYear(), root.first.getMonth(), 1 - root.lead + index)
                    readonly property bool current: when.toDateString() === root.today.toDateString()

                    width: grid.cell
                    height: Theme.px(34)

                    Cut {
                        anchors.centerIn: parent
                        width: Theme.px(40)
                        height: Theme.px(34)
                        round: 13
                        tight: 4
                        color: day.current ? Theme.accent : "transparent"
                    }
                    Label {
                        anchors.centerIn: parent
                        text: day.when.getDate()
                        color: day.current ? Theme.ink : day.when.getMonth() !== root.first.getMonth() ? Theme.dim : day.index % 7 > 4 ? Theme.alert : Theme.text
                    }
                }
            }
        }
    }
}
