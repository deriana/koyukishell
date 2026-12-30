import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

BarPopup {
    id: root

    readonly property MprisPlayer player: Players.active
    property bool choosing: false // the player list is unfolded
    readonly property real length: player?.lengthSupported ? player.length : 0

    onShownChanged: choosing = false

    // One picture behind all the cards; each shows its own piece.
    component Wash: CoverWash {
        property real from: 0 // where that card begins

        x: root.spanX - from
        width: root.spanWidth
        height: parent?.height ?? 0
        source: art.source
    }

    backdrop: Wash {
        from: root.cardX
    }

    sideWidth: 280
    sideShown: Config.sound.lyrics && player !== null
    sideBackdrop: Wash {
        from: root.sideX
    }
    side: Loader {
        anchors.fill: parent
        active: root.visible && root.sideReveal > 0
        source: "LyricsView.qml"
    }
    beforeShown: Config.sound.record && player !== null
    beforeBackdrop: Wash {
        from: root.beforeX
    }
    before: Loader {
        anchors.fill: parent
        active: root.visible && root.beforeReveal > 0
        source: "VinylView.qml"
    }

    // Players only report the position when asked.
    Timer {
        running: root.shown && (root.player?.isPlaying ?? false)
        interval: Config.sound.lyrics ? 150 : 500
        repeat: true
        triggeredOnStart: true
        onTriggered: root.player.positionChanged()
    }

    Label {
        visible: !root.player
        text: "Nothing playing"
        color: Theme.sub
    }

    Item {
        visible: root.player !== null
        width: parent.width
        height: visible ? controls.implicitHeight : 0

        ColumnLayout {
            id: controls

            width: parent.width
            spacing: 0

            // The app picker floats over this space, so opening it moves nothing.
            Item {
                Layout.fillWidth: true
                Layout.bottomMargin: Theme.px(12)
                implicitHeight: Theme.px(40)
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.minimumHeight: Theme.px(84)
                spacing: Theme.px(14)

                ClippingRectangle {
                    visible: !root.beforeShown // the record shows it already
                    implicitWidth: Theme.px(84)
                    implicitHeight: Theme.px(84)
                    radius: Theme.radius(20)
                    bottomLeftRadius: Theme.radius(6)
                    color: Theme.tint(0.12)

                    Icon {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        name: "music"
                        size: 34
                        color: Theme.dim
                    }
                    Image {
                        id: art

                        anchors.fill: parent
                        source: root.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: Theme.px(168)
                        asynchronous: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(3)

                    Label {
                        Layout.fillWidth: true
                        text: root.player?.trackTitle || root.player?.identity || ""
                        size: 16
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Label {
                        Layout.fillWidth: true
                        text: root.player?.trackArtist ?? ""
                        size: 14
                        color: Theme.sub
                        elide: Text.ElideRight
                    }
                }
            }

            SliderBar {
                id: seek

                Layout.fillWidth: true
                Layout.topMargin: Theme.px(13)
                enabled: root.length > 0 && (root.player?.canSeek ?? false)
                value: root.length > 0 ? root.player.position / root.length : 0
                step: root.length > 0 ? 5 / root.length : 0
                onReleased: value => root.player.position = value * root.length
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.px(2)

                Label {
                    text: Players.clock(seek.shown * root.length)
                    size: 14
                    color: Theme.sub
                }
                Item {
                    Layout.fillWidth: true
                }
                Label {
                    text: root.length > 0 ? Players.clock(root.length) : "Live"
                    size: 14
                    color: Theme.sub
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Theme.px(6)
                spacing: Theme.px(14)

                IconButton {
                    icon: "previous"
                    iconSize: 22
                    iconWeight: 2
                    side: 44
                    round: 15
                    enabled: root.player?.canGoPrevious ?? false
                    onClicked: root.player.previous()
                }
                Cut {
                    implicitWidth: Theme.px(64)
                    implicitHeight: Theme.px(46)
                    round: 18
                    tight: 6
                    color: playArea.containsMouse ? Qt.tint(Theme.accent, Theme.tint(0.16)) : Theme.accent

                    Icon {
                        anchors.centerIn: parent
                        name: root.player?.isPlaying ? "pause" : "play"
                        size: 24
                        weight: 3
                        color: Theme.ink
                    }
                    MouseArea {
                        id: playArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Players.toggle(root.player)
                    }
                }
                IconButton {
                    icon: "next"
                    iconSize: 22
                    iconWeight: 2
                    side: 44
                    round: 15
                    enabled: root.player?.canGoNext ?? false
                    onClicked: root.player.next()
                }
            }
        }

        IconButton {
            anchors.left: controls.left
            anchors.bottom: controls.bottom
            icon: "vinyl"
            iconSize: 20
            iconWeight: 2
            iconColor: lit ? Theme.accent : Theme.sub
            lit: Config.sound.record
            side: 44
            round: 15
            onClicked: {
                Config.sound.record = !Config.sound.record;
                Config.saveSoon();
            }
        }
        IconButton {
            anchors.right: controls.right
            anchors.bottom: controls.bottom
            icon: "lyrics"
            iconSize: 20
            iconWeight: 2
            iconColor: lit ? Theme.accent : Theme.sub
            lit: Config.sound.lyrics
            side: 44
            round: 15
            onClicked: {
                Config.sound.lyrics = !Config.sound.lyrics;
                Config.saveSoon();
            }
        }

        // A click beside the open picker only closes it.
        MouseArea {
            anchors.fill: parent
            enabled: root.choosing
            onClicked: root.choosing = false
        }

        // Which app this controls. The others unfold below it.
        ClippingRectangle {
            id: picker

            width: parent.width
            height: Theme.px(40) + (root.choosing ? others.implicitHeight + Theme.px(3) : 0)
            radius: Theme.radius(16)
            color: "transparent"

            // Unfolded it lies over the song, so then it is solid, with the same picture.
            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Theme.panel, 1)
                opacity: picker.height > Theme.px(41) ? 1 : 0

                Wash {
                    from: root.cardX + Theme.px(root.padding)
                    y: -Theme.px(root.padding)
                    height: root.cardHeight
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: Theme.tint(0.12)
                border.width: root.choosing ? Theme.px(2) : 0
                border.color: Theme.edge
            }

            Behavior on height {
                NumberAnimation {
                    duration: Theme.quick
                    easing.type: Easing.OutCubic
                }
            }

            PlayerRow {
                x: Theme.px(3)
                y: Theme.px(3)
                width: parent.width - Theme.px(6)
                player: root.player
                clickable: Players.all.length > 1
                unfolds: clickable
                unfolded: root.choosing
                onClicked: root.choosing = !root.choosing
            }

            Column {
                id: others

                x: Theme.px(3)
                y: Theme.px(40)
                width: parent.width - Theme.px(6)
                spacing: Theme.px(2)
                enabled: root.choosing
                opacity: root.choosing ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.quick
                    }
                }

                Repeater {
                    model: Players.all.filter(p => p !== root.player)

                    PlayerRow {
                        required property MprisPlayer modelData

                        width: others.width
                        player: modelData
                        detailed: true
                        onClicked: {
                            root.choosing = false;
                            Players.choose(modelData);
                        }
                    }
                }
            }
        }
    }
}
