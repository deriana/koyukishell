import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

// New notifications, in a corner of the screen in use.
PanelWindow {
    id: root

    readonly property string place: Config.notifications.position
    readonly property bool low: place === "bottom-right"
    readonly property bool waiting: Notifications.toasts.length > 0
    readonly property real edge: Theme.px(12)

    // Stays on one screen until the last one has gone.
    onWaitingChanged: if (waiting)
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    visible: waiting
    color: "transparent"
    WlrLayershell.namespace: "green-hour-toasts"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors {
        top: !root.low
        bottom: root.low
        right: root.place !== "top"
    }
    margins {
        top: edge
        bottom: edge
        right: edge
    }
    implicitWidth: Theme.px(364)
    implicitHeight: Math.max(1, column.implicitHeight)

    Column {
        id: column

        width: parent.width
        spacing: Theme.px(8)

        move: Transition {
            NumberAnimation {
                properties: "y"
                duration: Theme.quick
                easing.type: Easing.OutCubic
            }
        }

        Repeater {
            model: ScriptModel {
                values: Notifications.toasts
            }

            Item {
                id: toast

                required property var modelData
                property real reveal: 0
                readonly property bool popped: modelData?.popped ?? false

                width: column.width
                height: card.height

                Component.onCompleted: reveal = Qt.binding(() => popped ? 1 : 0)
                onRevealChanged: if (reveal === 0 && !popped)
                    Qt.callLater(Notifications.dropToast, modelData)

                Behavior on reveal {
                    NumberAnimation {
                        duration: Theme.quick
                        easing.type: Easing.OutCubic
                    }
                }

                Timer {
                    interval: ((toast.modelData?.stay ?? 0) > 0 ? toast.modelData.stay : Config.notifications.stay) * 1000
                    // The pointer on any of them holds them all.
                    running: toast.popped && (toast.modelData?.stay ?? 0) >= 0 && !over.hovered
                    onTriggered: Notifications.lower(toast.modelData)

                    readonly property Connections watch: Connections {
                        target: toast.modelData
                        function onChanged(): void {
                            if (parent.running)
                                parent.restart();
                        }
                    }
                }

                Rectangle {
                    id: card

                    x: root.place === "top" ? 0 : Theme.px(24) * (1 - toast.reveal)
                    y: root.place === "top" ? -Theme.px(12) * (1 - toast.reveal) : 0
                    width: parent.width
                    height: row.implicitHeight + Theme.px(8)
                    opacity: toast.reveal
                    radius: Theme.radius(22)
                    bottomLeftRadius: Theme.radius(7)
                    color: Theme.solid
                    border.width: Theme.px(2)
                    border.color: toast.modelData?.urgent ? Theme.alert : row.hovered ? Theme.accent : Theme.edge

                    NoteRow {
                        id: row

                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.px(4)
                        width: parent.width - Theme.px(8)
                        note: toast.modelData
                        lines: 3
                    }
                }
            }
        }
    }

    HoverHandler {
        id: over
    }
}
