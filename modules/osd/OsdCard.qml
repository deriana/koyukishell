import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

// The volume, microphone or brightness, for a moment after it changed.
PanelWindow {
    id: root

    property real reveal: Osd.shown ? 1 : 0
    readonly property bool wanted: Osd.shown

    onWantedChanged: if (wanted && reveal === 0)
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    Behavior on reveal {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    visible: wanted || reveal > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "green-hour-osd"
    BackgroundEffect.blurRegion: GlassRegion {
        card: card
        on: root.reveal > 0.5
    }
    WlrLayershell.layer: WlrLayer.Overlay
    anchors.bottom: true
    margins.bottom: Theme.px(64)
    implicitWidth: Theme.px(304)
    implicitHeight: Theme.px(68)
    mask: Region {
        item: card
    }

    Rectangle {
        id: card

        y: Theme.px(8) * (1 - root.reveal)
        width: parent.width
        height: Theme.px(60)
        opacity: root.reveal
        color: Theme.panel
        border.width: Theme.dark ? 0 : 1
        border.color: Theme.tint(0.16)
        radius: Theme.radius(24)
        bottomRightRadius: Theme.radius(8)

        HoverHandler {
            onHoveredChanged: Osd.held = hovered
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(12)
            anchors.rightMargin: Theme.px(18)

            VolumeRow {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: Osd.kind === "volume"
            }
            BrightnessRow {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: Osd.kind === "brightness"
            }
            Row {
                anchors.centerIn: parent
                visible: Osd.kind === "text"
                spacing: Theme.px(12)

                Cut {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Osd.swatch !== ""
                    width: Theme.px(30)
                    height: width
                    round: 10
                    tight: 4
                    color: Osd.swatch || "transparent"
                    border.width: 1
                    border.color: Theme.tint(0.3)
                }
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Osd.icon !== ""
                    name: Osd.icon || "usb"
                    size: 21
                    weight: 2
                    color: Theme.accent
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, Theme.px(300))
                    text: Osd.text
                    size: Osd.icon ? 15 : 17
                    elide: Text.ElideMiddle
                }
            }
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: Osd.kind === "mic"
                spacing: Theme.px(10)

                IconButton {
                    icon: "mic"
                    iconSize: 21
                    iconWeight: 2
                    iconColor: Audio.micMuted ? Theme.dim : Theme.text
                    slashed: Audio.micMuted
                    onClicked: Audio.toggleMic()
                }
                Label {
                    Layout.fillWidth: true
                    text: Audio.micMuted ? "Microphone off" : "Microphone on"
                }
            }
        }
    }
}
