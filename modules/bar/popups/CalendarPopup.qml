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
    readonly property int size: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()

    readonly property var marked: Holidays.inMonth(first.getFullYear(), first.getMonth())
    property var picked: null // a date to tell more about
    readonly property string pickedKey: picked ? picked.toDateString() : ""
    readonly property var outlook: picked ? Weather.dayOf(picked) : null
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
                model: Math.ceil((root.lead + root.size) / 7) * 7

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

        // The date that was clicked.
        Column {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(8)
            visible: root.picked !== null
            spacing: Theme.px(4)

            Label {
                width: parent.width
                text: root.picked ? Qt.formatDate(root.picked, "dddd, d MMMM") : ""
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                text: root.picked ? `${root.away(root.picked)}, week ${root.week(root.picked)}` : ""
                size: 14
                color: Theme.sub
                elide: Text.ElideRight
            }
            Repeater {
                model: root.picked && Holidays.byDate ? Holidays.daysOn(root.picked) : []

                Label {
                    required property var modelData

                    width: parent.width
                    text: modelData.name
                    textFormat: Text.PlainText
                    size: 14
                    color: modelData.kind === "day" ? Theme.text : Theme.alert
                    wrapMode: Text.Wrap
                }
            }
            Row {
                visible: root.outlook !== null
                spacing: Theme.px(10)

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: Weather.iconOf(root.outlook?.code ?? 0)
                    size: 22
                    color: Theme.accent
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.outlook ? `${Weather.nameOf(root.outlook.code)}, ${Weather.degrees(root.outlook.least)} to ${Weather.degrees(root.outlook.most)}, rain ${root.outlook.rain}%` : ""
                    size: 14
                }
            }
        }

        // What the marked days are.
        Column {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(8)
            visible: root.picked === null && (root.marked.length > 0 || root.next !== null)
            spacing: Theme.px(4)

            Repeater {
                model: root.marked

                Row {
                    id: named

                    required property var modelData

                    width: parent.width
                    spacing: Theme.px(10)

                    Label {
                        id: dates

                        width: Math.max(Theme.px(30), implicitWidth)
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
                readonly property int days: root.next ? Math.round((root.next.date - new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate(), 12)) / 86400000) : 0

                width: parent.width
                visible: root.next !== null
                text: root.next ? `${root.next.name} ${days === 1 ? "tomorrow" : `in ${days} days`}` : ""
                textFormat: Text.PlainText
                size: 14
                color: Theme.accent
                elide: Text.ElideRight
            }
        }

        // The weather, once a place is set.
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(10)
            Layout.bottomMargin: Theme.px(10)
            visible: Weather.ready
            implicitHeight: Math.max(1, Theme.px(1))
            color: Theme.tint(0.14)
        }
        RowLayout {
            Layout.fillWidth: true
            visible: Weather.ready
            spacing: Theme.px(12)

            Icon {
                name: Weather.icon
                size: 34
                color: Theme.accent
            }
            Label {
                text: Weather.temperature
                size: 26
            }
            Column {
                Layout.fillWidth: true

                Label {
                    width: parent.width
                    text: Weather.summary
                    elide: Text.ElideRight
                }
                Label {
                    width: parent.width
                    text: Weather.ready ? `Feels ${Weather.degrees(Weather.now.feels)}, ${Config.weather.place}` : ""
                    size: 14
                    color: Theme.sub
                    elide: Text.ElideRight
                }
            }
        }
        Row {
            id: ahead

            Layout.fillWidth: true
            Layout.topMargin: Theme.px(10)
            visible: Weather.ready

            Repeater {
                model: Weather.ready ? Weather.days : []

                Column {
                    required property var modelData
                    required property int index

                    width: ahead.width / 5
                    spacing: Theme.px(3)

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: index === 0 ? "Today" : Qt.formatDate(new Date(modelData.date + "T12:00"), "ddd")
                        size: 13
                        color: Theme.sub
                    }
                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: Weather.iconOf(modelData.code)
                        size: 22
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Weather.degrees(modelData.most)
                        size: 14
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Weather.degrees(modelData.least)
                        size: 13
                        color: Theme.sub
                    }
                }
            }
        }
        // How likely rain is today, when that is worth knowing.
        Label {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(6)
            visible: Weather.ready && (Weather.days[0]?.rain ?? 0) >= 40
            text: `${Weather.days[0]?.rain ?? 0}% chance of rain today`
            size: 14
            color: Theme.sub
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
