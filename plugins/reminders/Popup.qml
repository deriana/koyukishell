import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services
import qs.modules.bar.popups

BarPopup {
    id: root

    required property var plugin
    property string page: "list" // list, focus
    property string opened: "" // the row that is unfolded
    property string editing: "" // the one the field will change
    readonly property list<var> rows: {
        const weight = i => i.done ? 3 : i.kind !== "todo" ? 2 : i.next > 0 ? 0 : 1;
        return [...plugin.items].sort((a, b) => weight(a) - weight(b) || (a.next || 0) - (b.next || 0));
    }

    cardWidth: 372
    gap: 13
    reserve: 620

    onShownChanged: {
        if (!shown)
            return;
        opened = editing = "";
        field.text = "";
        page = plugin.phase === "" ? "list" : "focus";
        if (page === "list")
            field.focusField();
    }

    function enter(): void {
        if (plugin.add(field.text, editing)) {
            field.text = "";
            editing = "";
        }
    }

    Column {
        width: parent.width
        spacing: Theme.px(12)

        Segments {
            id: tabs

            options: [{ id: "list", name: "To do" }, { id: "focus", name: "Focus" }]
            current: root.page
            onPicked: id => {
                root.page = id;
                if (id === "list")
                    field.focusField();
            }
        }

        // ---- The list
        Column {
            width: parent.width
            visible: root.page === "list"
            spacing: Theme.px(8)

            RowLayout {
                width: parent.width
                spacing: Theme.px(8)

                InputField {
                    id: field

                    Layout.fillWidth: true
                    placeholder: "Call home 19:00"
                    onAccepted: root.enter()
                }
                IconButton {
                    icon: root.editing ? "check" : "plus"
                    side: 42
                    round: 15
                    color: Theme.accent
                    iconColor: Theme.ink
                    enabled: field.text.trim() !== ""
                    onClicked: root.enter()
                }
            }
            // What was understood, before it is kept.
            Label {
                readonly property var said: field.text.trim() ? root.plugin.read(field.text) : null

                visible: said !== null
                width: parent.width
                leftPadding: Theme.px(4)
                text: said ? root.plugin.describe(said) || "Without a time. Add one, such as tomorrow 9:00" : ""
                size: 14
                color: Theme.accent
                elide: Text.ElideRight
            }

            Column {
                visible: root.rows.length === 0 && field.text === ""
                width: parent.width
                topPadding: Theme.px(4)
                spacing: Theme.px(8)

                Label {
                    width: parent.width
                    leftPadding: Theme.px(4)
                    text: "Nothing yet. Write what and when, or start with one of these."
                    size: 14
                    color: Theme.sub
                    wrapMode: Text.Wrap
                }
                Repeater {
                    model: ["Drink water every 1h 08:00-21:00", "Stretch every 45m", "Sleep every day 22:30"]

                    TextButton {
                        required property string modelData

                        text: modelData
                        onClicked: root.plugin.add(modelData)
                    }
                }
            }

            Flickable {
                id: view

                width: parent.width
                height: Math.min(contentHeight, Theme.px(380))
                contentHeight: list.height
                clip: true
                interactive: false
                pixelAligned: true

                WheelScroll {
                    view: view
                }

                Column {
                    id: list

                    width: view.width
                    spacing: Theme.px(4)

                    Repeater {
                        model: root.rows.length

                        Cut {
                            id: row

                            required property int index
                            readonly property var item: root.rows[index] ?? { id: "", text: "", kind: "todo", days: [] }
                            readonly property bool wide: root.opened === item.id
                            readonly property string about: root.plugin.about(item)

                            width: list.width
                            height: inner.height
                            round: 16
                            tight: 6
                            color: Theme.tint(wide ? 0.12 : over.hovered ? 0.09 : 0.05)
                            clip: true

                            HoverHandler {
                                id: over
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.opened = row.wide ? "" : row.item.id
                            }

                            Column {
                                id: inner

                                width: parent.width

                                RowLayout {
                                    x: Theme.px(10)
                                    width: parent.width - Theme.px(20)
                                    height: Theme.px(50)
                                    spacing: Theme.px(10)

                                    // Done, or for what comes back, how it looks.
                                    Rectangle {
                                        implicitWidth: Theme.px(26)
                                        implicitHeight: implicitWidth
                                        radius: Theme.radius(13)
                                        color: row.item.done ? Theme.accent : "transparent"
                                        border.width: row.item.kind === "todo" && !row.item.done ? Theme.px(2) : 0
                                        border.color: box.containsMouse ? Theme.accent : Theme.dim

                                        Icon {
                                            anchors.centerIn: parent
                                            visible: row.item.done || row.item.kind !== "todo"
                                            name: row.item.kind === "todo" ? "check" : root.plugin.iconOf(row.item)
                                            size: row.item.kind === "todo" ? 16 : 20
                                            weight: row.item.kind === "todo" ? 2.6 : 1.9
                                            color: row.item.done ? Theme.ink : row.item.on ? Theme.accent : Theme.dim
                                        }
                                        MouseArea {
                                            id: box

                                            anchors.fill: parent
                                            anchors.margins: -Theme.px(6)
                                            enabled: row.item.kind === "todo"
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.plugin.tick(row.item)
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Label {
                                            Layout.fillWidth: true
                                            text: row.item.text
                                            font.strikeout: row.item.done ?? false
                                            color: row.item.done || !row.item.on ? Theme.dim : Theme.text
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            visible: row.about !== ""
                                            text: row.about
                                            size: 13
                                            color: row.item.on ? Theme.sub : Theme.dim
                                            elide: Text.ElideRight
                                        }
                                    }
                                    Toggle {
                                        visible: row.item.kind !== "todo"
                                        on: row.item.on ?? false
                                        scale: 0.86
                                        onFlipped: root.plugin.flip(row.item)
                                    }
                                    IconButton {
                                        visible: row.item.kind === "todo" && !row.item.done && (over.hovered || row.wide)
                                        icon: "timer"
                                        iconSize: 18
                                        side: 32
                                        onClicked: {
                                            root.plugin.start(row.item.id);
                                            root.page = "focus";
                                        }
                                    }
                                }
                                Column {
                                    visible: row.wide
                                    x: Theme.px(12)
                                    width: parent.width - Theme.px(24)
                                    spacing: Theme.px(10)
                                    bottomPadding: Theme.px(12)

                                    Label {
                                        visible: row.item.kind === "every"
                                        text: row.wide && visible ? root.plugin.describe(row.item) : ""
                                        size: 13
                                        color: Theme.sub
                                    }
                                    SoundPick {
                                        width: parent.width
                                        plugin: root.plugin
                                        standard: true
                                        current: row.item.sound ?? ""
                                        onPicked: sound => root.plugin.change(row.item.id, { sound: sound })
                                    }
                                    Row {
                                        spacing: Theme.px(8)

                                        TextButton {
                                            text: "Change"
                                            onClicked: {
                                                root.editing = row.item.id;
                                                field.text = root.plugin.phrase(row.item);
                                                field.focusField();
                                                root.opened = "";
                                            }
                                        }
                                        TextButton {
                                            visible: row.item.kind !== "todo"
                                            text: "Done once"
                                            onClicked: root.plugin.tick(row.item)
                                        }
                                        TextButton {
                                            danger: true
                                            text: "Remove"
                                            onClicked: root.plugin.remove(row.item.id)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            TextButton {
                visible: root.rows.some(i => i.done)
                text: "Clear what is done"
                onClicked: root.plugin.clearDone()
            }
        }

        // ---- The timer
        Column {
            id: timer

            readonly property string phase: root.plugin.phase
            readonly property real whole: root.plugin.lengthOf(phase || "focus")
            readonly property real rest: phase === "" ? whole : root.plugin.running ? Math.max(0, root.plugin.clock.ends - root.plugin.now) : root.plugin.clock.left

            width: parent.width
            visible: root.page === "focus"
            spacing: Theme.px(14)

            Shape {
                id: dial

                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.px(184)
                height: width
                preferredRendererType: Shape.CurveRenderer

                component Arc: ShapePath {
                    property real part: 1
                    readonly property real thick: Theme.px(10)

                    strokeWidth: thick
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: dial.width / 2
                        centerY: dial.width / 2
                        radiusX: (dial.width - thick) / 2
                        radiusY: radiusX
                        startAngle: -90
                        sweepAngle: 360 * part
                    }
                }
                Arc {
                    strokeColor: Theme.tint(0.14)
                }
                Arc {
                    strokeColor: timer.phase === "short" || timer.phase === "long" ? Theme.second : Theme.accent
                    part: Math.max(0.002, Math.min(0.9999, timer.rest / timer.whole))
                }
                Column {
                    anchors.centerIn: parent
                    spacing: Theme.px(2)

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.plugin.left(timer.rest)
                        size: 38
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: timer.phase === "short" ? "Break" : timer.phase === "long" ? "Long break" : `Focus ${root.plugin.clock.round ?? 1} of ${root.plugin.options.rounds}`
                        size: 14
                        color: Theme.sub
                    }
                }
            }
            Label {
                width: parent.width
                visible: text !== ""
                horizontalAlignment: Text.AlignHCenter
                text: root.plugin.task?.text ?? (root.plugin.sessions > 0 ? `${root.plugin.sessions} done today` : "")
                size: 15
                color: Theme.sub
                elide: Text.ElideRight
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(10)

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "close"
                    side: 44
                    round: 16
                    enabled: timer.phase !== ""
                    onClicked: root.plugin.stop()
                }
                TextButton {
                    implicitWidth: Theme.px(132)
                    implicitHeight: Theme.px(48)
                    primary: true
                    text: timer.phase === "" ? "Start" : root.plugin.running ? "Pause" : "Go on"
                    onClicked: timer.phase === "" ? root.plugin.start() : root.plugin.hold()
                }
                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "next"
                    side: 44
                    round: 16
                    enabled: timer.phase !== ""
                    onClicked: root.plugin.skip(root.plugin.running)
                }
            }
            GridLayout {
                width: parent.width
                columns: 2
                uniformCellWidths: true
                rowSpacing: Theme.px(6)
                columnSpacing: Theme.px(8)

                Repeater {
                    model: [["focus", "Focus", 5, 5, 180], ["pause", "Break", 1, 1, 60], ["rest", "Long break", 5, 5, 90], ["rounds", "Rounds", 1, 1, 12]]

                    Rectangle {
                        id: step

                        required property var modelData
                        readonly property int value: root.plugin.options[modelData[0]]

                        function by(way: int): void {
                            const [key, , size, least, most] = modelData;
                            const next = Math.max(least, Math.min(most, value + way * size));
                            if (key === "rounds") {
                                root.plugin.options.rounds = next;
                                root.plugin.save();
                            } else {
                                root.plugin.setLength(key, next);
                            }
                        }

                        Layout.fillWidth: true
                        implicitHeight: Theme.px(56)
                        radius: Theme.radius(16)
                        color: Theme.tint(0.07)

                        Column {
                            x: Theme.px(12)
                            anchors.verticalCenter: parent.verticalCenter

                            Label {
                                text: step.modelData[1]
                                size: 13
                                color: Theme.sub
                            }
                            Label {
                                text: step.value + (step.modelData[0] === "rounds" ? "" : " min")
                                size: 15
                            }
                        }
                        Row {
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.px(6)
                            anchors.verticalCenter: parent.verticalCenter

                            IconButton {
                                icon: "minus"
                                iconSize: 16
                                side: 30
                                round: 11
                                onClicked: step.by(-1)
                            }
                            IconButton {
                                icon: "plus"
                                iconSize: 16
                                side: 30
                                round: 11
                                onClicked: step.by(1)
                            }
                        }
                    }
                }
            }
            RowLayout {
                width: parent.width

                Label {
                    Layout.fillWidth: true
                    leftPadding: Theme.px(4)
                    text: "Go on by itself"
                }
                Toggle {
                    on: root.plugin.options.goOn
                    onFlipped: {
                        root.plugin.options.goOn = !root.plugin.options.goOn;
                        root.plugin.save();
                    }
                }
            }
        }
    }
}
