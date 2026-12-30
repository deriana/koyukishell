import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

Pill {
    id: root

    readonly property bool online: Networking.devices.values.some(d => d.connected)
    readonly property bool bluetoothOn: Bluetooth.defaultAdapter?.enabled ?? false
    readonly property bool chatOpen: ToplevelManager.toplevels.values.some(t => /discord|vesktop|telegram|slack|whatsapp/i.test(t.appId))
    readonly property UPowerDevice battery: UPower.displayDevice

    function percent(v: real): string {
        return Math.round(v * 100) + "%";
    }

    BarItem {
        visible: Config.bar.cpu
        vertical: root.vertical

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: "cpu"
            color: Theme.accent
        }
        Label {
            Layout.alignment: Qt.AlignCenter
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
        Label {
            Layout.alignment: Qt.AlignCenter
            text: root.percent(SystemUsage.memory)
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
        vertical: root.vertical
        button: true
        onClicked: Audio.toggleMute()
        onScrolled: step => Audio.nudge(step * 5)

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: Audio.headphones ? "headphones" : "speaker"
            slashed: Audio.muted
            color: Audio.muted ? Theme.dim : Theme.text
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            Layout.minimumWidth: Theme.px(18)
            horizontalAlignment: Text.AlignHCenter
            text: Audio.muted ? 0 : Audio.volume
            color: Audio.muted ? Theme.dim : Theme.text
        }
    }

    BarItem {
        vertical: root.vertical
        gap: root.vertical ? 11 : 14

        Icon {
            Layout.alignment: Qt.AlignCenter
            visible: Audio.source !== null
            name: "mic"
            size: 16
            slashed: Audio.micMuted
            color: Audio.micMuted ? Theme.dim : Theme.text
        }
        Icon {
            Layout.alignment: Qt.AlignCenter
            visible: root.chatOpen
            name: "chat"
            size: 18
        }
        Icon {
            Layout.alignment: Qt.AlignCenter
            name: "wifi"
            size: 18
            slashed: !root.online
            color: root.online ? Theme.text : Theme.dim
        }
        Icon {
            Layout.alignment: Qt.AlignCenter
            name: "bluetooth"
            slashed: !root.bluetoothOn
            color: root.bluetoothOn ? Theme.text : Theme.dim
        }
        BarItem {
            visible: root.battery?.isLaptopBattery ?? false
            vertical: root.vertical

            Icon {
                id: cell

                readonly property real level: root.battery?.percentage ?? 0

                Layout.alignment: Qt.AlignCenter
                name: "battery"
                size: 20
                color: level <= 0.15 && UPower.onBattery ? Theme.alert : Theme.text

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
                text: Math.round(cell.level * 100)
                color: cell.color
            }
        }
    }

    Icon {
        Layout.alignment: Qt.AlignCenter
        name: "bell"
        size: 18
        weight: 2
    }

    Icon {
        Layout.alignment: Qt.AlignCenter
        name: "power"
        color: Theme.alert
    }
}
