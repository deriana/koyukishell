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
    readonly property bool dateFits: Config.bar.dateOn && (!Config.bar.clockOn || length(false, true) <= room)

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
    visible: Config.bar.visualizer || Config.bar.clockOn || Config.bar.dateOn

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

            // Heights from the design, shown small and still while nothing plays.
            readonly property list<real> rest: [4, 7, 11, 8, 5, 9, 14, 10, 6, 4, 8, 13, 16, 11, 7, 5, 9, 12, 7, 4]
            readonly property int count: root.vertical ? 7 : 20

            Layout.alignment: Qt.AlignCenter
            implicitWidth: Theme.px(count * 4 - 1)
            implicitHeight: Theme.px(16)

            Repeater {
                model: viz.count

                Rectangle {
                    required property int index
                    readonly property real level: Visualizer.levels[index] ?? viz.rest[index] / 64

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
