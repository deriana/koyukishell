import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services
import qs.modules.bar

// Windows on the workspace under the pointer.
BarPopup {
    id: root

    required property StartPill pill
    // Keeps its last value while closing, so the list does not empty mid-way.
    property int workspace: 0
    readonly property var windows: Workspaces.windowsOn(workspace)
    readonly property bool wanted: pill.hovered > 0 || hovered

    function follow(): void {
        if (pill.hovered > 0 && pill.hoveredItem) {
            workspace = pill.hovered;
            target = pill.hoveredItem;
            anchor.updateAnchor();
        }
    }

    target: pill
    align: "start"
    gap: vertical ? 15 : 13 // measured from the number, not the pill
    cardWidth: 236
    padding: 8
    round: 22
    tight: 6

    onWantedChanged: {
        if (wanted) {
            closing.stop();
            follow();
            shown = true;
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
        onTriggered: root.shown = false
    }

    ColumnLayout {
        id: list

        width: parent.width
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
