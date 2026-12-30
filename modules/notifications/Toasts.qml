import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.components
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
    BackgroundEffect.blurRegion: Region {
        regions: glasses.instances
    }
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
    // One size, as changing it with every pop-up flickers. Only the pop-ups take clicks.
    implicitHeight: Theme.px(660)
    mask: Region {
        item: column
    }

    Column {
        id: column

        y: root.low ? parent.height - height : 0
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
            id: cards

            property int changes: 0 // itemAt does not tell when it would answer anew

            onItemAdded: changes++
            onItemRemoved: changes++
            model: ScriptModel {
                values: Notifications.toasts
            }

            Item {
                id: toast

                readonly property alias face: card

                required property var modelData
                property real reveal: 0
                readonly property bool popped: modelData?.popped ?? false

                width: column.width
                height: card.height

                Component.onCompleted: {
                    reveal = Qt.binding(() => popped ? 1 : 0);
                    if (gone)
                        drop();
                }
                // It can be taken away before it was ever seen.
                readonly property bool gone: reveal === 0 && !popped
                onGoneChanged: if (gone)
                    drop()

                // A function of its own each time, as callLater runs equal calls only once.
                function drop(): void {
                    const note = modelData;
                    Qt.callLater(() => Notifications.dropToast(note));
                }


                Behavior on reveal {
                    NumberAnimation {
                        duration: Theme.quick
                        easing.type: Easing.OutCubic
                    }
                }

                Timer {
                    id: leave

                    interval: ((toast.modelData?.stay ?? 0) > 0 ? toast.modelData.stay : Config.notifications.stay) * 1000
                    // The pointer on any of them holds them all.
                    running: toast.popped && (toast.modelData?.stay ?? 0) >= 0 && !over.hovered
                    onTriggered: Notifications.lower(toast.modelData)

                    readonly property Connections watch: Connections {
                        target: toast.modelData
                        function onChanged(): void {
                            if (leave.running)
                                leave.restart();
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
                    color: Theme.panel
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

    // One for each card; a few more than four, for those on their way out.
    Variants {
        id: glasses

        model: [0, 1, 2, 3, 4, 5]

        GlassRegion {
            required property int modelData
            readonly property var toast: cards.changes >= 0 ? cards.itemAt(modelData) : null

            card: toast?.face ?? null
            on: (toast?.reveal ?? 0) > 0.5
        }
    }

    HoverHandler {
        id: over
    }
}
