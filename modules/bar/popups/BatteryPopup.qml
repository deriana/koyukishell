import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.config
import qs.components
import qs.services

// Charge, time left, and the power mode.
BarPopup {
    id: root

    readonly property UPowerDevice battery: UPower.displayDevice
    // The combined device does not know its health; the battery itself does.
    readonly property UPowerDevice cell: UPower.devices.values.find(d => d.isLaptopBattery && d.healthSupported) ?? null
    readonly property int percent: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool low: Battery.low
    readonly property var modes: [
        { name: "Saver", icon: "leaf", profile: PowerProfile.PowerSaver },
        { name: "Balanced", icon: "balance", profile: PowerProfile.Balanced },
        { name: "Performance", icon: "gauge", profile: PowerProfile.Performance }
    ].filter(m => m.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
    readonly property string warning: ({
            [PerformanceDegradationReason.HighTemperature]: "Slowed down, too hot",
            [PerformanceDegradationReason.LapDetected]: "Slowed down, on a lap"
        })[PowerProfiles.degradationReason] ?? ""

    function duration(seconds: real): string {
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor(seconds / 60) % 60;
        return hours > 0 ? `${hours} h ${minutes} min` : `${minutes} min`;
    }

    function status(): string {
        if (UPower.onBattery)
            return battery.timeToEmpty > 0 ? duration(battery.timeToEmpty) + " left" : "On battery";
        if (battery.state === UPowerDeviceState.FullyCharged || percent >= 100)
            return "Fully charged";
        return battery.timeToFull > 0 ? duration(battery.timeToFull) + " until full" : "Plugged in";
    }

    onShownChanged: if (shown)
        Battery.refresh()

    align: "end"
    cardWidth: 364
    padding: 10

    ColumnLayout {
        width: parent.width
        spacing: Theme.px(8)

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Theme.px(8)
            Layout.bottomMargin: 0
            spacing: Theme.px(12)

            Label {
                text: root.percent + "%"
                size: 30
                color: root.low ? Theme.alert : Theme.text
            }
            Icon {
                visible: !UPower.onBattery
                name: "bolt"
                size: 20
                weight: 2
                color: Theme.accent
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: root.status()
                    elide: Text.ElideRight
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: {
                        const watts = Math.abs(root.battery?.changeRate ?? 0);
                        return [watts >= 0.1 ? watts.toFixed(1) + " W" : "", root.cell ? `Health ${Math.round(root.cell.healthPercentage)}%` : ""].filter(t => t).join(", ");
                    }
                    visible: text !== ""
                    size: 14
                    color: Theme.sub
                    elide: Text.ElideRight
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.px(8)
            Layout.rightMargin: Theme.px(8)
            Layout.bottomMargin: Theme.px(4)
            implicitHeight: Theme.px(6)
            radius: Theme.radius(3)
            color: Theme.tint(0.22)

            Rectangle {
                width: parent.width * root.percent / 100
                height: parent.height
                radius: parent.radius
                color: root.low ? Theme.alert : Theme.accent

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.quick
                    }
                }
            }
        }

        Label {
            visible: text !== ""
            Layout.leftMargin: Theme.px(8)
            text: root.warning
            size: 14
            color: Theme.alert
        }

        Rectangle {
            id: track

            readonly property real cellWidth: (width - Theme.px(6)) / root.modes.length

            Layout.fillWidth: true
            implicitHeight: Theme.px(68)
            radius: Theme.radius(18)
            color: Theme.field

            // Slides to the mode in use.
            Cut {
                x: Theme.px(3) + track.cellWidth * Math.max(0, root.modes.findIndex(m => m.profile === PowerProfiles.profile))
                y: Theme.px(3)
                width: track.cellWidth
                height: parent.height - Theme.px(6)
                round: 15
                tight: 5
                color: Theme.accent

                Behavior on x {
                    enabled: root.visible
                    NumberAnimation {
                        duration: Theme.quick + 60
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Repeater {
                model: root.modes

                Cut {
                    id: mode

                    required property var modelData
                    required property int index
                    readonly property bool current: modelData.profile === PowerProfiles.profile
                    property color ink: current ? Theme.ink : Theme.text

                    x: Theme.px(3) + track.cellWidth * index
                    y: Theme.px(3)
                    width: track.cellWidth
                    height: track.height - Theme.px(6)
                    round: 15
                    tight: 5
                    color: Theme.tint(area.containsMouse && !current ? 0.1 : 0)

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.hover
                        }
                    }
                    Behavior on ink {
                        ColorAnimation {
                            duration: Theme.quick
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: Theme.px(4)

                        Icon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            name: mode.modelData.icon
                            size: 21
                            weight: 2
                            color: mode.ink
                        }
                        Label {
                            text: mode.modelData.name
                            size: 14
                            color: mode.ink
                        }
                    }
                    MouseArea {
                        id: area

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: PowerProfiles.profile = mode.modelData.profile
                    }
                }
            }
        }

        RowLayout {
            visible: Battery.limitable
            Layout.fillWidth: true
            Layout.leftMargin: Theme.px(8)
            Layout.rightMargin: Theme.px(8)
            Layout.preferredHeight: Theme.px(40)

            Label {
                Layout.fillWidth: true
                text: `Stop charging at ${Battery.limit}%`
            }
            Toggle {
                on: Battery.limited
                onFlipped: Battery.setLimited(!Battery.limited)
            }
        }
    }
}
