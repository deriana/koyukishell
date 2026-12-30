import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.components
import qs.services

// The time on the wallpaper, with the date, the weather and the next day off below.
Item {
    id: root

    readonly property var spot: Config.home.place.split("-") // such as bottom-left, or center
    readonly property bool middle: spot.length === 1
    readonly property bool atRight: spot[1] === "right"
    readonly property int side: middle ? Text.AlignHCenter : atRight ? Text.AlignRight : Text.AlignLeft
    readonly property var next: Config.home.holidays ? Holidays.after(clock.date) : null
    readonly property int days: next ? Math.round((next.date - new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate(), 12)) / 86400000) : 99
    readonly property string today: Config.home.holidays && Holidays.byDate ? Holidays.daysOn(clock.date).filter(d => d.kind !== "day").map(d => d.name).join(", ") : ""

    function ask(): void {
        if (!Config.home.holidays)
            return;
        Holidays.need(clock.date.getFullYear());
        if (clock.date.getMonth() > 10)
            Holidays.need(clock.date.getFullYear() + 1);
    }

    anchors.fill: parent

    SystemClock {
        id: clock

        precision: Config.bar.clock === "seconds" ? SystemClock.Seconds : SystemClock.Minutes
    }
    Timer {
        interval: 600000
        repeat: true
        running: Config.home.holidays && Holidays.country !== ""
        triggeredOnStart: true
        onTriggered: root.ask()
    }

    // A soft shade behind it, for pictures that are bright there.
    Rectangle {
        id: shade

        readonly property real wide: Math.max(...column.children.map(c => c.visible ? c.implicitWidth : 0))

        x: column.x + (root.middle ? (column.width - wide) / 2 : root.atRight ? column.width - wide : 0) - Theme.px(20)
        y: column.y
        width: wide + Theme.px(40)
        height: column.height
        radius: Theme.px(60)
        visible: false
        color: "#000000"
    }
    MultiEffect {
        anchors.fill: shade
        source: shade
        opacity: 0.42
        blurEnabled: true
        blur: 1
        blurMax: 64
        blurMultiplier: 1
    }

    Column {
        id: column

        // Clear of the bar, on whichever side that is.
        readonly property real edge: Theme.px(84)

        x: root.middle ? (root.width - width) / 2 : root.atRight ? root.width - width - edge : edge
        y: root.middle ? (root.height - height) / 2 : root.spot[0] === "top" ? edge : root.height - height - edge
        width: Math.min(Theme.px(620), root.width - 2 * edge)

        // White on any picture, by a soft shadow.
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.9
            shadowBlur: 0.4
            shadowVerticalOffset: Theme.px(2)
        }

        component Words: Label {
            width: parent.width
            horizontalAlignment: root.side
            color: "#ffffff"
            elide: Text.ElideRight
        }

        Words {
            text: Config.clockText(clock.date)
            size: ({ small: 64, medium: 88 })[Config.home.size] ?? 116
            font.letterSpacing: -Theme.px(4)
        }
        Words {
            visible: Config.home.date
            text: clock.date.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM")
            size: 22
        }
        Row {
            visible: Config.home.weather && Weather.ready
            x: root.middle ? (parent.width - width) / 2 : root.atRight ? parent.width - width : 0
            topPadding: Theme.px(8)
            spacing: Theme.px(8)

            Icon {
                anchors.verticalCenter: words.verticalCenter
                name: Weather.icon
                size: 22
                color: "#ffffff"
            }
            Label {
                id: words

                text: `${Weather.temperature} ${Weather.summary}`
                size: 18
                color: "#ffffff"
            }
        }
        // Only what is near is worth a line.
        Words {
            visible: text !== ""
            topPadding: Theme.px(6)
            text: root.today || (root.next && root.days <= 7 ? `${root.next.name} ${root.days === 1 ? "tomorrow" : `in ${root.days} days`}` : "")
            size: 16
        }
    }
}
