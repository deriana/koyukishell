import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

Pill {
    id: root

    readonly property string timeFormat: ({
            "12h": "h:mm AP",
            "seconds": "HH:mm:ss"
        })[Config.bar.clock] ?? "HH:mm"
    readonly property string dateFormat: ({
            "short": "dd/MM",
            "long": "dddd d MMMM"
        })[Config.bar.date] ?? "ddd d MMM"

    property string open: ""

    // On a narrow screen the visualizer goes first, then the date, never the time.
    // Reckoned from the words, since what is hidden has no size of its own.
    property real room: Infinity
    readonly property bool vizFits: Config.bar.visualizer && length(true, true) <= room
    readonly property bool dateFits: Config.bar.dateOn && !crowded && (!Config.bar.clockOn || length(false, true) <= room)

    // The song takes what is left beside the rest, up to a limit. It stays through the
    // short silence between two songs.
    property bool songOn: false
    readonly property string songText: {
        const player = Players.active;
        const title = Lyrics.tidy(player?.trackTitle ?? "");
        const artist = Lyrics.tidy(player?.trackArtist ?? "");
        return Config.bar.songAs === "both" && title && artist ? `${title} – ${artist}` : title;
    }
    readonly property bool songWanted: Config.bar.song && !vertical && songText !== "" && (Players.active?.isPlaying ?? false)
    readonly property real songMost: Theme.px(Config.bar.songAs === "both" ? 220 : 150)
    // The song stands in for the date where both would push this out of the middle.
    property real balanced: Infinity // the most that still fits there
    readonly property bool crowded: {
        const gap = Theme.px(14);
        return songOn && length(vizFits, true) + gap + Math.min(words.implicitWidth, songMost) > balanced && room - length(vizFits, false) - gap >= Theme.px(60);
    }
    readonly property real songRoom: Math.min(songMost, room - length(vizFits, dateFits) - Theme.px(14))

    onSongWantedChanged: {
        if (songWanted)
            songOn = true;
        else
            songEnd.restart();
    }
    Component.onCompleted: songOn = songWanted

    Timer {
        id: songEnd

        interval: 1200
        onTriggered: root.songOn = root.songWanted
    }

    function length(viz: bool, date: bool): real {
        const lines = text => text.split("\n").length * face.height;
        const time = vertical ? Theme.px(22) + lines(timeText) : Theme.px(24) + face.advanceWidth(timeText);
        const day = vertical ? Theme.px(5) + lines(dateText) : Theme.px(14) + face.advanceWidth(dateText);
        return Theme.px(vertical ? 28 : 36) + (viz && Config.bar.visualizer ? Theme.px(vertical ? 32 : 93) : 0) + (Config.bar.clockOn ? time : 0) + (date && Config.bar.dateOn ? day : 0);
    }

    readonly property string timeText: {
        const time = Qt.formatDateTime(clock.date, root.timeFormat);
        return root.vertical ? time.replace(" ", ":").split(":").join("\n") : time;
    }
    readonly property string dateText: Qt.formatDateTime(clock.date, root.vertical ? (Config.bar.date === "short" ? "dd\nMM" : "ddd\nd") : root.dateFormat)

    FontMetrics {
        id: face

        font: dateLabel.font
    }

    signal toggled(string name)

    inset: 18
    visible: Config.bar.visualizer || songOn || Config.bar.clockOn || Config.bar.dateOn

    SystemClock {
        id: clock

        precision: Config.bar.clock === "seconds" ? SystemClock.Seconds : SystemClock.Minutes
    }

    BarItem {
        visible: root.vizFits
        vertical: root.vertical
        button: true
        pad: 5
        active: root.open === "music"
        onClicked: root.toggled("music")

        Item {
            id: viz

            readonly property int count: root.vertical ? 7 : 20

            Layout.alignment: Qt.AlignCenter
            implicitWidth: Theme.px(count * 4 - 1)
            implicitHeight: Theme.px(16)

            Repeater {
                model: viz.count

                Rectangle {
                    required property int index
                    readonly property real level: Visualizer.level(index)

                    readonly property bool dot: Config.bar.visualizerAs === "dots"

                    x: Theme.px(index * 4)
                    y: dot ? (viz.height - height) * (1 - Math.min(1, level)) : viz.height - height
                    width: (Config.bar.visualizerAs === "thin" ? 1.2 : 2.5) * Config.theme.scale
                    height: dot ? width : Math.max(Theme.px(2), viz.height * Math.min(1, level))
                    radius: width / 2
                    color: Theme.accent
                    antialiasing: true
                }
            }
        }
    }

    BarItem {
        visible: song.width > 0
        vertical: root.vertical
        button: true
        pad: 5
        active: root.open === "music" && !root.vizFits
        onClicked: root.toggled("music")

        Item {
            id: song

            // Too little room for words is no room.
            readonly property real wanted: root.songOn && root.songRoom >= Theme.px(60) ? Math.min(Math.ceil(words.implicitWidth), root.songRoom) : 0

            Layout.alignment: Qt.AlignCenter
            implicitWidth: wanted
            implicitHeight: words.implicitHeight
            clip: true

            Behavior on implicitWidth {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutCubic
                }
            }

            Label {
                id: words

                width: song.wanted > 0 ? song.wanted : song.width
                text: root.songText
                elide: Text.ElideRight
                maximumLineCount: 1
                opacity: root.songOn ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                    }
                }
            }
        }
    }

    BarItem {
        visible: Config.bar.clockOn || root.dateFits
        vertical: root.vertical
        gap: root.vertical ? 5 : 7
        button: true
        active: root.open === "calendar"
        onClicked: root.toggled("calendar")

        Icon {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.clockOn
            name: "clock"
            color: Theme.accent
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.clockOn
            text: root.timeText
            horizontalAlignment: Text.AlignHCenter
        }
        Label {
            id: dateLabel

            Layout.alignment: Qt.AlignCenter
            Layout.leftMargin: root.vertical || !Config.bar.clockOn ? 0 : Theme.px(7)
            visible: root.dateFits
            text: root.dateText
            color: Theme.sub
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
