import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// What plays, on the lock screen: the song, its buttons, and the line that is sung.
ClippingRectangle {
    id: root

    readonly property MprisPlayer player: Players.active
    readonly property bool plays: player?.isPlaying ?? false
    readonly property bool sings: Config.lock.lyrics && Config.sound.lyrics && plays && !Idle.dark && !Lock.leaving
    readonly property bool words: sings && Lyrics.timed
    readonly property int line: words ? Lyrics.indexAt(player?.position ?? 0) : -1

    implicitHeight: column.implicitHeight + Theme.px(28)
    radius: Theme.radius(26)
    bottomLeftRadius: Theme.radius(8)
    color: Theme.panel

    // Counts as one that shows the lyrics, for as long as it does.
    Loader {
        active: root.sings
        sourceComponent: Item {
            Component.onCompleted: Lyrics.viewers++
            Component.onDestruction: Lyrics.viewers--
        }
    }

    // Players only report the position when asked.
    Timer {
        running: root.plays && !Idle.dark
        interval: root.words ? 200 : 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.player.positionChanged()
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    CoverWash {
        anchors.fill: parent
        source: art.source
    }

    Column {
        id: column

        x: Theme.px(14)
        y: x
        width: parent.width - x * 2
        spacing: Theme.px(11)

        RowLayout {
            width: parent.width
            spacing: Theme.px(12)

            ClippingRectangle {
                implicitWidth: Theme.px(64)
                implicitHeight: Theme.px(64)
                radius: Theme.radius(16)
                bottomLeftRadius: Theme.radius(5)
                color: Theme.tint(0.12)

                Icon {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    name: "music"
                    size: 28
                    color: Theme.dim
                }
                Image {
                    id: art

                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: Theme.px(128)
                    asynchronous: true
                }
            }

            Column {
                Layout.fillWidth: true
                spacing: Theme.px(2)

                Label {
                    width: parent.width
                    text: Lyrics.tidy(root.player?.trackTitle ?? "")
                    size: 16
                    elide: Text.ElideRight
                }
                Label {
                    width: parent.width
                    visible: text !== ""
                    text: Lyrics.tidy(root.player?.trackArtist ?? "")
                    size: 14
                    color: Theme.sub
                    elide: Text.ElideRight
                }
            }

            Row {
                IconButton {
                    icon: "previous"
                    iconWeight: 2
                    side: 36
                    enabled: root.player?.canGoPrevious ?? false
                    onClicked: root.player.previous()
                }
                IconButton {
                    icon: root.plays ? "pause" : "play"
                    iconSize: 24
                    iconWeight: 2.6
                    iconColor: Theme.accent
                    side: 40
                    onClicked: Players.toggle(root.player)
                }
                IconButton {
                    icon: "next"
                    iconWeight: 2
                    side: 36
                    enabled: root.player?.canGoNext ?? false
                    onClicked: root.player.next()
                }
            }
        }

        Rectangle {
            width: parent.width
            height: Theme.px(4)
            radius: height / 2
            visible: root.player?.lengthSupported ?? false
            color: Theme.tint(0.22)

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1)))
                height: parent.height
                radius: parent.radius
                color: Theme.accent
            }
        }

        // The line that is sung, and the one after it.
        Column {
            width: parent.width
            visible: root.words
            spacing: Theme.px(3)

            Label {
                width: parent.width
                text: Lyrics.lines[root.line]?.text || "♪"
                size: 15
                color: Theme.accent
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }
            Label {
                width: parent.width
                text: Lyrics.lines[root.line + 1]?.text || " "
                size: 13
                color: Theme.sub
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
