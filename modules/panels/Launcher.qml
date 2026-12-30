import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

CenterPanel {
    id: root

    readonly property var results: Apps.search(search.text)

    function start(app: DesktopEntry): void {
        if (!app)
            return;
        Panels.close();
        Apps.launch(app);
    }

    function move(step: int): void {
        if (list.count > 0)
            list.currentIndex = (list.currentIndex + step + list.count) % list.count;
    }

    name: "launcher"
    onOpened: {
        search.text = "";
        list.currentIndex = 0;
        list.positionViewAtBeginning();
        search.focusField();
    }
    onResultsChanged: {
        list.currentIndex = 0;
        list.positionViewAtBeginning();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.px(12)
        anchors.bottomMargin: 0
        spacing: Theme.px(10)

        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier;
            if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || ctrl && event.key === Qt.Key_N)
                root.move(1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || ctrl && event.key === Qt.Key_P)
                root.move(-1);
            else if (event.key === Qt.Key_PageDown)
                list.currentIndex = Math.min(list.count - 1, list.currentIndex + 6);
            else if (event.key === Qt.Key_PageUp)
                list.currentIndex = Math.max(0, list.currentIndex - 6);
            else
                return;
            event.accepted = true;
        }

        InputField {
            id: search

            Layout.fillWidth: true
            implicitHeight: Theme.px(52)
            size: 17
            icon: "search"
            placeholder: "Search apps"
            onAccepted: root.start(root.results[list.currentIndex])
        }

        ListView {
            id: list

            // Scrolling under a still pointer must not change the selection.
            property point pointer: Qt.point(-1, -1)

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Theme.px(2)
            bottomMargin: Theme.px(12)
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false
            highlightMoveDuration: Theme.hover
            highlightResizeDuration: 0
            preferredHighlightBegin: 0
            preferredHighlightEnd: height - Theme.px(12)
            highlightRangeMode: ListView.ApplyRange
            model: ScriptModel {
                values: root.results
            }
            highlight: Cut {
                round: 18
                tight: 6
                color: Theme.accent
            }

            delegate: Item {
                id: row

                required property DesktopEntry modelData
                required property int index
                readonly property bool current: ListView.isCurrentItem

                width: list.width
                height: Theme.px(56)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.px(8)
                    anchors.rightMargin: Theme.px(14)
                    spacing: Theme.px(14)

                    Cut {
                        implicitWidth: Theme.px(40)
                        implicitHeight: Theme.px(40)
                        round: 13
                        tight: 4
                        color: row.current ? Theme.solid : Theme.tint(0.12)

                        IconImage {
                            id: appIcon

                            anchors.centerIn: parent
                            implicitSize: Theme.px(26)
                            source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, true) : ""
                            visible: source.toString() !== ""
                            asynchronous: true
                        }
                        Icon {
                            anchors.centerIn: parent
                            visible: !appIcon.visible
                            name: "window"
                            size: 22
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        size: 17
                        color: row.current ? Theme.ink : Theme.text
                        elide: Text.ElideRight
                    }
                    Label {
                        Layout.maximumWidth: Theme.px(170)
                        text: Apps.kind(row.modelData)
                        size: 14
                        color: row.current ? Theme.ink2 : Theme.sub
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: event => {
                        const at = mapToItem(null, event.x, event.y);
                        const moved = list.pointer.x >= 0 && (at.x !== list.pointer.x || at.y !== list.pointer.y);
                        list.pointer = Qt.point(at.x, at.y);
                        if (moved)
                            list.currentIndex = row.index;
                    }
                    onClicked: root.start(row.modelData)
                }
            }
        }
    }

    Label {
        visible: root.results.length === 0
        x: Theme.px(26)
        y: Theme.px(84)
        text: "No matching apps"
        color: Theme.sub
    }
}
