import QtQuick

AnimatedImage {
    property string file: ""
    readonly property bool shown: status === Image.Ready

    source: file
    fillMode: Image.PreserveAspectCrop
    cache: false
}
