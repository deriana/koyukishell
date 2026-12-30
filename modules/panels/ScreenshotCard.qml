import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// Says that the screenshot worked, and opens it for drawing on when clicked.
PanelWindow {
    id: root

    property bool shown: false
    property real reveal: shown ? 1 : 0
    readonly property var shot: Screenshot.last

    screen: Panels.screen
    visible: shown || reveal > 0
    color: "transparent"
    WlrLayershell.namespace: "green-hour-card"
    BackgroundEffect.blurRegion: GlassRegion {
        card: card
        on: root.reveal > 0.5
    }
    WlrLayershell.layer: WlrLayer.Overlay
    anchors {
        right: true
        bottom: true
    }
    margins {
        right: Theme.px(12)
        bottom: Theme.px(12)
    }
    implicitWidth: Theme.px(372)
    implicitHeight: Theme.px(104)

    Behavior on reveal {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    Connections {
        target: Screenshot
        function onTaken(): void {
            root.shown = true;
            leave.restart();
        }
    }
    // The next picture must not have this one in it.
    Connections {
        target: Panels
        function onOpenChanged(): void {
            if (Panels.open)
                root.shown = false;
        }
    }
    Timer {
        id: leave

        interval: 5000
        running: root.shown && !area.containsMouse
        onTriggered: root.shown = false
    }

    Rectangle {
        id: card

        width: parent.width
        height: parent.height
        x: Theme.px(24) * (1 - root.reveal)
        opacity: root.reveal
        radius: Theme.radius(24)
        bottomLeftRadius: Theme.radius(8)
        color: Theme.panel
        border.width: Theme.px(2)
        border.color: area.containsMouse ? Theme.accent : Theme.edge

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.px(14)
            spacing: Theme.px(14)

            ClippingRectangle {
                implicitWidth: Theme.px(128)
                implicitHeight: Theme.px(76)
                radius: Theme.radius(14)
                bottomLeftRadius: Theme.radius(5)
                color: Theme.field

                Image {
                    anchors.fill: parent
                    source: root.shot ? "file://" + root.shot.file : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: Theme.px(256)
                    asynchronous: true
                    cache: false
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    text: root.shot?.saved ? "Screenshot saved" : "Screenshot copied"
                    elide: Text.ElideRight
                }
                Label {
                    Layout.fillWidth: true
                    text: area.containsMouse ? "Click to edit" : `${root.shot?.width ?? 0} × ${root.shot?.height ?? 0}`
                    size: 14
                    color: Theme.sub
                    elide: Text.ElideRight
                }
            }
        }

        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.shown = false;
                Screenshot.edit();
            }
        }
    }
}
