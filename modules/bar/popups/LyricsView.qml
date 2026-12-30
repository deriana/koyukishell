import QtQuick
import qs.config
import qs.components
import qs.services

// The words of the song. The line that is sung stays in the middle, except near
// the start and the end; a click on another one goes there.
Item {
    id: root

    readonly property int current: Lyrics.indexAt(Lyrics.player?.position ?? 0)
    readonly property bool seeks: Lyrics.timed && (Lyrics.player?.canSeek ?? false)

    // Leaves the list alone for a moment after it was scrolled by hand.
    function follow(at_once = false): void {
        if (!Lyrics.timed || rest.running)
            return;
        const line = rows.itemAt(Math.max(0, current));
        if (!line)
            return;
        const last = Math.max(0, view.contentHeight - view.height);
        const place = Math.max(0, Math.min(last, line.y + line.height / 2 - view.height / 2));
        glide.stop();
        if (at_once) {
            view.contentY = place;
            return;
        }
        glide.to = place;
        glide.start();
    }

    Component.onCompleted: Lyrics.viewers++
    Component.onDestruction: Lyrics.viewers--
    onCurrentChanged: follow()

    Connections {
        target: Lyrics
        function onLinesChanged(): void {
            rest.stop();
            glide.stop();
            view.contentY = 0;
        }
    }

    Timer {
        id: rest

        interval: 3000
        onTriggered: root.follow()
    }

    NumberAnimation {
        id: glide

        target: view
        property: "contentY"
        duration: 450
        easing.type: Easing.OutCubic
    }

    Flickable {
        id: view

        anchors.fill: parent
        contentHeight: column.height
        interactive: false
        pixelAligned: true
        clip: true

        WheelScroll {
            view: view
            onWheel: {
                glide.stop();
                rest.restart();
            }
        }

        Column {
            id: column

            width: view.width
            spacing: Theme.px(9)
            // Only now do the lines have their places.
            onPositioningComplete: Qt.callLater(root.follow, true)

            Repeater {
                id: rows

                model: Lyrics.lines

                Label {
                    id: line

                    required property var modelData
                    required property int index
                    readonly property bool sung: index === root.current
                    // Lines fade out towards the top and the bottom, where more follow.
                    readonly property real above: y + height - view.contentY + Math.max(0, Theme.px(48) - view.contentY)
                    readonly property real below: view.contentY + view.height - y + Math.max(0, Theme.px(48) - (view.contentHeight - view.height - view.contentY))
                    readonly property real edge: Math.min(above, below)

                    width: column.width
                    text: modelData.text || (Lyrics.timed ? "♪" : " ")
                    size: 15
                    wrapMode: Text.Wrap
                    color: sung ? Theme.accent : touch.containsMouse && root.seeks || !Lyrics.timed ? Theme.text : Theme.sub
                    opacity: Math.max(0, Math.min(1, edge / Theme.px(48))) * (sung || !Lyrics.timed || touch.containsMouse ? 1 : 0.75)

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.quick
                        }
                    }

                    MouseArea {
                        id: touch

                        anchors.fill: parent
                        enabled: root.seeks
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            rest.stop();
                            Lyrics.player.position = line.modelData.at;
                        }
                    }
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        width: parent.width
        spacing: Theme.px(8)
        visible: Lyrics.status !== "ready"

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: Lyrics.status === "instrumental" ? "music" : "lyrics"
            size: 28
            color: Theme.sub
        }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            size: 14
            color: Theme.sub
            text: ({ loading: "Looking for lyrics…", none: "No lyrics found", instrumental: "Instrumental", offline: "Could not reach LRCLIB" })[Lyrics.status] ?? ""
        }
        TextButton {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: Lyrics.status === "offline"
            text: "Try again"
            onClicked: Lyrics.retry()
        }
    }
}
