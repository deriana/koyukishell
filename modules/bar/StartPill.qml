import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

Pill {
    id: root

    property int hovered: 0
    property Item hoveredItem: null
    readonly property var kanji: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]

    gap: 2
    inset: 10

    visible: Config.bar.launcher || Config.bar.workspaces

    BarItem {
        visible: Config.bar.launcher
        vertical: root.vertical
        Layout.rightMargin: root.vertical ? 0 : Theme.px(2)
        implicitWidth: Theme.px(28)
        implicitHeight: Theme.px(root.vertical ? 28 : 22)
        button: true
        pad: 0
        active: Panels.open === "launcher"
        onClicked: Panels.toggle("launcher")

        Icon {
            name: Config.bar.launcherAs === "grid" ? "apps" : "koyuki"
            size: Config.bar.launcherAs === "grid" ? 17 : 19
            color: Theme.accent
        }
    }

    Repeater {
        // Keeps the marks that stay, so a new one can grow in beside them.
        model: ScriptModel {
            values: Config.bar.workspaces ? Workspaces.shown : []
        }

        Rectangle {
            id: mark

            required property int modelData
            readonly property bool current: modelData === Workspaces.active
            readonly property bool used: Workspaces.windowsOn(modelData).length > 0
            property bool grown: false
            readonly property real along: grown ? Theme.px(current ? 48 : 24) : 0

            Component.onCompleted: grown = true
            Component.onDestruction: if (root.hovered === modelData)
                root.hovered = 0

            Layout.alignment: Qt.AlignCenter
            implicitWidth: root.vertical ? Theme.px(26) : along
            implicitHeight: root.vertical ? along : Theme.px(22)
            radius: Theme.radius(11)
            bottomLeftRadius: Theme.radius(3)
            color: current ? Theme.accent : area.containsMouse ? Theme.tint(0.2) : "transparent"

            Behavior on implicitWidth {
                NumberAnimation {
                    duration: Theme.quick
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on implicitHeight {
                NumberAnimation {
                    duration: Theme.quick
                    easing.type: Easing.OutCubic
                }
            }

            Label {
                anchors.centerIn: parent
                opacity: mark.grown ? 1 : 0
                text: Config.workspaces.marks === "dots" ? "•" : Config.workspaces.marks === "kanji" ? root.kanji[mark.modelData - 1] ?? mark.modelData : mark.modelData
                color: mark.current ? Theme.ink : area.containsMouse ? Theme.text : mark.used ? Theme.accent : Theme.dim
            }

            MouseArea {
                id: area

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mark.current ? Panels.show("overview") : Workspaces.go(mark.modelData)
                onEntered: if (Config.workspaces.peek) {
                    root.hoveredItem = mark;
                    root.hovered = mark.modelData;
                }
                onExited: if (root.hovered === mark.modelData)
                    root.hovered = 0
            }
        }
    }
}
