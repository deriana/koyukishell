import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// One notification: picture, text, and what it offers to do.
Item {
    id: root

    required property var note
    property int lines: 1
    property string age: ""
    property bool mutable: false // offers to silence the app
    readonly property bool muted: Notifications.isMuted(note?.app ?? "")
    readonly property bool hovered: over.hovered

    implicitHeight: Math.max(Theme.px(62), column.implicitHeight + Theme.px(20))

    HoverHandler {
        id: over
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Notifications.open(root.note)
    }

    ColumnLayout {
        id: column

        anchors.verticalCenter: parent.verticalCenter
        x: Theme.px(10)
        width: parent.width - Theme.px(14)
        spacing: Theme.px(8)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            ClippingRectangle {
                Layout.alignment: Qt.AlignTop
                implicitWidth: Theme.px(40)
                implicitHeight: Theme.px(40)
                radius: Theme.radius(13)
                bottomLeftRadius: Theme.radius(4)
                color: root.note?.urgent ? Theme.alert : Theme.tint(0.12)

                Image {
                    id: picture

                    anchors.fill: parent
                    source: root.note?.picture ?? ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(width * 2, height * 2)
                    asynchronous: true
                    visible: status === Image.Ready
                }
                IconImage {
                    id: appIcon

                    anchors.centerIn: parent
                    implicitSize: Theme.px(24)
                    source: root.note?.icon ?? ""
                    visible: !picture.visible && source.toString() !== ""
                }
                Icon {
                    anchors.centerIn: parent
                    visible: !picture.visible && !appIcon.visible
                    name: root.note?.symbol ?? "bell"
                    size: 22
                    color: root.note?.urgent ? Theme.ink : Theme.text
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
                        text: root.note?.title ?? ""
                        size: 16
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    Label {
                        visible: text !== ""
                        text: root.age
                        size: 14
                        color: Theme.sub
                    }
                }
                Label {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: !root.note?.body ? "" : Config.notifications.bodies ? root.note.body : "Message hidden"
                    size: 14
                    color: Theme.sub
                    wrapMode: root.lines > 1 ? Text.Wrap : Text.NoWrap
                    maximumLineCount: root.lines
                    elide: Text.ElideRight
                }
            }
            IconButton {
                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: -Theme.px(8)
                visible: root.mutable && (root.note?.app ?? "") !== "" && (root.hovered || root.muted)
                icon: "bell"
                slashed: root.muted
                iconSize: 18
                iconColor: Theme.dim
                side: 34
                round: 12
                onClicked: Notifications.setMuted(root.note.app, !root.muted)
            }
            IconButton {
                Layout.alignment: Qt.AlignVCenter
                icon: "close"
                iconSize: 17
                iconColor: Theme.dim
                side: 34
                round: 12
                onClicked: Notifications.dismiss(root.note)
            }
        }

        Row {
            visible: (root.note?.actions.length ?? 0) > 0
            Layout.leftMargin: Theme.px(52)
            spacing: Theme.px(6)

            Repeater {
                model: root.note?.actions ?? []

                Cut {
                    id: action

                    required property var modelData

                    width: Math.min(Theme.px(130), name.implicitWidth + Theme.px(22))
                    height: Theme.px(32)
                    round: 11
                    tight: 4
                    color: Theme.tint(press.containsMouse ? 0.24 : 0.13)

                    Label {
                        id: name

                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - Theme.px(16))
                        text: action.modelData?.text ?? ""
                        size: 14
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: press

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifications.press(root.note, action.modelData)
                    }
                }
            }
        }
    }
}
