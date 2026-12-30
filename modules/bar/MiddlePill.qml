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

    signal toggled(string name)

    inset: 18

    SystemClock {
        id: clock

        precision: Config.bar.clock === "seconds" ? SystemClock.Seconds : SystemClock.Minutes
    }

    BarItem {
        visible: Config.bar.visualizer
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

                    x: Theme.px(index * 4)
                    y: viz.height - height
                    width: 2.5 * Config.theme.scale
                    height: Math.max(Theme.px(2), viz.height * Math.min(1, level))
                    radius: width / 2
                    color: Theme.accent
                    antialiasing: true
                }
            }
        }
    }

    BarItem {
        vertical: root.vertical
        gap: root.vertical ? 5 : 7
        button: true
        active: root.open === "calendar"
        onClicked: root.toggled("calendar")

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: "clock"
            color: Theme.accent
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            text: {
                const time = Qt.formatDateTime(clock.date, root.timeFormat);
                return root.vertical ? time.replace(" ", ":").split(":").join("\n") : time;
            }
            horizontalAlignment: Text.AlignHCenter
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            Layout.leftMargin: root.vertical ? 0 : Theme.px(7)
            text: Qt.formatDateTime(clock.date, root.vertical ? (Config.bar.date === "short" ? "dd\nMM" : "ddd\nd") : root.dateFormat)
            color: Theme.sub
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
