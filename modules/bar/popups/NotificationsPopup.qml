import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

BarPopup {
    id: root

    align: "end"
    cardWidth: 364
    padding: 10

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

        Repeater {
            model: Notifications.items.slice(0, 8)

            Cut {
                id: note

                required property var modelData

                Layout.fillWidth: true
                implicitHeight: Theme.px(62)
                round: 18
                tight: 6
                color: over.hovered ? Theme.tint(0.1) : "transparent"

                HoverHandler {
                    id: over
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.px(10)
                    anchors.rightMargin: Theme.px(4)
                    spacing: Theme.px(12)

                    Cut {
                        implicitWidth: Theme.px(40)
                        implicitHeight: Theme.px(40)
                        round: 13
                        tight: 4
                        color: Theme.tint(0.12)

                        Icon {
                            anchors.centerIn: parent
                            name: note.modelData.icon
                            size: 22
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            Label {
                                Layout.fillWidth: true
                                text: note.modelData.title
                                size: 16
                                elide: Text.ElideRight
                            }
                            Label {
                                text: Notifications.ago(note.modelData.time, clock.date.getTime())
                                size: 14
                                color: Theme.sub
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            text: note.modelData.body
                            size: 14
                            color: Theme.sub
                            elide: Text.ElideRight
                        }
                    }
                    IconButton {
                        icon: "close"
                        iconSize: 17
                        iconColor: Theme.dim
                        side: 34
                        round: 12
                        onClicked: Notifications.dismiss(note.modelData)
                    }
                }
            }
        }
    }
}
