import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// Pictures and colours. It sits low and leaves the screen undimmed, so the
// change can be seen as it is made.
CenterPanel {
    id: root

    property bool filtering: false // the row with shape, size and colour is open
    readonly property bool searching: search.text.trim() !== ""
    // One already saved keeps its file as its id, so it is not fetched twice.
    readonly property list<var> online: Wallhaven.pictures.map(p => Object.assign({ id: Wallpapers.found.find(w => w.id.includes("wallhaven-" + p.key))?.id ?? "online:" + p.key }, p))
    readonly property list<var> pictures: {
        const own = Wallpapers.search(search.text);
        return searching ? [...own, ...online.filter(p => !own.some(w => w.id === p.id))] : own;
    }
    readonly property string status: {
        if (Wallhaven.problem)
            return Wallhaven.problem;
        if (Wallhaven.failed)
            return "Could not reach Wallhaven";
        if (Wallhaven.loading && Wallhaven.page === 0)
            return "Searching Wallhaven";
        return Wallhaven.total > 0 ? `${Wallhaven.total} on Wallhaven` : "";
    }

    function use(picture: var, where: string): void {
        if (!picture)
            return;
        if (picture.id.startsWith("online:"))
            Wallhaven.fetch(picture, where);
        else
            Wallpapers.apply(picture.id, where);
    }

    name: "wallpaper"
    cardWidth: 720
    cardHeight: (body.implicitHeight + Theme.px(34)) / Config.theme.scale
    dimmed: false
    low: true
    onOpened: {
        Wallpapers.refresh();
        search.text = "";
        mine.currentIndex = -1;
        mine.asking = "";
        mine.positionViewAtIndex(Math.max(0, Wallpapers.all.findIndex(w => w.id === Wallpapers.current)), GridView.Contain);
        search.focusField();
    }

    ColumnLayout {
        id: body

        x: Theme.px(22)
        y: Theme.px(12)
        width: parent.width - Theme.px(44)
        spacing: Theme.px(6)

        // The first Escape leaves the search, the next one the panel.
        Keys.onEscapePressed: event => {
            event.accepted = root.searching || mine.asking !== "";
            if (mine.asking !== "")
                mine.asking = "";
            else
                search.text = "";
        }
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
                placeholder: "Search online"
                onTextChanged: {
                    Wallhaven.search(text);
                    mine.asking = "";
                    mine.currentIndex = -1;
                    mine.positionViewAtBeginning();
                }
                onAccepted: mine.accept()
            }
            IconButton {
                Layout.rightMargin: -Theme.px(8)
                icon: "close"
                iconSize: 19
                side: 36
                onClicked: Panels.close()
            }
        }

        RowLayout {
            visible: root.searching
            Layout.fillWidth: true
            Layout.bottomMargin: Theme.px(6)
            spacing: Theme.px(8)

            Segments {
                options: Wallhaven.sorts
                current: Config.pictures.sort
                onPicked: id => {
                    Wallhaven.choose("sort", id);
                    mine.positionViewAtBeginning();
                }
            }
            Item {
                Layout.fillWidth: true
            }
            Segments {
                options: Wallhaven.kinds
                current: Config.pictures.kind
                onPicked: id => {
                    Wallhaven.choose("kind", id);
                    mine.positionViewAtBeginning();
                }
            }
            IconButton {
                icon: "sliders"
                side: 40
                round: 14
                color: root.filtering ? Theme.tint(0.16) : Theme.field
                iconColor: Wallhaven.narrowed ? Theme.accent : Theme.text
                onClicked: root.filtering = !root.filtering
            }
        }
        PictureFilters {
            visible: root.searching && root.filtering
            Layout.fillWidth: true
            Layout.bottomMargin: Theme.px(6)
            onChanged: mine.positionViewAtBeginning()
        }
        Label {
            visible: root.searching && text !== ""
            Layout.leftMargin: Theme.px(6)
            text: root.status
            size: 14
            color: Wallhaven.failed || Wallhaven.problem ? Theme.alert : Theme.sub
        }

        PictureGrid {
            id: mine

            Layout.fillWidth: true
            Layout.rightMargin: -Theme.px(12)
            cellHeight: Theme.px(133)
            implicitHeight: Theme.px(root.searching ? 420 : 290)
            busy: Wallhaven.busy
            opacity: root.searching && Wallhaven.loading && Wallhaven.page === 0 ? 0.45 : 1
            onNearEnd: if (root.searching)
                Wallhaven.more()
            current: Wallpapers.current
            locked: Wallpapers.locked
            pictures: root.pictures
            onPicked: (picture, where) => root.use(picture, where)

            ColumnLayout {
                visible: root.searching && root.pictures.length === 0 && !Wallhaven.loading && !Wallhaven.failed
                x: Theme.px(6)
                y: Theme.px(10)
                spacing: Theme.px(12)

                Label {
                    text: Wallhaven.narrowed ? "No pictures match these filters." : "No pictures match. Try one of these."
                }
                TextButton {
                    visible: Wallhaven.narrowed
                    text: "Reset filters"
                    onClicked: Wallhaven.reset()
                }
                RowLayout {
                    visible: !Wallhaven.narrowed
                    spacing: Theme.px(8)

                    Repeater {
                        model: ["city", "sakura", "sea", "night"]

                        TextButton {
                            required property string modelData

                            text: modelData
                            onClicked: search.text = modelData
                        }
                    }
                }
            }
        }

        ColourRow {
            visible: !root.searching
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(10)
        }
    }
}
