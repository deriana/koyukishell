import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services

// Processor, heat, memory and the rest, and what is using them.
BarPopup {
    id: root

    property string by: "cpu" // what the programs are sorted by: cpu, memory
    readonly property list<var> top: [...SystemUsage.busy].sort((a, b) => b[by] - a[by]).slice(0, 5)
    readonly property real most: Math.max(by === "cpu" ? 0.05 : 1, top[0]?.[by] ?? 0)

    function gb(v: real): string {
        return v.toFixed(1);
    }
    function amount(program: var): string {
        if (by === "cpu")
            return (program.cpu * 100).toFixed(1) + "%";
        return program.memory >= 1e9 ? (program.memory / 1e9).toFixed(1) + " GB" : Math.round(program.memory / 1e6) + " MB";
    }

    align: "end"

    onShownChanged: SystemUsage.watch(shown)
    Component.onDestruction: if (shown)
        SystemUsage.watch(false)

    component Track: Rectangle {
        property real level: 0
        property color fill: Theme.accent

        implicitHeight: Theme.px(6)
        radius: Theme.radius(3)
        color: Theme.tint(0.22)

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, parent.level))
            height: parent.height
            radius: parent.radius
            color: parent.fill

            Behavior on width {
                NumberAnimation {
                    duration: Theme.quick
                }
            }
        }
    }

    component Arc: ShapePath {
        id: arc

        property real part: 1
        property real side: 0 // of the square it is in
        readonly property real thick: Theme.px(7)

        strokeWidth: thick
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap

        PathAngleArc {
            centerX: side / 2
            centerY: side / 2
            radiusX: (side - arc.thick) / 2
            radiusY: radiusX
            startAngle: 135
            sweepAngle: 270 * arc.part
        }
    }

    // How full something is, as a ring with the figure in it.
    component Ring: Column {
        id: ring

        required property string icon
        required property string name
        required property string value
        property string more: ""
        property real level: 0
        property bool alarm: false
        readonly property color ink: alarm ? Theme.alert : Theme.accent
        property real shownLevel: Math.max(0, Math.min(1, level))

        spacing: Theme.px(2)

        Behavior on shownLevel {
            NumberAnimation {
                duration: Theme.glide
                easing.type: Easing.OutCubic
            }
        }

        Shape {
            id: dial

            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(88)
            height: width
            preferredRendererType: Shape.CurveRenderer

            Arc {
                side: dial.width
                strokeColor: Theme.tint(0.16)
            }
            Arc {
                side: dial.width
                strokeColor: ring.ink
                part: Math.max(0.004, ring.shownLevel)
            }
            Label {
                anchors.centerIn: parent
                text: ring.value
                size: 19
                color: ring.alarm ? Theme.alert : Theme.text
            }
            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                name: ring.icon
                size: 18
                color: ring.ink
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: Theme.px(6)
            text: ring.name
            size: 14
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ring.more
            size: 13
            color: Theme.sub
        }
    }

    component Fact: RowLayout {
        id: fact

        required property string icon
        required property string name
        required property string value
        property bool alarm: false

        width: parent?.width ?? 0
        height: Theme.px(24)
        spacing: Theme.px(8)

        Icon {
            name: fact.icon
            size: 18
            color: fact.alarm ? Theme.alert : Theme.accent
        }
        Label {
            Layout.fillWidth: true
            text: fact.name
            size: 14
            color: Theme.sub
            elide: Text.ElideRight
        }
        Label {
            text: fact.value
            size: 14
            color: fact.alarm ? Theme.alert : Theme.text
        }
    }

    // The three that matter.
    Item {
        width: parent.width
        height: Theme.px(204)

        Row {
            id: rings

            readonly property int count: SystemUsage.hasHeat ? 3 : 2

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width

            Ring {
                width: rings.width / rings.count
                icon: "cpu"
                name: "Processor"
                value: `${Math.round(SystemUsage.cpu * 100)}%`
                more: `${SystemUsage.speed.toFixed(1)} GHz`
                level: SystemUsage.cpu
            }
            Ring {
                visible: SystemUsage.hasHeat
                width: rings.width / rings.count
                icon: "heat"
                name: "Heat"
                value: `${Math.round(SystemUsage.heat)}°`
                more: SystemUsage.hot ? "Too hot" : SystemUsage.heat >= 80 ? "Warm" : "Fine"
                level: (SystemUsage.heat - 30) / 70
                alarm: SystemUsage.hot
            }
            Ring {
                width: rings.width / rings.count
                icon: "memory"
                name: "Memory"
                value: `${Math.round(SystemUsage.memory * 100)}%`
                more: `${root.gb(SystemUsage.usedGb)} of ${Math.round(SystemUsage.totalGb)} GB`
                level: SystemUsage.memory
                alarm: level >= 0.9
            }
        }
    }

    // What uses it.
    sideWidth: 264
    beforeShown: true
    before: ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Segments {
            Layout.alignment: Qt.AlignHCenter
            options: [{ id: "cpu", name: "Processor" }, { id: "memory", name: "Memory" }]
            current: root.by
            onPicked: id => root.by = id
        }
        Item {
            Layout.fillHeight: true
        }
        Repeater {
            // A fixed count, so nothing moves while the first look is on its way.
            model: 5

            ColumnLayout {
                id: program

                required property int index
                readonly property var info: root.top[index] ?? null

                Layout.fillWidth: true
                Layout.preferredHeight: Theme.px(31)
                spacing: Theme.px(3)

                RowLayout {
                    Layout.fillWidth: true

                    Label {
                        Layout.fillWidth: true
                        text: program.info?.name ?? ""
                        size: 14
                        elide: Text.ElideRight
                    }
                    Label {
                        text: program.info ? root.amount(program.info) : ""
                        size: 13
                        color: Theme.sub
                    }
                }
                Track {
                    Layout.fillWidth: true
                    implicitHeight: Theme.px(4)
                    opacity: program.info ? 1 : 0.4
                    level: program.info ? program.info[root.by] / root.most : 0
                }
            }
        }
    }

    // The rest.
    sideShown: true
    side: Column {
        anchors.fill: parent
        spacing: Theme.px(8)

        Fact {
            icon: "disk"
            name: "Storage"
            value: `${Math.round(SystemUsage.diskFreeGb)} GB free`
            alarm: SystemUsage.disk >= 0.95
        }
        Track {
            width: parent.width
            level: SystemUsage.disk
            fill: SystemUsage.disk >= 0.95 ? Theme.alert : Theme.accent
        }
        Fact {
            visible: SystemUsage.swapGb >= 0.05
            icon: "swap"
            name: "Swap"
            value: `${root.gb(SystemUsage.swapGb)} GB`
        }
        Fact {
            visible: SystemUsage.hasFan
            icon: "fan"
            name: "Fan"
            value: SystemUsage.fan > 0 ? `${SystemUsage.fan} rpm` : "Off"
        }
        Fact {
            visible: SystemUsage.hasGraphics
            icon: "graphics"
            name: "Graphics"
            value: SystemUsage.graphics > 0 ? `${SystemUsage.graphics} MHz` : "Resting"
        }
        Fact {
            icon: "traffic"
            name: "Down"
            value: `${SystemUsage.rate(SystemUsage.down)}B/s`
        }
        Fact {
            icon: "traffic"
            name: "Up"
            value: `${SystemUsage.rate(SystemUsage.up)}B/s`
        }
    }
}
