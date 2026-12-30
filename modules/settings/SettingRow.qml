import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// One line of a settings page: a label and whatever changes it.
ColumnLayout {
    id: root

    required property var modelData
    property bool shown: false // the page is on screen
    readonly property var row: modelData
    readonly property bool usable: row.needs ? !!row.needs() : true
    readonly property bool hit: Settings.hit === row.label && row.kind !== "head"
    property bool open: false
    // The value of a slider or choice; functions so that they follow what they read.
    readonly property var value: row.get ? row.get() : undefined
    readonly property list<var> choices: {
        const o = row.options;
        return (typeof o === "function" ? o() : o ?? []).map(([id, name]) => ({ id: String(id), name: name, value: id }));
    }

    function choose(id: string, look = false): void {
        const it = choices.find(c => c.id === id);
        if (it)
            (look ? row.look : row).set(it.value);
    }

    visible: row.when ? !!row.when() : true
    spacing: 0
    Layout.fillWidth: true

    Label {
        visible: root.row.kind === "head"
        Layout.topMargin: Theme.px(14)
        Layout.bottomMargin: Theme.px(2)
        Layout.preferredHeight: Theme.px(24)
        text: root.row.label
        size: 14
        color: Theme.accent
    }
    Label {
        visible: root.row.kind === "note"
        Layout.fillWidth: true
        Layout.topMargin: Theme.px(4)
        Layout.bottomMargin: Theme.px(8)
        text: root.row.says?.() ?? root.row.label
        size: 14
        color: Theme.sub
        wrapMode: Text.Wrap
    }
    Loader {
        visible: root.row.kind === "part"
        Layout.fillWidth: true
        Layout.topMargin: Theme.px(4)
        Layout.bottomMargin: Theme.px(6)
        // By address: a part can hold rows itself, and types may not name each other.
        Component.onCompleted: if (visible)
            setSource(Qt.resolvedUrl("SettingPart.qml"), { part: root.row.part, shown: Qt.binding(() => root.shown) })
    }

    Rectangle {
        visible: !["head", "note", "part"].includes(root.row.kind)
        Layout.fillWidth: true
        Layout.leftMargin: -Theme.px(12)
        Layout.rightMargin: -Theme.px(12)
        implicitHeight: Theme.px(50)
        radius: Theme.radius(14)
        color: root.hit ? Qt.alpha(Theme.accent, 0.22) : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(12)
            anchors.rightMargin: Theme.px(12)
            spacing: Theme.px(16)

            Label {
                Layout.fillWidth: true
                text: root.row.label
                size: 16
                elide: Text.ElideRight
                opacity: root.usable ? 1 : 0.55
            }
            Label {
                visible: text !== ""
                text: root.row.detail?.() ?? ""
                size: 14
                color: Theme.sub
            }
            Loader {
                enabled: root.usable
                sourceComponent: ({ flip: flipper, range: slider, pick: segments, wid: widget, text: words, meter: meter, button: button, keys: caps, drop: dropper })[root.row.kind] ?? null
            }
        }
    }

    // What a "drop" row unfolds.
    Rectangle {
        id: drawer

        visible: root.open || height > 0
        Layout.fillWidth: true
        Layout.preferredHeight: root.open ? list.implicitHeight + Theme.px(8) : 0
        clip: true
        radius: Theme.radius(18)
        color: Theme.field

        Behavior on Layout.preferredHeight {
            NumberAnimation {
                duration: Theme.quick
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: list

            x: Theme.px(4)
            y: Theme.px(4)
            width: parent.width - Theme.px(8)
            spacing: Theme.px(2)

            Repeater {
                model: root.row.kind === "drop" && drawer.visible ? root.choices : []

                Cut {
                    id: choice

                    required property var modelData
                    readonly property bool current: modelData.value === root.value

                    width: list.width
                    height: Theme.px(42)
                    color: current ? Theme.accent : Theme.tint(area.containsMouse ? 0.1 : 0)

                    Label {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.px(14)
                        anchors.rightMargin: Theme.px(14)
                        text: choice.modelData.name
                        color: choice.current ? Theme.ink : Theme.text
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: area

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.choose(choice.modelData.id);
                            root.open = false;
                        }
                    }
                }
            }

            // One that is not in the list, in percent.
            RowLayout {
                visible: !!root.row.own
                width: list.width
                height: Theme.px(50)
                spacing: Theme.px(10)

                Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.px(14)
                    text: figure.off ? `From ${root.row.own.min} to ${root.row.own.max}` : "Your own, in percent"
                    color: figure.off ? Theme.alert : Theme.text
                }
                InputField {
                    id: figure

                    property bool off: false

                    function use(): void {
                        const wanted = Number(text.trim().replace("%", "").replace(",", "."));
                        off = !(wanted >= root.row.own.min && wanted <= root.row.own.max);
                        if (off)
                            return;
                        root.row.own.set(wanted);
                        root.open = false;
                    }

                    implicitWidth: Theme.px(120)
                    color: Theme.tint(0.09)
                    placeholder: String(root.row.own?.get() ?? "")
                    onEdited: off = false
                    onAccepted: use()
                }
                TextButton {
                    Layout.rightMargin: Theme.px(6)
                    text: "Use"
                    enabled: figure.text !== ""
                    primary: true
                    onClicked: figure.use()
                }
            }
        }
    }

    Component {
        id: flipper

        Toggle {
            on: root.value === true
            onFlipped: root.row.set(!on)
        }
    }
    Component {
        id: slider

        RowLayout {
            spacing: Theme.px(12)

            SliderBar {
                readonly property real span: root.row.max - root.row.min

                implicitWidth: Theme.px(270)
                wheels: false
                value: ((root.value ?? root.row.min) - root.row.min) / span
                onMoved: at => {
                    const next = root.row.min + Math.round(at * span / root.row.step) * root.row.step;
                    if (next !== root.value)
                        root.row.set(next);
                }
            }
            Label {
                Layout.preferredWidth: Theme.px(66)
                horizontalAlignment: Text.AlignRight
                text: `${root.value ?? ""}${root.row.unit}`
            }
        }
    }
    Component {
        id: segments

        Segments {
            opacity: enabled ? 1 : 0.45
            options: root.choices
            current: String(root.value)
            onPicked: id => root.choose(id)
        }
    }
    Component {
        id: widget

        RowLayout {
            spacing: Theme.px(16)

            Segments {
                visible: root.row.look !== null
                enabled: root.value === true
                opacity: enabled ? 1 : 0.45
                options: root.choices
                current: String(root.row.look?.get() ?? "")
                onPicked: id => root.choose(id, true)
            }
            Toggle {
                on: root.value === true
                onFlipped: root.row.set(!on)
            }
        }
    }
    Component {
        id: words

        Label {
            width: Math.min(implicitWidth, Theme.px(400))
            elide: Text.ElideRight
            text: root.value ?? ""
            color: Theme.sub
        }
    }
    Component {
        id: meter

        RowLayout {
            spacing: Theme.px(12)

            Rectangle {
                implicitWidth: Theme.px(230)
                implicitHeight: Theme.px(6)
                radius: Theme.radius(3)
                color: Theme.tint(0.22)

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, root.value ?? 0))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.accent
                }
            }
            Label {
                Layout.minimumWidth: Theme.px(66)
                horizontalAlignment: Text.AlignRight
                text: root.row.shown()
            }
        }
    }
    Component {
        id: button

        TextButton {
            text: root.row.shown()
            onClicked: root.row.act()
        }
    }
    Component {
        id: caps

        Row {
            spacing: Theme.px(6)

            Repeater {
                model: root.row.caps

                Cut {
                    required property string modelData

                    width: Math.max(Theme.px(32), cap.implicitWidth + Theme.px(20))
                    height: Theme.px(32)
                    round: 10
                    tight: 4
                    color: Theme.field

                    Label {
                        id: cap

                        anchors.centerIn: parent
                        text: parent.modelData
                        size: 14
                    }
                }
            }
        }
    }
    Component {
        id: dropper

        Cut {
            implicitWidth: Math.max(Theme.px(180), Math.min(Theme.px(320), name.implicitWidth + Theme.px(60)))
            implicitHeight: Theme.px(40)
            color: Theme.tint(drop.containsMouse ? 0.17 : 0.1)

            Label {
                id: name

                anchors.fill: parent
                anchors.leftMargin: Theme.px(14)
                anchors.rightMargin: Theme.px(36)
                text: root.choices.find(c => c.value === root.value)?.name ?? (root.row.own ? `${root.row.own.get()}%` : root.row.none ?? "None")
                elide: Text.ElideRight
            }
            Icon {
                anchors.right: parent.right
                anchors.rightMargin: Theme.px(10)
                anchors.verticalCenter: parent.verticalCenter
                name: "down"
                size: 18
                weight: 2.2
                rotation: root.open ? 180 : 0

                Behavior on rotation {
                    NumberAnimation {
                        duration: Theme.quick
                    }
                }
            }
            MouseArea {
                id: drop

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.open = !root.open
            }
        }
    }
}
