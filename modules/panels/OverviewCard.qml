import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// One workspace, small: its wallpaper and its windows where they really are.
Item {
    id: root

    property int workspace: 1
    property real previewHeight: 0
    property bool live: false
    property bool selected: false
    // Those used longest ago first, so that the latest lies on top.
    readonly property list<var> windows: [...Workspaces.windowsOn(workspace)].sort((a, b) => heightOf(a) - heightOf(b) || (b.lastIpcObject.focusHistoryID ?? 0) - (a.lastIpcObject.focusHistoryID ?? 0))
    readonly property string names: [...new Set(windows.map(w => Apps.nameOf(w.wayland?.appId ?? "")))].join(", ")

    signal hovered(at: point)
    signal picked
    signal windowPicked(address: string)
    signal windowDragged(window: var, at: point)
    signal windowDropped(done: bool)

    function heightOf(w: var): int {
        return w.lastIpcObject.fullscreen ? 2 : w.lastIpcObject.floating ? 1 : 0;
    }

    scale: selected ? 1.04 : 1
    z: selected ? 1 : 0

    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: event => root.hovered(mapToGlobal(event.x, event.y))
        onClicked: root.picked()
    }

    Rectangle {
        anchors.fill: preview
        anchors.margins: -Theme.px(3)
        radius: Theme.radius(23)
        bottomLeftRadius: Theme.radius(10)
        color: root.selected ? Theme.accent : "transparent"
    }
    ClippingRectangle {
        id: preview

        width: root.width
        height: root.previewHeight
        radius: Theme.radius(20)
        bottomLeftRadius: Theme.radius(7)
        color: Theme.base

        Image {
            anchors.fill: parent
            source: Wallpapers.source
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: source.toString().endsWith("/stairs.png") ? Image.AlignTop : Image.AlignVCenter
            sourceSize.width: 700
            asynchronous: true
        }

        Repeater {
            // Keeps the windows that stay, and so their pictures.
            model: ScriptModel {
                values: root.windows
            }

            OverviewWindow {
                live: root.live
                area: Qt.size(preview.width, preview.height)
                onHovered: at => root.hovered(at)
                onPicked: root.windowPicked(modelData.address)
                onDragged: at => root.windowDragged(modelData, at)
                onDropped: done => root.windowDropped(done)
            }
        }
    }

    Label {
        anchors.top: preview.bottom
        anchors.topMargin: Theme.px(14)
        x: Theme.px(4)
        text: root.workspace + (Workspaces.screenOf(root.workspace) > 0 ? `, on screen ${Workspaces.screenOf(root.workspace)}` : "")
        size: 18
        color: "#ffffff"
    }
    Label {
        anchors.bottom: parent.bottom
        x: Theme.px(4)
        width: parent.width - Theme.px(8)
        text: root.names || "Empty"
        color: root.names ? "#ffffff" : Qt.alpha("#ffffff", 0.7)
        elide: Text.ElideRight
    }
}
