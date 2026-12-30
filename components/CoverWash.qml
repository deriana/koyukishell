import QtQuick
import QtQuick.Effects
import qs.config

// A cover, large and faint, for behind a card. It is pulled towards the card's own
// lightness, so that the text can be read on any cover.
Item {
    id: root

    property alias source: wash.source

    anchors.fill: parent

    Image {
        id: wash

        anchors.fill: parent
        visible: false
        sourceSize.width: 96 // it is blurred anyway
        fillMode: Image.PreserveAspectCrop
        retainWhileLoading: true
        asynchronous: true
    }
    MultiEffect {
        anchors.fill: parent
        source: wash
        opacity: wash.status === Image.Ready || wash.status === Image.Loading && root.source != "" ? 0.42 : 0
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 64
        blurMultiplier: 0.6
        saturation: 0.25
        brightness: Theme.dark ? -0.46 : 0.48

        Behavior on opacity {
            NumberAnimation {
                duration: 300
            }
        }
    }
}
