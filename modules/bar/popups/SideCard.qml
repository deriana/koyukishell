import QtQuick
import Quickshell.Widgets
import qs.config

// A card beside the one of a popup. BarPopup places it.
Rectangle {
    id: root

    property string position: "top" // of the bar
    property real reveal: 0
    property real round: 24
    property real tight: 8
    property real padding: 14
    property alias content: holder.data
    property alias backdrop: behind.data

    visible: reveal > 0
    color: Theme.panel
    border.width: Theme.dark ? 0 : 1
    border.color: Theme.tint(0.16)
    radius: Theme.radius(round)
    topLeftRadius: position === "top" ? Theme.radius(tight) : radius
    topRightRadius: topLeftRadius
    bottomLeftRadius: position === "bottom" ? Theme.radius(tight) : radius
    bottomRightRadius: bottomLeftRadius

    ClippingRectangle {
        id: behind

        anchors.fill: parent
        color: "transparent"
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
    }
    Item {
        id: holder

        anchors.fill: parent
        anchors.margins: Theme.px(root.padding)
    }
}
