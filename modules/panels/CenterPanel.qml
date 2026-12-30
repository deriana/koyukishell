import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

// A card in the middle of a dimmed screen, with the keyboard to itself.
PanelWindow {
    id: root

    required property string name
    property real cardWidth: 520
    property real cardHeight: 512
    property bool dimmed: true
    property bool low: false // near the bottom instead of in the middle
    readonly property bool shown: Panels.open === name
    property real reveal: shown ? 1 : 0
    default property alias content: card.data

    signal opened

    screen: Panels.screen
    visible: shown || reveal > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "green-hour-panel"
    BackgroundEffect.blurRegion: GlassRegion {
        card: card
        on: root.reveal > 0.5
    }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: if (shown)
        opened()

    Behavior on reveal {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.shade, 0.26)
        opacity: root.dimmed ? root.reveal : 0
    }
    MouseArea {
        anchors.fill: parent
        onClicked: Panels.close()
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.low ? root.height - height - Theme.px(40) : (root.height - height) / 2
        width: Theme.px(root.cardWidth)
        height: Math.min(Theme.px(root.cardHeight), root.height - Theme.px(40))
        radius: Theme.radius(26)
        color: Theme.panel
        border.width: Theme.dark ? 0 : 1
        border.color: Theme.tint(0.16)
        opacity: root.reveal
        scale: 0.97 + 0.03 * root.reveal
        focus: true

        Keys.onEscapePressed: Panels.close()

        // Clicks on the card are not clicks beside it.
        MouseArea {
            anchors.fill: parent
        }
    }
}
