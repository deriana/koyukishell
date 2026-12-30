import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import "../../config/palette.js" as Palette

// Pictures and colours, over the whole screen. The picture in the middle fills it and lends
// the shell its colours, but only to look at: the desktop changes with Enter.
PanelWindow {
    id: root

    readonly property bool shown: Panels.open === "wallpaper"
    property real reveal: shown ? 1 : 0
    property bool filtering: false // the row with shape, size and colour is open
    property bool typed: false // the next Enter belongs to the search
    property string place: "both"
    property string chosen: "" // the id of the one in the middle
    property bool leaving: false // close once the desktop has it
    property var facts: ({})
    readonly property var picture: pictures[strip.current] ?? null
    readonly property bool fromWeb: picture?.id.startsWith("online:") ?? false
    readonly property bool browsing: Wallhaven.browsing && search.text.trim() === ""
    readonly property bool searching: search.text.trim() !== "" || browsing
    readonly property list<var> places: [{ id: "home", name: "Desktop" }, { id: "lock", name: "Lock screen" }, { id: "both", name: "Both" }]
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
    readonly property bool inUse: {
        const home = picture?.id === Wallpapers.current, lock = picture?.id === Wallpapers.locked;
        return place === "home" ? home : place === "lock" ? lock : home && lock;
    }

    function use(): void {
        if (!picture || Wallhaven.busy)
            return;
        Wallhaven.problem = "";
        leaving = place !== "lock";
        if (leaving && picture.id === Wallpapers.current)
            Qt.callLater(Panels.close); // nothing on the desktop will say that it is done
        if (fromWeb)
            Wallhaven.fetch(picture, place);
        else
            Wallpapers.apply(picture.id, place);
    }
    function turnPlace(by: int): void {
        const at = places.findIndex(p => p.id === place);
        place = places[(at + by + places.length) % places.length].id;
    }
    function fromStart(): void {
        chosen = "";
        strip.jump(0);
    }
    // The colours it would bring, unless they are fixed.
    function lend(tone: string): void {
        if (!shown || !picture)
            return;
        Theme.trial = Config.theme.palette === "Auto" ? { picture: picture.id, tone: tone } : null;
    }
    function weight(bytes: real): string {
        return bytes >= 1e6 ? `${(bytes / 1e6).toFixed(bytes >= 1e7 ? 0 : 1)} MB` : `${Math.round(bytes / 1e3)} KB`;
    }

    screen: Panels.screen
    visible: shown || reveal > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "koyuki-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: {
        if (!shown) {
            rest.stop();
            full.stop();
            Theme.trial = null;
            return;
        }
        Wallpapers.refresh();
        Wallhaven.browse(false);
        Wallhaven.problem = "";
        search.text = "";
        typed = leaving = false;
        place = "both";
        backdrop.start(Wallpapers.source, Wallpapers.current === "stairs");
        backdrop.wanted = Wallpapers.source;
        backdrop.video = "";
        chosen = Wallpapers.current;
        strip.jump(Math.max(0, pictures.findIndex(p => p.id === chosen)));
        look();
        search.focusField();
    }
    // The list changes under it: a new file, a search, a picture from the web that became a file.
    onPicturesChanged: {
        const at = pictures.findIndex(p => p.id === chosen || p.key && chosen === "online:" + p.key);
        if (at !== strip.current)
            strip.jump(at < 0 ? Math.min(strip.current, pictures.length - 1) : at);
        look();
    }

    function look(): void {
        if (!shown)
            return;
        chosen = picture?.id ?? "";
        rest.restart();
        full.stop();
    }

    Behavior on reveal {
        NumberAnimation {
            duration: Theme.quick + 60
            easing.type: Easing.OutCubic
        }
    }

    Connections {
        target: Wallpapers
        function onCurrentChanged(): void {
            if (!root.shown || !root.leaving)
                return;
            // Known already, so the colours do not go back for a moment.
            if (Theme.trial?.tone)
                Config.theme.tone = Theme.trial.tone;
            Panels.close();
        }
    }
    Connections {
        target: Wallhaven
        function onProblemChanged(): void {
            if (Wallhaven.problem)
                root.leaving = false;
        }
    }
    Connections {
        target: Config.theme
        function onPaletteChanged(): void {
            root.lend(Theme.trial?.tone ?? Config.theme.tone);
            rest.restart();
        }
    }

    // Leafing past does not load every picture in full.
    Timer {
        id: rest

        interval: 140
        onTriggered: {
            const picture = root.picture;
            if (!picture)
                return;
            backdrop.upward = picture.id === "stairs";
            backdrop.video = "";
            reader.running = false;
            if (root.fromWeb) {
                backdrop.wanted = picture.thumb;
                root.facts = { size: picture.name, bytes: picture.bytes ?? 0 };
                root.lend(picture.tone);
                full.interval = 550;
            } else {
                backdrop.wanted = Wallpapers.stillOf(picture.id);
                root.facts = {};
                reader.command = ["sh", "-c", 'stat -Lc "bytes=%s" "$1"; ffprobe -v error -select_streams v:0 -show_entries stream=width,height:format=duration -of default=nw=1 "$1" 2>/dev/null', "sh", Wallpapers.pathOf(picture.id)];
                reader.running = true;
                if (Theme.wallpaperPalettes[picture.id])
                    root.lend("");
                toner.source = Theme.wallpaperPalettes[picture.id] ? "" : Wallpapers.thumbOf(picture.id);
                full.interval = 350;
            }
            full.restart();
        }
    }
    // The large file from the web, or the video, for who stays.
    Timer {
        id: full

        onTriggered: {
            if (root.fromWeb)
                backdrop.wanted = root.picture.path;
            else if (root.picture?.moving && Config.theme.motion)
                backdrop.video = Wallpapers.sourceOf(root.picture.id);
        }
    }
    ColorQuantizer {
        id: toner

        depth: 4
        rescaleSize: 96
        onColorsChanged: {
            const tone = Palette.toneOf(colors.map(c => c.toString().replace(/^#ff(?=.{6}$)/i, "#")));
            if (tone && !root.fromWeb && !Theme.wallpaperPalettes[root.picture?.id])
                root.lend(tone);
        }
    }
    Process {
        id: reader

        stdout: StdioCollector {
            onStreamFinished: {
                const now = {};
                for (const line of text.split("\n")) {
                    const [name, value] = line.split("=");
                    now[name] = Number(value);
                }
                root.facts = { size: now.width ? `${now.width} × ${now.height}` : "", bytes: now.bytes, seconds: root.picture?.moving ? now.duration : 0 };
            }
        }
    }

    Item {
        id: all

        anchors.fill: parent
        opacity: root.reveal

        Rectangle {
            anchors.fill: parent
            color: Theme.base
        }
        PictureBackdrop {
            id: backdrop

            anchors.fill: parent
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.alpha(Theme.shade, 0.5)
                }
                GradientStop {
                    position: 0.3
                    color: Qt.alpha(Theme.shade, 0.22)
                }
                GradientStop {
                    position: 0.62
                    color: Qt.alpha(Theme.shade, 0.3)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Theme.shade, 0.72)
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: Panels.close()
        }

        // Escape goes back a step: out of the search, then out of here.
        Keys.onPressed: event => {
            const across = { [Qt.Key_Right]: 1, [Qt.Key_Left]: -1, [Qt.Key_PageDown]: 5, [Qt.Key_PageUp]: -5 }[event.key] ?? 0;
            const turn = { [Qt.Key_Down]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Up]: -1, [Qt.Key_Backtab]: -1 }[event.key] ?? 0;
            event.accepted = true;
            if (event.key === Qt.Key_Escape) {
                if (search.text !== "")
                    search.text = "";
                else if (Wallhaven.browsing)
                    Wallhaven.browse(false);
                else
                    Panels.close();
            } else if (across) {
                strip.step(across);
            } else if (turn) {
                root.turnPlace(turn);
            } else {
                event.accepted = false;
            }
        }

        PictureStrip {
            id: strip

            // Between the search and the card below, a little smaller where that is tight.
            readonly property real ceiling: tools.y + tools.height
            readonly property real room: dock.y - ceiling

            width: parent.width
            height: Math.min(root.height * 0.46, room - Theme.px(48))
            y: ceiling + (room - height) / 2 + Theme.px(24) * (1 - root.reveal)
            reveal: root.reveal
            pictures: root.pictures
            coming: !root.searching || !Wallhaven.loading ? 0 : Wallhaven.page === 0 ? 8 : 4
            home: Wallpapers.current
            locked: Wallpapers.locked
            busy: Wallhaven.busy
            sharp: root.fromWeb && backdrop.wanted === root.picture.path ? root.picture.path : ""
            onMoved: {
                root.typed = false;
                root.look();
            }
            onPicked: root.use()
            // Later, since what comes changes the list that is being laid out.
            onNearEnd: if (root.searching)
                Qt.callLater(Wallhaven.more)
        }

        ColumnLayout {
            visible: root.pictures.length === 0 && !(root.searching && Wallhaven.loading)
            anchors.horizontalCenter: parent.horizontalCenter
            y: strip.y + (strip.height - height) / 2
            spacing: Theme.px(14)

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: Wallhaven.failed ? "Could not reach Wallhaven" : Wallhaven.narrowed ? "No pictures match these filters" : "No pictures match. Try one of these"
                size: 18
                color: "#ffffff"
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.px(8)

                TextButton {
                    visible: Wallhaven.failed
                    primary: true
                    text: "Try again"
                    onClicked: Wallhaven.again()
                }
                TextButton {
                    visible: !Wallhaven.failed && Wallhaven.narrowed
                    primary: true
                    text: "Reset filters"
                    onClicked: Wallhaven.reset()
                }
                Repeater {
                    model: Wallhaven.failed || Wallhaven.narrowed ? [] : ["city", "sakura", "sea", "night"]

                    TextButton {
                        required property string modelData

                        primary: true
                        text: modelData
                        onClicked: search.text = modelData
                    }
                }
            }
        }

        Rectangle {
            id: tools

            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.px(24) - Theme.px(14) * (1 - root.reveal)
            width: lines.implicitWidth + Theme.px(20)
            height: lines.implicitHeight + Theme.px(20)
            radius: Theme.radius(24)
            color: Theme.panel

            Behavior on height {
                enabled: root.shown
                NumberAnimation {
                    duration: Theme.quick
                    easing.type: Easing.OutCubic
                }
            }

            MouseArea {
                anchors.fill: parent
            }
            ColumnLayout {
                id: lines

                x: Theme.px(10)
                y: Theme.px(10)
                spacing: Theme.px(10)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(8)

                    // A look around, for who has nothing to search for.
                    IconButton {
                        icon: "compass"
                        iconSize: 21
                        side: 42
                        round: 15
                        color: Wallhaven.browsing ? Theme.accent : Theme.field
                        iconColor: Wallhaven.browsing ? Theme.ink : Theme.text
                        onClicked: {
                            search.text = "";
                            Wallhaven.browse(!Wallhaven.browsing);
                            root.fromStart();
                            search.focusField();
                        }
                    }
                    InputField {
                        id: search

                        Layout.fillWidth: true
                        Layout.preferredWidth: Theme.px(400)
                        icon: "search"
                        placeholder: "Search yours and Wallhaven"
                        horizontalKeys: false
                        onSideways: step => strip.step(step)
                        onTextChanged: {
                            Wallhaven.search(text);
                            root.typed = text.trim() !== "";
                            if (root.shown)
                                root.fromStart();
                        }
                        onAccepted: {
                            if (root.typed)
                                root.typed = false;
                            else
                                root.use();
                        }
                    }
                    IconButton {
                        icon: "close"
                        iconSize: 19
                        side: 42
                        onClicked: Panels.close()
                    }
                }
                RowLayout {
                    visible: root.searching
                    Layout.fillWidth: true
                    spacing: Theme.px(8)

                    Segments {
                        options: Wallhaven.sorts
                        current: Config.pictures.sort
                        onPicked: id => {
                            Wallhaven.choose("sort", id);
                            root.fromStart();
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
                            root.fromStart();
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
                    onChanged: root.fromStart()
                }
            }
        }

        Rectangle {
            id: dock

            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - Theme.px(28) + Theme.px(20) * (1 - root.reveal)
            width: Math.min(Theme.px(760), parent.width - Theme.px(40))
            height: under.implicitHeight + Theme.px(32)
            radius: Theme.radius(26)
            color: Theme.panel

            MouseArea {
                anchors.fill: parent
            }
            ColumnLayout {
                id: under

                x: Theme.px(20)
                y: Theme.px(16)
                width: parent.width - x * 2
                spacing: Theme.px(14)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(12)

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(2)

                        Label {
                            Layout.fillWidth: true
                            text: root.picture ? (root.fromWeb ? "From Wallhaven" : root.picture.name) : " "
                            textFormat: Text.PlainText
                            size: 18
                            elide: Text.ElideRight
                        }
                        Label {
                            readonly property bool wrong: Wallhaven.problem !== "" || root.searching && Wallhaven.failed

                            Layout.fillWidth: true
                            text: {
                                if (wrong || root.searching && root.pictures.length === 0)
                                    return root.status;
                                const f = root.facts;
                                return [`${strip.current + 1} of ${root.searching ? Math.max(Wallhaven.total, root.pictures.length) : root.pictures.length}`, f.size, f.bytes > 0 ? root.weight(f.bytes) : "", f.seconds > 0 ? `${f.seconds.toFixed(f.seconds < 10 ? 1 : 0)} s` : ""].filter(t => t).join("   ");
                            }
                            size: 14
                            color: wrong ? Theme.alert : Theme.sub
                            elide: Text.ElideRight
                        }
                    }
                    Segments {
                        options: root.places
                        current: root.place
                        onPicked: id => root.place = id
                    }
                    TextButton {
                        Layout.preferredWidth: Theme.px(96)
                        implicitHeight: Theme.px(40)
                        primary: !root.inUse
                        enabled: root.picture !== null && Wallhaven.busy === ""
                        text: Wallhaven.busy ? "Getting it" : root.inUse ? "In use" : "Use it"
                        onClicked: root.use()
                    }
                }
                ColourRow {
                    visible: !root.searching
                    Layout.fillWidth: true
                }
            }
        }
    }
}
