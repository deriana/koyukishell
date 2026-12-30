import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services

// Processor, heat, memory and the rest, and what is using them.
BarPopup {
    id: root

    property bool more: false // the lesser figures are unfolded
    property string by: "cpu" // what the programs are sorted by: cpu, memory
    readonly property list<var> top: [...SystemUsage.busy].sort((a, b) => b[by] - a[by]).slice(0, 3)

    function gb(v: real): string {
        return v.toFixed(1);
    }
    function amount(program: var): string {
        if (by === "cpu")
            return (program.cpu * 100).toFixed(1) + "%";
        return program.memory >= 1e9 ? (program.memory / 1e9).toFixed(1) + " GB" : Math.round(program.memory / 1e6) + " MB";
    }

    cardWidth: 340
    gap: 13 // from an item in the pill, not from its edge
    reserve: 460

    onShownChanged: {
        SystemUsage.watch(shown);
        more = false;
    }
    Component.onDestruction: if (shown)
        SystemUsage.watch(false)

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
        property string detail: ""
        property real level: 0
        property bool alarm: false
        property string sorts: "" // what a click sorts the programs by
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
            MouseArea {
                anchors.fill: parent
                enabled: ring.sorts !== ""
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.by = ring.sorts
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
            text: ring.detail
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

    ColumnLayout {
        width: parent.width
        spacing: Theme.px(12)

        Row {
            id: rings

            readonly property int count: SystemUsage.hasHeat ? 3 : 2

            Layout.fillWidth: true
            Layout.topMargin: Theme.px(4)

            Ring {
                width: rings.width / rings.count
                icon: "cpu"
                name: "Processor"
                value: `${Math.round(SystemUsage.cpu * 100)}%`
                detail: `${SystemUsage.speed.toFixed(1)} GHz`
                level: SystemUsage.cpu
                sorts: "cpu"
            }
            Ring {
                visible: SystemUsage.hasHeat
                width: rings.width / rings.count
                icon: "heat"
                name: "Heat"
                value: `${Math.round(SystemUsage.heat)}°`
                detail: SystemUsage.hot ? "Too hot" : SystemUsage.heat >= 80 ? "Warm" : "Fine"
                level: (SystemUsage.heat - 30) / 70
                alarm: SystemUsage.hot
            }
            Ring {
                width: rings.width / rings.count
                icon: "memory"
                name: "Memory"
                value: `${Math.round(SystemUsage.memory * 100)}%`
                detail: `${root.gb(SystemUsage.usedGb)} of ${Math.round(SystemUsage.totalGb)} GB`
                level: SystemUsage.memory
                alarm: level >= 0.9
                sorts: "memory"
            }
        }

        // What uses it most. A click on a ring sorts by that.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: list.implicitHeight + Theme.px(20)
            radius: Theme.radius(16)
            color: Theme.field

            Column {
                id: list

                x: Theme.px(12)
                y: Theme.px(10)
                width: parent.width - x * 2
                spacing: Theme.px(4)

                Label {
                    text: root.by === "cpu" ? "Most processor" : "Most memory"
                    size: 13
                    color: Theme.accent
                }
                Repeater {
                    // A fixed count, so nothing moves while the first look is on its way.
                    model: 3

                    RowLayout {
                        id: program

                        required property int index
                        readonly property var info: root.top[index] ?? null

                        width: list.width
                        height: Theme.px(22)

                        Label {
                            Layout.fillWidth: true
                            text: program.info?.name ?? ""
                            size: 14
                            elide: Text.ElideRight
                        }
                        Label {
                            text: program.info ? root.amount(program.info) : ""
                            size: 14
                            color: Theme.sub
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.px(4)
            spacing: Theme.px(8)

            Icon {
                name: "disk"
                size: 18
                color: SystemUsage.disk >= 0.95 ? Theme.alert : Theme.accent
            }
            Label {
                Layout.fillWidth: true
                text: `${Math.round(SystemUsage.diskFreeGb)} GB free`
                size: 14
                color: SystemUsage.disk >= 0.95 ? Theme.alert : Theme.text
            }
            IconButton {
                icon: "down"
                iconSize: 18
                side: 30
                rotation: root.more ? 180 : 0
                onClicked: root.more = !root.more

                Behavior on rotation {
                    NumberAnimation {
                        duration: Theme.quick
                    }
                }
            }
        }

        Column {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.px(4)
            Layout.rightMargin: Theme.px(4)
            visible: root.more
            spacing: Theme.px(4)

            Fact {
                icon: "traffic"
                name: "Network"
                value: `${SystemUsage.rate(SystemUsage.down)}B/s down, ${SystemUsage.rate(SystemUsage.up)}B/s up`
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
                visible: SystemUsage.swapTotalGb > 0
                icon: "swap"
                name: "Swap"
                value: `${root.gb(SystemUsage.swapGb)} of ${root.gb(SystemUsage.swapTotalGb)} GB`
            }
        }
    }
}
