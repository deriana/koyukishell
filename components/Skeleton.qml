import QtQuick
import qs.config

// Holds the place of something on its way, with a light that passes over it.
Rectangle {
    id: root

    property bool on: true
    property color tone: Theme.field
    readonly property color lit: Qt.tint(tone, Theme.tint(0.14))
    property real at: -0.4 // where the light is, from one side to the other

    function near(place: real): real {
        return Math.max(0, Math.min(1, place));
    }
    // How much of the light is on a spot this far from its middle.
    function shine(from: real): color {
        const much = Math.max(0, 1 - Math.abs(from) / 0.4);
        return Qt.rgba(tone.r + (lit.r - tone.r) * much, tone.g + (lit.g - tone.g) * much, tone.b + (lit.b - tone.b) * much, tone.a + (lit.a - tone.a) * much);
    }

    visible: opacity > 0
    opacity: on ? 1 : 0
    // A gradient of its own follows the round corners, which clipping would not.
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop {
            position: 0
            color: root.shine(root.at)
        }
        GradientStop {
            position: root.near(root.at - 0.4)
            color: root.shine(Math.max(root.at - 0.4, 0) - root.at)
        }
        GradientStop {
            position: root.near(root.at)
            color: root.shine(root.near(root.at) - root.at)
        }
        GradientStop {
            position: root.near(root.at + 0.4)
            color: root.shine(Math.min(root.at + 0.4, 1) - root.at)
        }
        GradientStop {
            position: 1
            color: root.shine(1 - root.at)
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.quick
        }
    }
    SequentialAnimation on at {
        running: root.visible && root.on
        loops: Animation.Infinite

        NumberAnimation {
            from: -0.4
            to: 1.4
            duration: 1200
            easing.type: Easing.InOutSine
        }
        PauseAnimation {
            duration: 250
        }
    }
}
