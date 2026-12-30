import QtQuick
import QtQuick.Layouts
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
    cardWidth: 364
    padding: 10
    reserve: 640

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

    component Reading: ColumnLayout {
        id: reading

        required property string icon
        required property string name
        required property string value
        property real level: 0
        property bool alarm: false

        Layout.fillWidth: true
        spacing: Theme.px(6)

        RowLayout {
            spacing: Theme.px(8)

            Icon {
                name: reading.icon
                color: reading.alarm ? Theme.alert : Theme.accent
            }
            Label {
                Layout.fillWidth: true
                text: reading.name
            }
            Label {
                text: reading.value
                size: 14
                color: reading.alarm ? Theme.alert : Theme.sub
            }
        }
        Track {
            Layout.fillWidth: true
            level: reading.level
            fill: reading.alarm ? Theme.alert : Theme.accent
        }
    }

    component Fact: RowLayout {
        id: fact

        required property string icon
        required property string value

        Layout.fillWidth: true
        spacing: Theme.px(6)

        Icon {
            name: fact.icon
            color: Theme.accent
        }
        Label {
            Layout.fillWidth: true
            text: fact.value
            size: 14
            elide: Text.ElideRight
        }
    }

    ColumnLayout {
        width: parent.width
        spacing: Theme.px(12)

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: Theme.px(8)
            Layout.bottomMargin: 0
            spacing: Theme.px(12)

            Reading {
                icon: "cpu"
                name: "Processor"
                value: `${SystemUsage.speed.toFixed(1)} GHz, ${Math.round(SystemUsage.cpu * 100)}%`
                level: SystemUsage.cpu
            }
            Reading {
                visible: SystemUsage.hasHeat
                icon: "heat"
                name: "Temperature"
                value: `${Math.round(SystemUsage.heat)}°C`
                level: (SystemUsage.heat - 30) / 70
                alarm: SystemUsage.hot
            }
            Reading {
                icon: "memory"
                name: "Memory"
                value: `${root.gb(SystemUsage.usedGb)} of ${root.gb(SystemUsage.totalGb)} GB`
                level: SystemUsage.memory
                alarm: level >= 0.9
            }
            Reading {
                visible: SystemUsage.swapTotalGb > 0
                icon: "swap"
                name: "Swap"
                value: `${root.gb(SystemUsage.swapGb)} of ${root.gb(SystemUsage.swapTotalGb)} GB`
                level: SystemUsage.swap
            }
            Reading {
                icon: "disk"
                name: "Storage"
                value: `${Math.round(SystemUsage.diskFreeGb)} GB free`
                level: SystemUsage.disk
                alarm: level >= 0.95
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                uniformCellWidths: true
                rowSpacing: Theme.px(8)

                Fact {
                    visible: SystemUsage.hasFan
                    icon: "fan"
                    value: SystemUsage.fan > 0 ? `${SystemUsage.fan} rpm` : "Fan is off"
                }
                Fact {
                    visible: SystemUsage.hasGraphics
                    icon: "graphics"
                    value: SystemUsage.graphics > 0 ? `${SystemUsage.graphics} MHz` : "Resting"
                }
                Fact {
                    Layout.columnSpan: 2
                    icon: "traffic"
                    value: `${SystemUsage.rate(SystemUsage.down)}B/s down, ${SystemUsage.rate(SystemUsage.up)}B/s up`
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: list.implicitHeight + Theme.px(20)
            radius: Theme.radius(18)
            color: Theme.field

            ColumnLayout {
                id: list

                x: Theme.px(10)
                y: Theme.px(10)
                width: parent.width - x * 2
                spacing: Theme.px(8)

                RowLayout {
                    Layout.fillWidth: true

                    Label {
                        Layout.fillWidth: true
                        text: "Busiest"
                        size: 14
                        color: Theme.accent
                    }
                    Segments {
                        color: Theme.tint(0.08)
                        options: [{ id: "cpu", name: "Processor" }, { id: "memory", name: "Memory" }]
                        current: root.by
                        onPicked: id => root.by = id
                    }
                }
                Repeater {
                    // A fixed count, so the card keeps its height while the first look is on its way.
                    model: 5

                    RowLayout {
                        id: program

                        required property int index
                        readonly property var info: root.top[index] ?? null

                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.px(20)
                        spacing: Theme.px(10)

                        Label {
                            Layout.fillWidth: true
                            text: program.info?.name ?? ""
                            elide: Text.ElideRight
                        }
                        Track {
                            Layout.preferredWidth: Theme.px(80)
                            opacity: program.info ? 1 : 0.4
                            level: program.info ? program.info[root.by] / root.most : 0
                        }
                        Label {
                            Layout.preferredWidth: Theme.px(58)
                            horizontalAlignment: Text.AlignRight
                            text: program.info ? root.amount(program.info) : ""
                            size: 14
                            color: Theme.sub
                        }
                    }
                }
            }
        }
    }
}
