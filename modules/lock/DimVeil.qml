import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Darkens the screens shortly before they lock.
Variants {
    model: Quickshell.screens

    PanelWindow {
        required property ShellScreen modelData

        screen: modelData
        visible: veil.opacity > 0
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "green-hour-dim"
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }

        Rectangle {
            id: veil

            anchors.fill: parent
            color: "#000000"
            opacity: 0

            states: State {
                name: "dim"
                when: Idle.dim && !Lock.locked
                PropertyChanges {
                    veil.opacity: 0.55
                }
            }
            transitions: [
                Transition {
                    to: "dim"
                    NumberAnimation {
                        property: "opacity"
                        duration: 1200
                    }
                },
                Transition {
                    to: ""
                    NumberAnimation {
                        property: "opacity"
                        duration: Theme.quick
                    }
                }
            ]
        }
    }
}
