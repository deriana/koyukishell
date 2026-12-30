import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.notifications

BarPopup {
    id: root

    align: "end"
    cardWidth: 364
    padding: 10
    onShownChanged: {
        Notifications.listOpen = shown;
        if (shown)
            for (const note of [...Notifications.toasts])
                note.popped = false;
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    ColumnLayout {
        width: parent.width
        spacing: Theme.px(2)

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.px(40)
            Layout.leftMargin: Theme.px(10)

            Label {
                Layout.fillWidth: true
                text: "Notifications"
                size: 17
            }
            Rectangle {
                visible: Notifications.items.length > 0
                implicitWidth: clearText.implicitWidth + Theme.px(24)
                implicitHeight: Theme.px(34)
                radius: Theme.radius(12)
                color: clearArea.containsMouse ? Theme.tint(0.16) : "transparent"

                Label {
                    id: clearText

                    anchors.centerIn: parent
                    text: "Clear all"
                    size: 14
                    color: Theme.accent
                }
                MouseArea {
                    id: clearArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notifications.clear()
                }
            }
        }

        Label {
            visible: Notifications.items.length === 0
            Layout.preferredHeight: Theme.px(44)
            Layout.leftMargin: Theme.px(10)
            text: "Nothing new"
            color: Theme.sub
        }

        ListView {
            id: list

            Layout.fillWidth: true
            implicitHeight: Math.min(contentHeight, Theme.px(460))
            visible: count > 0
            clip: true
            spacing: Theme.px(2)
            interactive: false
            pixelAligned: true
            model: ScriptModel {
                values: Notifications.items
            }

            WheelScroll {
                view: list
            }

            delegate: Cut {
                id: cell

                required property var modelData

                width: list.width
                height: row.implicitHeight
                round: 18
                tight: 6
                color: Theme.tint(row.hovered ? 0.1 : 0)

                NoteRow {
                    id: row

                    width: parent.width
                    note: cell.modelData
                    lines: 2
                    age: Notifications.ago(cell.modelData?.time ?? 0, clock.date.getTime())
                }
            }
        }
    }
}
