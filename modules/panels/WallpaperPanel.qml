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
    property var viewed: null // the one shown up close
    // Follows a picture from the web to the file it becomes.
    readonly property var detail: viewed?.key ? pictures.find(p => p.key === viewed.key) ?? Wallpapers.found.find(w => w.id.includes("wallhaven-" + viewed.key)) ?? viewed : viewed
    onDetailChanged: if (detail)
        close.last = detail
    readonly property bool browsing: Wallhaven.browsing && search.text.trim() === ""
    readonly property bool searching: search.text.trim() !== "" || browsing
    // One already saved keeps its file as its id, so it is not fetched twice.
    readonly property list<var> online: Wallhaven.pictures.map(p => Object.assign({ id: Wallpapers.found.find(w => w.id.includes("wallhaven-" + p.key))?.id ?? "online:" + p.key }, p))
    readonly property list<var> pictures: {
        const own = browsing ? [] : Wallpapers.search(search.text);
        return searching ? [...own, ...online.filter(p => !own.some(w => w.id === p.id))] : own;
    }
    readonly property string status: {
        if (Wallhaven.problem)
            return Wallhaven.problem;
        if (Wallhaven.failed)
            return "Could not reach Wallhaven";
        if (Wallhaven.loading && Wallhaven.page === 0)
            return browsing ? "Asking Wallhaven" : "Searching Wallhaven";
        return Wallhaven.total > 0 ? `${Wallhaven.total} on Wallhaven` : "";
    }

    function show(picture: var): void {
        if (!picture)
            return;
        Wallhaven.problem = "";
        close.place = "both";
        viewed = picture;
        close.forceActiveFocus();
    }
    function back(): void {
        viewed = null;
        search.focusField();
    }
    // Leafs through them without going back to the list.
    function leaf(by: int): void {
        mine.step(by);
        const place = close.place;
        show(pictures[mine.currentIndex]);
        close.place = place;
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
        Wallhaven.browse(false);
        search.text = "";
        mine.currentIndex = -1;
        viewed = null;
        mine.positionViewAtIndex(Math.max(0, Wallpapers.all.findIndex(w => w.id === Wallpapers.current)), GridView.Contain);
        search.focusField();
    }

    ColumnLayout {
        id: body

        x: Theme.px(22)
        y: Theme.px(12)
        width: parent.width - Theme.px(44)
        spacing: Theme.px(6)

        // Escape goes back a step: out of one picture, out of the search, out of the panel.
        Keys.onEscapePressed: event => {
            event.accepted = root.viewed !== null || root.searching;
            if (root.viewed)
                root.back();
            else if (search.text === "")
                Wallhaven.browse(false);
            else
                search.text = "";
        }
        Keys.onPressed: event => {
            const across = { [Qt.Key_Right]: 1, [Qt.Key_Left]: -1 }[event.key] ?? 0;
            const down = { [Qt.Key_Down]: 1, [Qt.Key_Up]: -1 }[event.key] ?? 0;
            event.accepted = true;
            if (root.viewed && across)
                root.leaf(across);
            else if (root.viewed && down)
                close.step(down);
            else if (root.viewed && [Qt.Key_Return, Qt.Key_Enter].includes(event.key))
                root.use(root.detail, close.place);
            else if (root.viewed && event.key === Qt.Key_Backspace)
                root.back();
            else if (across || down)
                mine.step(across + down * 4);
            else
                event.accepted = false;
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(10)

            IconButton {
                visible: root.viewed !== null
                Layout.leftMargin: -Theme.px(8)
                icon: "left"
                iconSize: 19
                side: 36
                onClicked: root.back()
            }
            Label {
                Layout.fillWidth: true
                text: root.viewed ? root.detail.name : root.browsing ? "Discover" : "Wallpaper"
                size: 18
                elide: Text.ElideRight
            }
            // A look around, for who has nothing to search for.
            IconButton {
                visible: root.viewed === null
                icon: "compass"
                iconSize: 21
                side: 38
                round: 14
                color: Wallhaven.browsing ? Theme.accent : Theme.field
                iconColor: Wallhaven.browsing ? Theme.ink : Theme.text
                onClicked: {
                    search.text = "";
                    Wallhaven.browse(!Wallhaven.browsing);
                    mine.currentIndex = -1;
                    mine.positionViewAtBeginning();
                    search.focusField();
                }
            }
            InputField {
                id: search

                visible: root.viewed === null
                Layout.preferredWidth: Theme.px(292)
                implicitHeight: Theme.px(38)
                size: 15
                icon: "search"
                placeholder: "Search online"
                onTextChanged: {
                    Wallhaven.search(text);
                    mine.currentIndex = -1;
                    mine.positionViewAtBeginning();
                }
                onAccepted: root.show(root.pictures[mine.currentIndex])
            }
            IconButton {
                Layout.rightMargin: -Theme.px(8)
                icon: "close"
                iconSize: 19
                side: 36
                onClicked: Panels.close()
            }
        }

        // The list and one picture take turns.
        Item {
            Layout.fillWidth: true
            implicitHeight: root.viewed ? close.implicitHeight : list.implicitHeight

            Behavior on implicitHeight {
                enabled: root.visible
                NumberAnimation {
                    duration: Theme.quick + 60
                    easing.type: Easing.OutCubic
                }
            }

            ColumnLayout {
                id: list

                readonly property bool on: root.viewed === null

                width: parent.width
                spacing: Theme.px(6)
                enabled: on
                visible: opacity > 0
                opacity: on ? 1 : 0
                x: on ? 0 : -Theme.px(28)

                Behavior on opacity {
                    NumberAnimation {
                        duration: list.on ? Theme.quick : 80
                    }
                }
                Behavior on x {
                    NumberAnimation {
                        duration: Theme.quick + 60
                        easing.type: Easing.OutCubic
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
                    coming: !root.searching || !Wallhaven.loading ? 0 : Wallhaven.page === 0 ? 12 : 4
                    // Later, since what comes changes the list that is being laid out.
                    onNearEnd: if (root.searching)
                        Qt.callLater(Wallhaven.more)
                    current: Wallpapers.current
                    locked: Wallpapers.locked
                    pictures: root.pictures
                    onPicked: picture => root.show(picture)

                    TextButton {
                        visible: root.searching && Wallhaven.failed && !Wallhaven.loading && root.pictures.length === 0
                        x: Theme.px(6)
                        y: Theme.px(10)
                        text: "Try again"
                        onClicked: Wallhaven.again()
                    }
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
            PictureDetail {
                id: close

                property var last: null // stays while it fades out

                width: parent.width
                height: parent.height
                picture: root.detail ?? last
                shown: root.viewed !== null
                enabled: shown
                visible: opacity > 0
                opacity: shown ? 1 : 0
                x: shown ? 0 : Theme.px(28)
                onChosen: place => root.use(root.detail, place)

                Behavior on opacity {
                    NumberAnimation {
                        duration: close.shown ? Theme.quick : 80
                    }
                }
                Behavior on x {
                    NumberAnimation {
                        duration: Theme.quick + 60
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}
