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
                    mutable: true
                    age: Notifications.ago(cell.modelData?.time ?? 0, clock.date.getTime())
                }
            }
        }

        // The silenced ones; a click lets one pop up again.
        Label {
            visible: Config.notifications.muted.length > 0
            Layout.topMargin: Theme.px(8)
            Layout.leftMargin: Theme.px(10)
            text: "No pop-ups from"
            size: 14
            color: Theme.sub
        }
        Flow {
            visible: Config.notifications.muted.length > 0
            Layout.fillWidth: true
            Layout.margins: Theme.px(8)
            Layout.topMargin: Theme.px(4)
            spacing: Theme.px(6)

            Repeater {
                model: Config.notifications.muted

                Cut {
                    id: chip

                    required property string modelData

                    width: Math.min(parent.width, chipRow.implicitWidth + Theme.px(22))
                    height: Theme.px(32)
                    round: 11
                    tight: 4
                    color: Theme.tint(chipArea.containsMouse ? 0.24 : 0.13)

                    Row {
                        id: chipRow

                        anchors.centerIn: parent
                        spacing: Theme.px(8)

                        Label {
                            width: Math.min(implicitWidth, Theme.px(240))
                            text: chip.modelData
                            size: 14
                            elide: Text.ElideRight
                        }
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "close"
                            size: 13
                            weight: 2.4
                            color: Theme.sub
                        }
                    }
                    MouseArea {
                        id: chipArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifications.setMuted(chip.modelData, false)
                    }
                }
            }
        }
    }
}
