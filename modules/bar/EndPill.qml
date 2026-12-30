import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

Pill {
    id: root

    property string open: ""
    property alias volumeItem: volume
    readonly property bool chatOpen: ToplevelManager.toplevels.values.some(t => /discord|vesktop|telegram|slack|whatsapp/i.test(t.appId))
    readonly property UPowerDevice battery: UPower.displayDevice

    signal toggled(string name)

    function percent(v: real): string {
        return Math.round(v * 100) + "%";
    }

    // Beside its icon, closer than the next one.
    component Name: Label {
        Layout.alignment: Qt.AlignCenter
        Layout.leftMargin: -Theme.px(8)
        Layout.maximumWidth: Theme.px(120)
        elide: Text.ElideRight
    }

    component Meter: Rectangle {
        property real level: 0

        Layout.alignment: Qt.AlignCenter
        implicitWidth: Theme.px(root.vertical ? 22 : 32)
        implicitHeight: Theme.px(6)
        radius: Theme.radius(3)
        color: Theme.tint(0.22)

        Rectangle {
            width: parent.width * Math.min(1, parent.level)
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }
    }

    // While the screen is being recorded; a click stops it.
    BarItem {
        visible: Recorder.recording
        vertical: root.vertical
        button: true
        onClicked: Recorder.stop()

        Rectangle {
            Layout.alignment: Qt.AlignCenter
            implicitWidth: Theme.px(10)
            implicitHeight: implicitWidth
            radius: width / 2
            color: Theme.alert

            SequentialAnimation on opacity {
                running: Recorder.recording
                loops: Animation.Infinite
                NumberAnimation {
                    to: 0.35
                    duration: 700
                }
                NumberAnimation {
                    to: 1
                    duration: 700
                }
            }
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            text: Recorder.clock
            color: Theme.alert
        }
    }

    BarItem {
        visible: Config.bar.cpu
        vertical: root.vertical

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: "cpu"
            color: Theme.accent
        }
        Meter {
            visible: Config.bar.cpuAs === "meter"
            level: SystemUsage.cpu
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.cpuAs !== "meter"
            text: root.percent(SystemUsage.cpu)
        }
    }

    BarItem {
        visible: Config.bar.memory
        vertical: root.vertical

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: "memory"
            color: Theme.accent
        }
        Meter {
            visible: Config.bar.memoryAs === "meter"
            level: SystemUsage.memory
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.memoryAs !== "meter"
            text: Config.bar.memoryAs === "gb" ? (root.vertical ? SystemUsage.usedGb.toFixed(1) : `${SystemUsage.usedGb.toFixed(1)} GB`) : root.percent(SystemUsage.memory)
        }
    }

    Rectangle {
        visible: Config.bar.cpu || Config.bar.memory
        Layout.alignment: Qt.AlignCenter
        implicitWidth: root.vertical ? Theme.px(14) : 1
        implicitHeight: root.vertical ? 1 : Theme.px(14)
        color: Theme.tint(0.3)
    }

    BarItem {
        id: volume

        visible: Config.bar.volume
        vertical: root.vertical
        button: true
        active: root.open === "volume"
        onClicked: root.toggled("volume")
        onScrolled: step => Audio.nudge(step * Config.sound.step)

        Icon {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.volumeAs !== "number"
            name: Audio.headphones ? "headphones" : "speaker"
            slashed: Audio.muted
            color: Audio.muted ? Theme.dim : Theme.text
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.volumeAs !== "icon"
            Layout.minimumWidth: Theme.px(18)
            horizontalAlignment: Text.AlignHCenter
            text: Audio.muted ? 0 : Audio.volume
            color: Audio.muted ? Theme.dim : Theme.text
        }
    }

    BarItem {
        id: links

        readonly property bool micShown: Config.bar.mic && Audio.source !== null
        readonly property bool chatShown: Config.bar.chat && root.chatOpen

        visible: micShown || chatShown || Config.bar.wifi || Config.bar.bluetooth
        vertical: root.vertical
        gap: root.vertical ? 11 : 14
        button: true
        active: root.open === "quick"
        onClicked: root.toggled("quick")

        Icon {
            Layout.alignment: Qt.AlignCenter
            visible: links.micShown
            name: "mic"
            size: 16
            slashed: Audio.micMuted
            color: Audio.micMuted ? Theme.dim : Theme.text
        }
        Icon {
            Layout.alignment: Qt.AlignCenter
            visible: links.chatShown
            name: "chat"
            size: 18
        }
        Icon {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.wifi
            name: "wifi"
            size: 18
            slashed: !Connectivity.online
            color: Connectivity.online ? Theme.text : Theme.dim
        }
        Name {
            visible: text !== "" && !root.vertical && Config.bar.wifi && Config.bar.wifiAs === "name"
            text: Connectivity.wifiName
        }
        Icon {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.bluetooth
            name: "bluetooth"
            slashed: !Connectivity.bluetoothOn
            color: Connectivity.bluetoothOn ? Theme.text : Theme.dim
        }
        Name {
            visible: text !== "" && !root.vertical && Config.bar.bluetooth && Config.bar.bluetoothAs === "name"
            text: Connectivity.bluetoothName
        }
    }

    BarItem {
        visible: Config.bar.battery && (root.battery?.isLaptopBattery ?? false)
        vertical: root.vertical
        button: true
        active: root.open === "battery"
        onClicked: root.toggled("battery")

        Icon {
            id: cell

            readonly property real level: root.battery?.percentage ?? 0

            Layout.alignment: Qt.AlignCenter
            name: "battery"
            size: 20
            color: Battery.low ? Theme.alert : Theme.text

            Rectangle {
                x: cell.width * 5 / 24
                y: cell.height * 10 / 24
                width: cell.width * 11.5 / 24 * cell.level
                height: cell.height * 4.5 / 24
                radius: Theme.px(1)
                color: cell.color
            }
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.batteryAs !== "icon"
            text: {
                const left = Battery.draining ? root.battery.timeToEmpty : root.battery?.timeToFull ?? 0;
                if (Config.bar.batteryAs !== "time" || left <= 0)
                    return Math.round(cell.level * 100);
                return `${Math.floor(left / 3600)}:${String(Math.floor(left / 60) % 60).padStart(2, "0")}`;
            }
            color: cell.color
        }
    }

    BarItem {
        vertical: root.vertical
        button: true
        pad: 6
        visible: Config.bar.bell
        active: root.open === "notifications"
        onClicked: root.toggled("notifications")

        Icon {
            id: bell

            Layout.alignment: Qt.AlignCenter
            name: "bell"
            size: 18
            weight: 2
            slashed: Config.notifications.quiet
            color: slashed ? Theme.dim : Theme.text

            Rectangle {
                visible: Notifications.items.length > 0 && !bell.slashed && Config.bar.bellAs === "dot"
                x: bell.width - width + Theme.px(1)
                width: Theme.px(8)
                height: width
                radius: width / 2
                color: Theme.alert
            }
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            visible: Config.bar.bellAs === "count" && Notifications.items.length > 0
            text: Notifications.items.length
        }
    }

    BarItem {
        visible: Config.bar.power
        vertical: root.vertical
        button: true
        pad: 6
        active: root.open === "power"
        onClicked: root.toggled("power")

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: "power"
            color: Theme.alert
        }
    }
}
