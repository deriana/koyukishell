import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import "words.js" as Words

// One reminder with everything about it to click, for a new one or one there is.
Column {
    id: root

    required property var plugin
    property string which: "" // the id of the one that is changed
    property string mode: "once" // none, once, daily, every
    property int days: 0 // from today
    property int time: 540
    property list<int> week: [] // none is every day
    property int every: 60
    property int from: 480
    property int to: 1260
    property string sound: ""

    readonly property var item: {
        const now = plugin.now;
        return {
            text: name.text.trim(),
            kind: mode === "none" || mode === "once" ? "todo" : mode,
            at: mode === "once" ? Words.at(now, days, time) : 0,
            time: mode === "daily" ? time : -1,
            days: mode === "daily" ? [...week].sort() : [],
            every: mode === "every" ? every : 0,
            from: from,
            to: to
        };
    }
    readonly property bool past: mode === "once" && item.at <= plugin.now
    readonly property bool good: item.text !== "" && !past && (mode !== "every" || from !== to)
    readonly property list<int> spans: [5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240, 360, 480]

    signal closed

    function setTime(when: real): void {
        const d = new Date(when);
        days = Math.round((Words.midnight(when) - Words.midnight(Date.now())) / Words.DAY);
        time = d.getHours() * 60 + d.getMinutes();
    }
    // From a reminder, or from what has been typed so far.
    function fill(from_: var, id: string): void {
        which = id;
        name.text = from_.text;
        const now = Date.now();
        plugin.now = now;
        mode = from_.kind !== "todo" ? from_.kind : from_.at || !id ? "once" : "none";
        setTime(from_.at > now ? from_.at : Math.ceil((now + 1800000) / 1800000) * 1800000);
        if (from_.kind === "daily")
            time = from_.time;
        week = from_.days ?? [];
        every = from_.every || 60;
        from = from_.from ?? 480;
        to = from_.to ?? 1260;
        sound = from_.sound ?? "";
        name.focusField();
    }
    function save(): void {
        if (good) {
            plugin.put(Object.assign({}, item), which, sound);
            closed();
        }
    }

    spacing: Theme.px(12)

    component Head: Label {
        size: 13
        color: Theme.sub
    }
    component Chip: Cut {
        id: chip

        property string text: ""
        property bool on: false

        signal clicked

        implicitWidth: word.implicitWidth + Theme.px(20)
        implicitHeight: Theme.px(34)
        round: 12
        tight: 4
        color: on ? Theme.accent : Theme.tint(over.containsMouse ? 0.17 : 0.1)

        Label {
            id: word

            anchors.centerIn: parent
            text: chip.text
            size: 14
            color: chip.on ? Theme.ink : Theme.text
        }
        MouseArea {
            id: over

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }
    component Step: RowLayout {
        id: step

        property string label: ""
        property string value: ""

        signal by(way: int)

        width: root.width
        spacing: Theme.px(4)

        Label {
            Layout.fillWidth: true
            text: step.label
            size: 15
        }
        IconButton {
            icon: "minus"
            iconSize: 16
            side: 34
            round: 12
            onClicked: step.by(-1)
        }
        Label {
            Layout.preferredWidth: Theme.px(118)
            horizontalAlignment: Text.AlignHCenter
            text: step.value
            size: 15

            WheelHandler {
                onWheel: event => step.by(event.angleDelta.y > 0 ? 1 : -1)
            }
        }
        IconButton {
            icon: "plus"
            iconSize: 16
            side: 34
            round: 12
            onClicked: step.by(1)
        }
    }

    Column {
        width: parent.width
        spacing: Theme.px(6)

        Head {
            text: "Title"
        }
        InputField {
            id: name

            width: parent.width
            placeholder: "Drink water"
            onAccepted: root.save()
        }
    }
    Column {
        width: parent.width
        spacing: Theme.px(6)

        Head {
            text: "When"
        }
        Segments {
            options: [{ id: "once", name: "Once" }, { id: "daily", name: "Daily" }, { id: "every", name: "Repeat" }, { id: "none", name: "No time" }]
            current: root.mode
            onPicked: id => root.mode = id
        }
    }

    // ---- Once
    Row {
        visible: root.mode === "once"
        spacing: Theme.px(6)

        Repeater {
            model: [[10, "In 10 min"], [30, "In 30 min"], [60, "In 1 h"]]

            Chip {
                required property var modelData

                text: modelData[1]
                onClicked: root.setTime(Date.now() + modelData[0] * 60000)
            }
        }
    }
    Step {
        visible: root.mode === "once"
        label: "Day"
        value: {
            const when = Words.at(root.plugin.now, root.days, 720), d = new Date(when);
            return root.days < 2 ? Words.day(when, root.plugin.now) : `${Words.shortNames[d.getDay()]} ${d.getDate()}/${d.getMonth() + 1}`;
        }
        onBy: way => root.days = Math.max(0, root.days + way)
    }

    // ---- Daily
    Row {
        visible: root.mode === "daily"
        spacing: Theme.px(4)

        Repeater {
            model: [1, 2, 3, 4, 5, 6, 0]

            Chip {
                required property int modelData

                width: (root.width - Theme.px(24)) / 7
                text: Words.shortNames[modelData].slice(0, 2)
                on: root.week.length === 0 || root.week.includes(modelData)
                onClicked: {
                    const now = root.week.length ? [...root.week] : [0, 1, 2, 3, 4, 5, 6];
                    const next = now.includes(modelData) ? now.filter(d => d !== modelData) : [...now, modelData];
                    root.week = next.length === 7 ? [] : next.length ? next : now;
                }
            }
        }
    }
    TimeRow {
        visible: root.mode === "once" || root.mode === "daily"
        width: parent.width
        label: "Time"
        minutes: root.time
        onPicked: minutes => root.time = minutes
    }

    // ---- Through the day
    Step {
        visible: root.mode === "every"
        label: "Every"
        value: Words.span(root.every)
        onBy: way => root.every = (way > 0 ? root.spans.find(s => s > root.every) : [...root.spans].reverse().find(s => s < root.every)) ?? root.every
    }
    TimeRow {
        visible: root.mode === "every"
        width: parent.width
        label: "From"
        minutes: root.from
        onPicked: minutes => root.from = minutes
    }
    TimeRow {
        visible: root.mode === "every"
        width: parent.width
        label: "Until"
        minutes: root.to
        onPicked: minutes => root.to = minutes
    }

    Column {
        visible: root.mode !== "none"
        width: parent.width
        spacing: Theme.px(6)

        Head {
            text: "Sound"
        }
        SoundPick {
            width: parent.width
            plugin: root.plugin
            standard: true
            current: root.sound
            onPicked: sound => root.sound = sound
        }
    }
    Label {
        width: parent.width
        text: root.past ? "That has passed already" : root.mode === "none" ? "Only on the list, without a reminder" : root.plugin.describe(root.item)
        size: 14
        color: root.past ? Theme.alert : Theme.accent
        elide: Text.ElideRight
    }
    RowLayout {
        width: parent.width
        spacing: Theme.px(8)

        TextButton {
            Layout.fillWidth: true
            primary: true
            enabled: root.good
            opacity: enabled ? 1 : 0.5
            text: root.which ? "Save" : "Add"
            onClicked: root.save()
        }
        TextButton {
            text: "Cancel"
            onClicked: root.closed()
        }
        TextButton {
            visible: root.which !== ""
            danger: true
            text: "Remove"
            onClicked: {
                root.plugin.remove(root.which);
                root.closed();
            }
        }
    }
}
