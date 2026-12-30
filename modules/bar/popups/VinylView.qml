import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// The cover as a record that turns while the song plays, in a ring of sound. Below
// it are the volume of the app and, where it has them, shuffle and repeat.
Item {
    id: root

    readonly property MprisPlayer player: Players.active
    readonly property bool plays: player?.isPlaying ?? false
    readonly property var streams: Audio.streamsOf(player)
    readonly property real side: Math.min(width, height - extras.height - Theme.px(10))
    readonly property real disc: side - Theme.px(48)

    Component.onCompleted: Visualizer.viewers++
    Component.onDestruction: Visualizer.viewers--

    Item {
        id: record

        anchors.horizontalCenter: parent.horizontalCenter
        width: root.side
        height: root.side

        // The same levels on the left and on the right, low notes at the bottom.
        Repeater {
            model: Visualizer.bars * 2

            Item {
                id: ray

                required property int index
                readonly property int note: index < Visualizer.bars ? index : Visualizer.bars * 2 - 1 - index

                anchors.fill: parent
                rotation: 180 + (index + 0.5) * 180 / Visualizer.bars

                Rectangle {
                    x: (parent.width - width) / 2
                    y: Theme.px(18) - height
                    width: Theme.px(3)
                    height: Theme.px(3 + 15 * Math.min(1, Visualizer.level(ray.note)))
                    radius: width / 2
                    antialiasing: true
                    color: Theme.accent
                    opacity: 0.85
                }
            }
        }

        Rectangle {
            id: plate

            anchors.centerIn: parent
            width: root.disc
            height: width
            radius: width / 2
            color: "#16161a"
            antialiasing: true

            Repeater {
                model: 4

                Rectangle {
                    required property int index

                    anchors.centerIn: parent
                    width: plate.width * (0.94 - index * 0.07)
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.07)
                    antialiasing: true
                }
            }

            // Light on the grooves. It stays where it is while the record turns.
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: -1
                    fillGradient: ConicalGradient {
                        centerX: plate.width / 2
                        centerY: plate.height / 2
                        angle: 20

                        GradientStop { position: 0; color: "#00ffffff" }
                        GradientStop { position: 0.12; color: "#26ffffff" }
                        GradientStop { position: 0.24; color: "#00ffffff" }
                        GradientStop { position: 0.5; color: "#00ffffff" }
                        GradientStop { position: 0.62; color: "#26ffffff" }
                        GradientStop { position: 0.74; color: "#00ffffff" }
                        GradientStop { position: 1; color: "#00ffffff" }
                    }

                    PathAngleArc {
                        centerX: plate.width / 2
                        centerY: plate.height / 2
                        radiusX: plate.width / 2
                        radiusY: radiusX
                        sweepAngle: 360
                    }
                }
            }

            ClippingRectangle {
                anchors.centerIn: parent
                width: plate.width * 0.66
                height: width
                radius: width / 2
                color: Theme.accent
                antialiasing: true

                Icon {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    name: "music"
                    size: 34
                    color: Theme.ink
                }
                Image {
                    id: cover

                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    sourceSize.width: 320
                    fillMode: Image.PreserveAspectCrop
                    retainWhileLoading: true
                    asynchronous: true
                    smooth: true
                    mipmap: true

                    // Inside the round cut, so that its edge stays smooth.
                    NumberAnimation on rotation {
                        from: 0
                        to: 360
                        duration: 14000
                        loops: Animation.Infinite
                        paused: !root.plays
                    }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: Theme.px(12)
                height: width
                radius: width / 2
                color: "#16161a"
                border.width: Theme.px(2)
                border.color: Qt.rgba(1, 1, 1, 0.35)
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Players.toggle(root.player)
            }
        }
    }

    RowLayout {
        id: extras

        anchors.bottom: parent.bottom
        width: parent.width
        height: Theme.px(38)
        spacing: Theme.px(6)

        IconButton {
            visible: (root.player?.shuffleSupported ?? false) && root.player.canControl
            icon: "shuffle"
            lit: root.player?.shuffle ?? false
            iconColor: lit ? Theme.accent : Theme.sub
            onClicked: root.player.shuffle = !root.player.shuffle
        }
        Icon {
            Layout.leftMargin: Theme.px(4)
            name: "speaker"
            size: 18
            color: Theme.sub
        }
        SliderBar {
            Layout.fillWidth: true
            enabled: root.streams.length > 0
            value: root.streams[0]?.audio?.volume ?? 0
            onMoved: value => Audio.setStreams(root.streams, value)
        }
        IconButton {
            visible: (root.player?.loopSupported ?? false) && root.player.canControl
            icon: root.player?.loopState === MprisLoopState.Track ? "repeatOne" : "repeat"
            lit: root.player ? root.player.loopState !== MprisLoopState.None : false
            iconColor: lit ? Theme.accent : Theme.sub
            // Off, all, one.
            onClicked: root.player.loopState = ({ [MprisLoopState.None]: MprisLoopState.Playlist, [MprisLoopState.Playlist]: MprisLoopState.Track })[root.player.loopState] ?? MprisLoopState.None
        }
    }
}
