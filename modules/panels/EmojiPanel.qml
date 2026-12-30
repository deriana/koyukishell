import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// Emoji in a grid. Type a name, move with the arrow keys, Enter copies.
CenterPanel {
    id: root

    property list<var> results: []
    readonly property var chosen: results[grid.currentIndex] ?? null
    readonly property int columns: 10

    function find(): void {
        results = Emoji.search(search.text);
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
    }

    function step(by: int): void {
        const next = grid.currentIndex + by;
        if (next < 0 || next >= grid.count)
            return;
        grid.currentIndex = next;
        grid.positionViewAtIndex(next, GridView.Contain);
    }

    function pick(emoji: var): void {
        if (!emoji)
            return;
        Panels.close();
        Emoji.use(emoji);
    }

    name: "emoji"
    onOpened: {
        Emoji.load();
        search.text = "";
        find();
        search.focusField();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.px(12)
        spacing: Theme.px(10)

        Keys.onPressed: event => {
            const steps = { [Qt.Key_Down]: root.columns, [Qt.Key_Up]: -root.columns, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 };
            if (!(event.key in steps))
                return;
            root.step(steps[event.key]);
            event.accepted = true;
        }

        InputField {
            id: search

            Layout.fillWidth: true
            implicitHeight: Theme.px(52)
            size: 17
            icon: "search"
            placeholder: "Search emoji"
            horizontalKeys: false
            onSideways: by => root.step(by)
            onTextChanged: Qt.callLater(root.find)
            onAccepted: root.pick(root.chosen)
        }

        GridView {
            id: grid

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            interactive: false
            pixelAligned: true
            highlightFollowsCurrentItem: false
            keyNavigationEnabled: false
            cellWidth: Math.floor(width / root.columns)
            cellHeight: cellWidth
            model: root.shown || root.reveal > 0 ? root.results : []

            WheelScroll {
                view: grid
            }

            delegate: Cut {
                id: cell

                required property var modelData
                required property int index

                width: grid.cellWidth - Theme.px(2)
                height: width
                round: 13
                tight: 4
                color: grid.currentIndex === index ? Theme.accent : Theme.tint(area.containsMouse ? 0.1 : 0)

                Text {
                    anchors.centerIn: parent
                    text: cell.modelData.id
                    font.family: "Noto Color Emoji"
                    font.pixelSize: Theme.px(26)
                }
                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pick(cell.modelData)
                }
            }

            Label {
                visible: grid.count === 0
                x: Theme.px(14)
                y: Theme.px(18)
                text: "No matching emoji"
                color: Theme.sub
            }
        }

        Label {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.px(8)
            text: root.chosen?.name ?? ""
            size: 14
            color: Theme.sub
            elide: Text.ElideRight
        }
    }
}
