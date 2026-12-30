import QtQuick

// A picture that moves: a video without its sound, or a GIF. It lies over the still one
// and shows only once it runs, so whatever goes wrong with it leaves the still in view.
// The login screen uses this file too, so it names nothing of the shell's.
Item {
    id: root

    property string source: ""
    property bool playing: true
    readonly property bool gif: /\.gif$/i.test(source)
    readonly property bool shown: loader.item?.shown ?? false

    clip: true
    opacity: shown ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: 420
            easing.type: Easing.InOutQuad
        }
    }

    // By address: without Qt Multimedia only the video is missing, not everything.
    Loader {
        id: loader

        anchors.fill: parent
        active: root.source !== ""
        source: root.gif ? "MovingGif.qml" : "MovingVideo.qml"
        onLoaded: {
            item.file = Qt.binding(() => root.source);
            item.playing = Qt.binding(() => root.playing);
        }
    }
}
