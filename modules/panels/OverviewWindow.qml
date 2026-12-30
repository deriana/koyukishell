import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// A window in the overview: a live picture of it, with its app's icon.
ClippingRectangle {
    id: root

    required property var modelData
    property size area
    property bool live: false
    readonly property var info: modelData.lastIpcObject
    readonly property var monitor: modelData.monitor
    // A turned or scaled screen has another size in windows' own measure.
    readonly property bool turned: (monitor?.lastIpcObject.transform ?? 0) % 2 === 1
    readonly property real across: monitor ? (turned ? monitor.height : monitor.width) / monitor.scale : 1920
    readonly property real down: monitor ? (turned ? monitor.width : monitor.height) / monitor.scale : 1080

    signal hovered(at: point)
    signal picked

    visible: info.at !== undefined
    x: ((info.at?.[0] ?? 0) - (monitor?.x ?? 0)) * area.width / across
    y: ((info.at?.[1] ?? 0) - (monitor?.y ?? 0)) * area.height / down
    width: (info.size?.[0] ?? 0) * area.width / across
    height: (info.size?.[1] ?? 0) * area.height / down
    radius: Theme.radius(7)
    color: Theme.solid
    border.width: 1
    border.color: mouse.containsMouse ? Theme.accent : Theme.tint(0.25)

    ScreencopyView {
        anchors.fill: parent
        captureSource: root.live ? root.modelData.wayland : null
        live: true
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(Theme.px(38), parent.width * 0.6, parent.height * 0.6)
        height: width
        radius: Theme.radius(12)
        bottomLeftRadius: Theme.radius(4)
        color: Theme.solid

        IconImage {
            id: appIcon

            anchors.centerIn: parent
            implicitSize: parent.width * 0.64
            source: Apps.iconOf(root.modelData.wayland?.appId ?? "")
            visible: source.toString() !== ""
        }
        Icon {
            anchors.centerIn: parent
            visible: !appIcon.visible
            name: "window"
            size: 21
            color: Theme.accent
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: event => root.hovered(mapToGlobal(event.x, event.y))
        onClicked: root.picked()
    }
}
