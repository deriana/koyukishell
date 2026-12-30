import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// Pictures and colours. It sits low and leaves the screen undimmed, so the
// change can be seen as it is made.
CenterPanel {
    id: root

    name: "wallpaper"
    cardWidth: 720
    cardHeight: (body.implicitHeight + Theme.px(34)) / Config.theme.scale
    dimmed: false
    low: true
    onOpened: {
        Wallpapers.refresh();
        search.text = "";
        mine.currentIndex = -1;
        mine.positionViewAtIndex(Math.max(0, Wallpapers.all.findIndex(w => w.id === Wallpapers.current)), GridView.Contain);
        search.focusField();
    }

    ColumnLayout {
        id: body

        x: Theme.px(22)
        y: Theme.px(12)
        width: parent.width - Theme.px(44)
        spacing: Theme.px(6)

        Keys.onPressed: event => {
            const steps = { [Qt.Key_Down]: 4, [Qt.Key_Up]: -4, [Qt.Key_Right]: 1, [Qt.Key_Left]: -1 };
            if (!(event.key in steps))
                return;
            mine.step(steps[event.key]);
            event.accepted = true;
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(10)

            Label {
                Layout.fillWidth: true
                text: "Wallpaper"
                size: 18
            }
            InputField {
                id: search

                Layout.preferredWidth: Theme.px(292)
                implicitHeight: Theme.px(38)
                size: 15
                icon: "search"
                placeholder: "Search"
                onAccepted: {
                    const picture = mine.pictures[mine.currentIndex];
                    if (picture)
                        Wallpapers.apply(picture.id);
                }
            }
            IconButton {
                Layout.rightMargin: -Theme.px(8)
                icon: "close"
                iconSize: 19
                side: 36
                onClicked: Panels.close()
            }
        }

        PictureGrid {
            id: mine

            Layout.fillWidth: true
            Layout.rightMargin: -Theme.px(12)
            cellHeight: Theme.px(133)
            implicitHeight: Theme.px(290)
            current: Wallpapers.current
            pictures: Wallpapers.search(search.text)
            onPicked: picture => Wallpapers.apply(picture.id)
        }

        ColourRow {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(10)
        }
    }
}
