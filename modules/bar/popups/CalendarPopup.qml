import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

BarPopup {
    id: root

    property int shift: 0 // months away from this one
    readonly property date today: clock.date
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() + 6) % 7 // weeks start on Monday

    readonly property var marked: Holidays.inMonth(first.getFullYear(), first.getMonth())
    property var picked: null // a date to tell more about
    readonly property string pickedKey: picked ? picked.toDateString() : ""
    readonly property date told: picked ?? today // the date the card before tells about
    readonly property var next: !picked && shown && shift === 0 ? Holidays.after(today) : null

    // A date from the month before or after brings that month.
    function pick(date: date): void {
        const same = date.toDateString() === pickedKey;
        shift = (date.getFullYear() - today.getFullYear()) * 12 + date.getMonth() - today.getMonth();
        picked = same ? null : date;
    }

    // How far a date is: "Tomorrow", "In 12 days", "3 days ago".
    function away(date: date): string {
        const noon = d => new Date(d.getFullYear(), d.getMonth(), d.getDate(), 12);
        const days = Math.round((noon(date) - noon(today)) / 86400000);
        return days === 0 ? "Today" : days === 1 ? "Tomorrow" : days === -1 ? "Yesterday" : days > 0 ? `In ${days} days` : `${-days} days ago`;
    }

    // Weeks as calendars number them: the first has the year's first Thursday.
    function week(date: date): int {
        const thursday = new Date(date.getFullYear(), date.getMonth(), date.getDate() + 3 - (date.getDay() + 6) % 7, 12);
        return 1 + Math.floor((thursday - new Date(thursday.getFullYear(), 0, 1, 12)) / 86400000 / 7 + 0.01);
    }

    function ask(): void {
        if (!shown)
            return;
        // The next day off can be in another year.
        Holidays.need(first.getFullYear());
        if (shift === 0 && today.getMonth() > 8)
            Holidays.need(today.getFullYear() + 1);
    }

    onShownChanged: {
        shift = 0;
        picked = null;
        ask();
    }
    onFirstChanged: ask()

    // A date, what is on it, and the other marked days of the month.
    sideWidth: 272
    beforeShown: picked !== null || Holidays.country !== ""
    before: Column {
        width: parent.width
        spacing: Theme.px(4)

        Row {
            width: parent.width
            spacing: Theme.px(12)

            Label {
                id: number

                text: root.told.getDate()
                size: 46
                color: Theme.accent
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - number.width - parent.spacing

                Label {
                    width: parent.width
                    text: Qt.formatDate(root.told, "dddd")
                    size: 17
                    elide: Text.ElideRight
                }
                Label {
                    width: parent.width
                    text: `${root.away(root.told)}, week ${root.week(root.told)}`
                    size: 14
                    color: Theme.sub
                    elide: Text.ElideRight
                }
            }
        }
        Item {
            width: 1
            height: Theme.px(4)
        }

        Repeater {
            model: root.picked && Holidays.byDate ? Holidays.daysOn(root.picked) : []

            Label {
                required property var modelData

                width: parent.width
                text: modelData.name
                textFormat: Text.PlainText
                color: modelData.kind === "day" ? Theme.text : Theme.alert
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }
        }
        Label {
            visible: root.picked !== null && Holidays.byDate !== null && Holidays.daysOn(root.picked).length === 0
            text: "Nothing special"
            color: Theme.sub
        }

        Repeater {
            model: root.picked ? [] : root.marked.slice(0, 6)

            Row {
                id: named

                required property var modelData

                width: parent.width
                spacing: Theme.px(10)

                Label {
                    id: dates

                    width: Math.max(Theme.px(24), implicitWidth)
                    text: named.modelData.dates.join(", ")
                    size: 14
                    color: named.modelData.kind === "day" ? Theme.sub : Theme.alert
                }
                Label {
                    width: parent.width - dates.width - parent.spacing
                    text: named.modelData.name
                    textFormat: Text.PlainText
                    size: 14
                    color: named.modelData.kind === "day" ? Theme.sub : Theme.text
                    elide: Text.ElideRight
                }
            }
        }
        Label {
            visible: root.picked === null && root.marked.length === 0
            text: "No days off this month"
            size: 14
            color: Theme.sub
        }
        Label {
            width: parent.width
            topPadding: Theme.px(4)
            visible: root.next !== null
            text: root.next ? `${root.next.name}, ${root.away(root.next.date).toLowerCase()}` : ""
            textFormat: Text.PlainText
            size: 14
            color: Theme.accent
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
    }

    // The weather, once a place is set.
    sideShown: Weather.ready
    side: Item {
        anchors.fill: parent

        Row {
            id: current

            width: parent.width
            spacing: Theme.px(12)

            Icon {
                id: sky

                anchors.verticalCenter: parent.verticalCenter
                name: Weather.icon
                size: 38
                color: Theme.accent
            }
            Label {
                id: warmth

                anchors.verticalCenter: parent.verticalCenter
                text: Weather.temperature
                size: 30
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - sky.width - warmth.width - parent.spacing * 2

                Label {
                    width: parent.width
                    text: Weather.summary
                    size: 14
                    elide: Text.ElideRight
                }
                Label {
                    width: parent.width
                    text: Config.weather.place
                    size: 13
                    color: Theme.sub
                    elide: Text.ElideRight
                }
            }
        }

        // The next days; the date that was clicked is lit.
        Column {
            id: ahead

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            Repeater {
                model: Weather.ready ? Weather.days : []

                Rectangle {
                    id: later

                    required property var modelData
                    required property int index
                    readonly property date when: new Date(modelData.date + "T12:00")

                    width: ahead.width
                    height: Theme.px(38)
                    radius: Theme.radius(11)
                    color: Theme.tint(when.toDateString() === root.pickedKey ? 0.14 : 0)

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.px(8)
                        text: later.index === 0 ? "Today" : Qt.formatDate(later.when, "ddd")
                        size: 14
                        color: Theme.sub
                    }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.px(62)
                        name: Weather.iconOf(later.modelData.code)
                        size: 20
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.px(92)
                        visible: later.modelData.rain >= 40 // when that is worth knowing
                        text: `${later.modelData.rain}%`
                        size: 13
                        color: Theme.accent
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: least.left
                        anchors.rightMargin: Theme.px(8)
                        text: Weather.degrees(later.modelData.most)
                        size: 14
                    }
                    Label {
                        id: least

                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.px(8)
                        text: Weather.degrees(later.modelData.least)
                        size: 14
                        color: Theme.sub
                    }
                }
            }
        }
    }

    Connections {
        target: Holidays
        function onCountryChanged(): void {
            root.ask();
        }
    }

    SystemClock {
        id: clock

        precision: SystemClock.Hours
    }

    ColumnLayout {
        width: parent.width
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(-4)
            Layout.preferredHeight: Theme.px(44)

            IconButton {
                icon: "left"
                iconColor: Theme.accent
                onClicked: {
                    root.picked = null;
                    root.shift--;
                }
            }
            Item {
                Layout.fillWidth: true
            }
            Rectangle {
                implicitWidth: title.implicitWidth + Theme.px(28)
                implicitHeight: Theme.px(38)
                radius: Theme.radius(13)
                color: back.containsMouse ? Theme.tint(0.16) : "transparent"

                Label {
                    id: title

                    anchors.centerIn: parent
                    text: Qt.formatDate(root.first, "MMMM yyyy")
                    size: 17
                }
                MouseArea {
                    id: back

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.picked = null;
                        root.shift = 0;
                    }
                }
            }
            Item {
                Layout.fillWidth: true
            }
            IconButton {
                icon: "right"
                iconColor: Theme.accent
                onClicked: {
                    root.picked = null;
                    root.shift++;
                }
            }
        }

        Grid {
            id: grid

            readonly property real cell: width / 7

            Layout.fillWidth: true
            columns: 7
            rowSpacing: Theme.px(2)

            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                Label {
                    required property string modelData
                    required property int index

                    width: grid.cell
                    height: Theme.px(28)
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    size: 14
                    color: index > 4 ? Theme.alert : Theme.sub
                }
            }

            Repeater {
                model: 42 // always six weeks, so that nothing jumps between months

                Item {
                    id: day

                    required property int index
                    readonly property date when: new Date(root.first.getFullYear(), root.first.getMonth(), 1 - root.lead + index)
                    readonly property bool current: when.toDateString() === root.today.toDateString()
                    readonly property bool inside: when.getMonth() === root.first.getMonth()
                    readonly property string kind: Holidays.byDate && inside ? Holidays.kindOn(when) : ""

                    width: grid.cell
                    height: Theme.px(34)

                    Cut {
                        anchors.centerIn: parent
                        width: Theme.px(40)
                        height: Theme.px(34)
                        round: 13
                        tight: 4
                        color: day.current ? Theme.accent : Theme.tint(over.containsMouse ? 0.1 : 0)
                        border.width: day.when.toDateString() === root.pickedKey ? Math.max(1, Theme.px(2)) : 0
                        border.color: day.current ? Theme.text : Theme.accent
                    }
                    MouseArea {
                        id: over

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pick(day.when)
                    }
                    Label {
                        anchors.centerIn: parent
                        text: day.when.getDate()
                        color: day.current ? Theme.ink : !day.inside ? Theme.dim : day.index % 7 > 4 || day.kind === "holiday" || day.kind === "leave" ? Theme.alert : Theme.text
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.px(3)
                        visible: day.kind !== ""
                        width: Theme.px(4)
                        height: width
                        radius: width / 2
                        color: day.current ? Theme.ink : day.kind === "day" ? Theme.sub : Theme.alert
                    }
                }
            }
        }
    }
}
