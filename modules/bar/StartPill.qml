import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.components
import qs.services

Pill {
    id: root

    property int hovered: 0
    property Item hoveredItem: null
    readonly property var kanji: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]

    // Each screen shows a workspace of its own.
    readonly property var monitor: QsWindow.window?.screen ? Hyprland.monitorFor(QsWindow.window.screen) : null
    readonly property int here: monitor?.activeWorkspace?.id ?? Workspaces.active
    readonly property bool inUse: !monitor || Hyprland.focusedMonitor === null || monitor === Hyprland.focusedMonitor

    // One that another screen shows is wider, for the number of that screen.
    function lengthOf(id: int): real {
        return Theme.px(id === here ? 48 : Workspaces.screenOf(id) > 0 ? 56 : 24);
    }

    gap: 2
    inset: 10

    visible: Config.bar.launcher || Config.bar.workspaces

    component Glide: NumberAnimation {
        duration: Theme.glide
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.glideCurve
    }

    // Lies behind the workspace in use, and slides along with the desktop to the next.
    under: Rectangle {
        id: slide

        readonly property int at: Workspaces.shown.indexOf(root.here)
        readonly property Item first: marks.count > 0 ? marks.itemAt(0) : null
        property real along: Workspaces.shown.slice(0, Math.max(0, at)).reduce((sum, id) => sum + root.lengthOf(id) + Theme.px(2), 0)
        readonly property real start: (root.vertical ? first?.y : first?.x) + along
        readonly property real end: start + Theme.px(48)

        visible: first !== null && at >= 0
        x: root.vertical ? (parent.width - width) / 2 : start
        y: root.vertical ? start : (parent.height - height) / 2
        width: Theme.px(root.vertical ? 26 : 48)
        height: Theme.px(root.vertical ? 48 : 22)
        radius: Theme.radius(11)
        bottomLeftRadius: Theme.radius(3)
        color: root.inUse ? Theme.accent : Theme.tint(0.2)

        Behavior on color {
            ColorAnimation {
                duration: Theme.quick
            }
        }

        Behavior on along {
            Glide {}
        }
    }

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
        id: marks

        // Keeps the marks that stay, so a new one can grow in beside them.
        model: ScriptModel {
            values: Config.bar.workspaces ? Workspaces.shown : []
        }

        Rectangle {
            id: mark

            required property int modelData
            readonly property bool current: modelData === root.here
            readonly property int elsewhere: current ? 0 : Workspaces.screenOf(modelData)
            readonly property bool used: Workspaces.windowsOn(modelData).length > 0
            property bool grown: false
            readonly property real centre: root.vertical ? y + height / 2 : x + width / 2
            readonly property bool covered: centre > slide.start && centre < slide.end
            readonly property real along: grown ? root.lengthOf(modelData) : 0

            Component.onCompleted: grown = true
            Component.onDestruction: if (root.hovered === modelData)
                root.hovered = 0

            Layout.alignment: Qt.AlignCenter
            implicitWidth: root.vertical ? Theme.px(26) : along
            implicitHeight: root.vertical ? along : Theme.px(22)
            radius: Theme.radius(11)
            bottomLeftRadius: Theme.radius(3)
            color: area.containsMouse && !current ? Theme.tint(0.2) : "transparent"

            Behavior on implicitWidth {
                Glide {}
            }
            Behavior on implicitHeight {
                Glide {}
            }

            Rectangle {
                anchors.fill: parent
                visible: mark.elsewhere > 0
                radius: parent.radius
                bottomLeftRadius: parent.bottomLeftRadius
                color: Qt.alpha(Theme.accent, area.containsMouse ? 0.4 : 0.26)
                border.width: 1.5
                border.color: Theme.accent
            }
            Grid {
                anchors.centerIn: parent
                opacity: mark.grown ? 1 : 0
                columns: root.vertical || mark.elsewhere === 0 ? 1 : 2
                columnSpacing: Theme.px(6)
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter

                Label {
                    text: Config.workspaces.marks === "dots" ? "•" : Config.workspaces.marks === "kanji" ? root.kanji[mark.modelData - 1] ?? mark.modelData : mark.modelData
                    color: mark.covered ? root.inUse ? Theme.ink : Theme.text : area.containsMouse ? Theme.text : mark.elsewhere > 0 ? Theme.text : mark.used ? Theme.accent : Theme.dim
                }
                Row {
                    visible: mark.elsewhere > 0
                    spacing: Theme.px(1)

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "display"
                        size: root.vertical ? 12 : 16
                        color: Theme.accent
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: mark.elsewhere
                        size: root.vertical ? 12 : 14
                        color: Theme.accent
                    }
                }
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
