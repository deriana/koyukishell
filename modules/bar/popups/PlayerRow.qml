import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// One music app: the head of the player list, or a choice in it.
Cut {
    id: root

    required property MprisPlayer player
    property bool clickable: true
    property bool current: false
    property bool detailed: false // also name the track
    property bool unfolds: false
    property bool unfolded: false
    readonly property color ink: current ? Theme.ink : Theme.text

    signal clicked

    Layout.fillWidth: true
    implicitHeight: Theme.px(detailed ? 48 : 34)
    round: 13
    tight: 4
    color: current ? Theme.accent : area.containsMouse ? Theme.tint(0.1) : Theme.tint(0)

    Behavior on color {
        ColorAnimation {
            duration: Theme.hover
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.px(10)
        anchors.rightMargin: Theme.px(10)
        spacing: Theme.px(10)

        IconImage {
            id: appIcon

            visible: source.toString() !== ""
            implicitSize: Theme.px(20)
            source: Players.iconFor(root.player)
        }
        Icon {
            visible: !appIcon.visible
            name: "music"
            size: 20
            color: root.ink
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Label {
                Layout.fillWidth: true
                text: root.player?.identity ?? ""
                color: root.ink
                elide: Text.ElideRight
            }
            Label {
                visible: root.detailed && text !== ""
                Layout.fillWidth: true
                text: root.player?.trackTitle ?? ""
                size: 14
                color: root.current ? Theme.ink2 : Theme.sub
                elide: Text.ElideRight
            }
        }
        Icon {
            visible: root.detailed && (root.player?.isPlaying ?? false)
            name: "speaker"
            size: 17
            color: root.ink
        }
        Icon {
            visible: root.unfolds
            name: "down"
            size: 18
            weight: 2.2
            color: Theme.accent
            rotation: root.unfolded ? 180 : 0

            Behavior on rotation {
                NumberAnimation {
                    duration: Theme.quick
                }
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
