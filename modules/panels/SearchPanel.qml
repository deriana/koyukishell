import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

// A panel with a search field over a list. The mouse only tints a row; the
// keyboard owns the selection, so the two never fight.
CenterPanel {
    id: root

    property alias query: search.text
    property alias placeholder: search.placeholder
    property alias delegate: list.delegate
    // What makes two entries the same one, for plain objects.
    property alias entryKey: entries.objectProp
    property var results: []
    property int most: 60 // rows made so far; more come while scrolling
    property bool footed: false
    property string emptyText: "Nothing found"
    default property alias footer: foot.data

    signal picked(entry: var)
    signal pickedShift(entry: var)

    function move(step: int): void {
        if (list.count > 0)
            select((list.currentIndex + step + list.count) % list.count);
    }

    function select(index: int): void {
        list.currentIndex = Math.max(0, Math.min(list.count - 1, index));
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }

    function toTop(): void {
        list.currentIndex = 0;
        list.positionViewAtBeginning();
    }

    onOpened: {
        most = 60;
        search.text = "";
        toTop();
        list.pointing = false;
        search.focusField();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.px(12)
        anchors.bottomMargin: foot.visible ? Theme.px(12) : 0
        spacing: Theme.px(10)

        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier;
            if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || ctrl && event.key === Qt.Key_N)
                root.move(1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || ctrl && event.key === Qt.Key_P)
                root.move(-1);
            else if (event.key === Qt.Key_PageDown)
                root.select(list.currentIndex + 6);
            else if (event.key === Qt.Key_PageUp)
                root.select(list.currentIndex - 6);
            else
                return;
            list.pointing = false;
            event.accepted = true;
        }

        InputField {
            id: search

            Layout.fillWidth: true
            implicitHeight: Theme.px(52)
            size: 17
            icon: "search"
            onTextChanged: Qt.callLater(root.toTop) // once the results have followed
            onAccepted: {
                if (list.currentIndex >= 0 && list.currentIndex < root.results.length)
                    root.picked(root.results[list.currentIndex]);
            }
            onAcceptedShift: {
                if (list.currentIndex >= 0 && list.currentIndex < root.results.length)
                    root.pickedShift(root.results[list.currentIndex]);
            }
        }

        ListView {
            id: list

            // Set by a real movement over a row, cleared by the arrow keys.
            property bool pointing: false

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Theme.px(2)
            bottomMargin: foot.visible ? 0 : Theme.px(12)
            // The view moves only when told to, by the wheel below or by select().
            // Its own scrolling and following could pull it back mid-scroll.
            interactive: false
            pixelAligned: true
            highlightFollowsCurrentItem: false
            keyNavigationEnabled: false
            model: ScriptModel {
                id: entries

                values: root.results.slice(0, root.most)
            }
            onContentYChanged: {
                if (count < root.results.length && contentY + 2 * height > contentHeight)
                    root.most = count + 60;
            }
            onCountChanged: {
                if (count > 0 && currentIndex < 0)
                    currentIndex = 0;
            }

            WheelScroll {
                view: list
            }

            Label {
                visible: list.count === 0
                x: Theme.px(14)
                y: Theme.px(18)
                text: root.emptyText
                color: Theme.sub
            }
        }

        RowLayout {
            id: foot

            visible: root.footed
            Layout.alignment: Qt.AlignRight
            spacing: Theme.px(8)
        }
    }
}
