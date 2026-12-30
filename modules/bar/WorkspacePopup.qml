import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// Windows on the workspace under the pointer.
PopupWindow {
    id: root

    required property StartPill pill
    required property string position
    // Keeps its last value while closing, so the list does not empty mid-way.
    property int workspace: 0
    readonly property bool vertical: pill.vertical
    readonly property var windows: Workspaces.windowsOn(workspace)
    readonly property bool wanted: pill.hovered > 0 || inside.hovered

    function follow(): void {
        if (pill.hovered > 0 && pill.hoveredItem) {
            workspace = pill.hovered;
            anchor.item = pill.hoveredItem;
            anchor.updateAnchor();
        }
    }

    onWantedChanged: {
        if (wanted) {
            closing.stop();
            follow();
            visible = true;
        } else {
            closing.restart();
        }
    }

    Connections {
        target: root.pill
        function onHoveredChanged(): void {
            root.follow();
        }
    }

    Timer {
        id: closing

        interval: 160
        onTriggered: root.visible = false
    }

    // Padding covers the gap to the bar, so the pointer can cross it.
    readonly property real gap: Theme.px(vertical ? 15 : 13)

    color: "transparent"
    implicitWidth: Theme.px(236) + (vertical ? gap : 0)
    implicitHeight: card.implicitHeight + (vertical ? 0 : gap)
    anchor.edges: ({
            bottom: Edges.Top | Edges.Left,
            left: Edges.Top | Edges.Right,
            right: Edges.Top | Edges.Left
        })[position] ?? (Edges.Bottom | Edges.Left)
    anchor.gravity: ({
            bottom: Edges.Top | Edges.Right,
            left: Edges.Bottom | Edges.Right,
            right: Edges.Bottom | Edges.Left
        })[position] ?? (Edges.Bottom | Edges.Right)
    anchor.adjustment: PopupAdjustment.Slide

    HoverHandler {
        id: inside
    }

    Rectangle {
        id: card

        x: root.position === "left" ? root.gap : 0
        y: root.position === "top" ? root.gap : 0
        width: Theme.px(236)
        implicitHeight: list.implicitHeight + Theme.px(16)
        color: Theme.solid
        border.width: Theme.dark ? 0 : 1
        border.color: Theme.tint(0.16)
        radius: Theme.radius(22)
        topLeftRadius: Theme.radius(root.position === "top" || root.position === "left" ? 6 : 22)
        topRightRadius: Theme.radius(root.position === "right" ? 6 : 22)
        bottomLeftRadius: Theme.radius(root.position === "bottom" ? 6 : 22)

        ColumnLayout {
            id: list

            anchors.fill: parent
            anchors.margins: Theme.px(8)
            spacing: Theme.px(2)

            Label {
                visible: root.windows.length === 0
                Layout.preferredHeight: Theme.px(38)
                Layout.leftMargin: Theme.px(12)
                text: "Nothing open"
                color: Theme.sub
            }

            Repeater {
                model: root.windows

                Rectangle {
                    id: row

                    required property var modelData
                    readonly property string appId: modelData.wayland?.appId ?? ""
                    // Reading the list makes this look again once the app entries have loaded.
                    readonly property DesktopEntry entry: DesktopEntries.applications.values.length > 0 ? DesktopEntries.heuristicLookup(appId) : null

                    Layout.fillWidth: true
                    implicitHeight: Theme.px(54)
                    radius: Theme.radius(16)
                    bottomLeftRadius: Theme.radius(5)
                    color: area.containsMouse ? Theme.tint(0.1) : "transparent"

                    Rectangle {
                        id: tile

                        x: Theme.px(8)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.px(38)
                        height: width
                        radius: Theme.radius(12)
                        bottomLeftRadius: Theme.radius(4)
                        color: Theme.tint(0.12)

                        IconImage {
                            id: appIcon

                            anchors.centerIn: parent
                            implicitSize: Theme.px(24)
                            source: row.entry?.icon ? Quickshell.iconPath(row.entry.icon, true) : ""
                            visible: source.toString() !== ""
                        }
                        Icon {
                            anchors.centerIn: parent
                            visible: !appIcon.visible
                            name: "window"
                            size: 21
                        }
                    }

                    ColumnLayout {
                        anchors.left: tile.right
                        anchors.leftMargin: Theme.px(12)
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.px(12)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0

                        Label {
                            Layout.fillWidth: true
                            text: row.entry?.name ?? row.appId
                            size: 16
                            elide: Text.ElideRight
                        }
                        Label {
                            Layout.fillWidth: true
                            text: row.modelData.title
                            size: 14
                            color: Theme.sub
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: area

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Workspaces.focusWindow(row.modelData.address)
                    }
                }
            }
        }
    }
}
