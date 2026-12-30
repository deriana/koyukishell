import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import Quickshell.Widgets

Pill {
    id: root

    property string open: ""
    property alias volumeItem: volume
    property alias trayItem: tray
    // The middle one of the readings, for their popup to hang from.
    readonly property Item systemItem: {
        const shown = [cpuItem, heatItem, memoryItem, swapItem, diskItem, fanItem, graphicsItem, networkItem].filter(i => i.visible);
        return shown[Math.floor(shown.length / 2)] ?? root;
    }
    readonly property bool chatOpen: ToplevelManager.toplevels.values.some(t => /discord|vesktop|telegram|slack|whatsapp/i.test(t.appId))
    readonly property UPowerDevice battery: UPower.displayDevice

    signal toggled(string name)

    // A bar at the side can be too short for every reading; the first ones stay. The
    // rest is reckoned, since the height itself would follow from the answer.
    property real room: Infinity
    readonly property list<string> readings: {
        const wanted = ["cpu", "temperature", "memory", "swap", "storage", "fan", "graphics", "network"].filter(k => Config.bar[k]);
        if (!vertical)
            return wanted;
        const sizes = { weather: 60, volume: 60, battery: 60, mic: 28, chat: 28, tray: 28, wifi: 28, bluetooth: 28, bell: 34, power: 34 };
        const rest = Object.entries(sizes).reduce((sum, [k, v]) => sum + (Config.bar[k] ? v : 0), 20 + Plugins.active.length * 44);
        return wanted.slice(0, Math.max(0, Math.floor((room - Theme.px(rest)) / Theme.px(60))));
    }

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

    // One number about the computer; a click opens all of them.
    component Reading: BarItem {
        id: reading

        required property string icon
        property string opens: "system"
        property string value: ""
        property real level: -1 // a meter instead of the number, from 0
        property bool alarm: false
        property real room: 0 // for numbers that change length all the time

        vertical: root.vertical
        button: true
        onClicked: root.toggled(opens)

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: reading.icon
            color: reading.alarm ? Theme.alert : Theme.accent
        }
        Meter {
            visible: reading.level >= 0
            level: Math.max(0, reading.level)
        }
        Label {
            Layout.alignment: Qt.AlignCenter
            Layout.minimumWidth: root.vertical ? 0 : Theme.px(reading.room)
            visible: reading.level < 0
            text: reading.value
            color: reading.alarm ? Theme.alert : Theme.text
        }
    }

    Reading {
        visible: Config.bar.weather && Weather.ready
        icon: Weather.icon
        value: Weather.temperature
        opens: "calendar"
    }
    Reading {
        id: cpuItem

        visible: root.readings.includes("cpu")
        icon: "cpu"
        value: Config.bar.cpuAs === "speed" ? SystemUsage.speed.toFixed(1) + (root.vertical ? "" : " GHz") : root.percent(SystemUsage.cpu)
        level: Config.bar.cpuAs === "meter" ? SystemUsage.cpu : -1
    }
    Reading {
        id: heatItem

        visible: root.readings.includes("temperature") && SystemUsage.hasHeat
        icon: "heat"
        value: Math.round(SystemUsage.heat) + "°"
        level: Config.bar.temperatureAs === "meter" ? (SystemUsage.heat - 30) / 70 : -1
        alarm: SystemUsage.hot
    }
    Reading {
        id: memoryItem

        visible: root.readings.includes("memory")
        icon: "memory"
        value: Config.bar.memoryAs === "gb" ? SystemUsage.usedGb.toFixed(1) + (root.vertical ? "" : " GB") : root.percent(SystemUsage.memory)
        level: Config.bar.memoryAs === "meter" ? SystemUsage.memory : -1
        alarm: SystemUsage.memory >= 0.9
    }
    Reading {
        id: swapItem

        visible: root.readings.includes("swap") && SystemUsage.swapTotalGb > 0
        icon: "swap"
        value: root.percent(SystemUsage.swap)
    }
    Reading {
        id: diskItem

        visible: root.readings.includes("storage")
        icon: "disk"
        value: Config.bar.storageAs === "free" ? Math.round(SystemUsage.diskFreeGb) + (root.vertical ? "" : " GB") : root.percent(SystemUsage.disk)
        alarm: SystemUsage.disk >= 0.95
    }
    Reading {
        id: fanItem

        visible: root.readings.includes("fan") && SystemUsage.hasFan
        icon: "fan"
        value: SystemUsage.fan
    }
    Reading {
        id: graphicsItem

        visible: root.readings.includes("graphics") && SystemUsage.hasGraphics
        icon: "graphics"
        value: SystemUsage.graphics
    }
    Reading {
        id: networkItem

        visible: root.readings.includes("network")
        icon: "traffic"
        value: root.vertical ? SystemUsage.rate(SystemUsage.down) : `${SystemUsage.rate(SystemUsage.down)} ${SystemUsage.rate(SystemUsage.up)}`
        room: 84
    }

    Rectangle {
        visible: root.readings.length > 0
        Layout.alignment: Qt.AlignCenter
        implicitWidth: root.vertical ? Theme.px(14) : 1
        implicitHeight: root.vertical ? 1 : Theme.px(14)
        color: Theme.tint(0.3)
    }

    // Kept awake: here so that it is not forgotten. A click lets go.
    BarItem {
        visible: Idle.awake
        vertical: root.vertical
        button: true
        pad: 6
        onClicked: Idle.awake = false

        Icon {
            Layout.alignment: Qt.AlignCenter
            name: "coffee"
            size: 18
            color: Theme.accent
        }
    }

    // One for each plugin with something to open.
    Repeater {
        id: extras

        model: Plugins.active.filter(p => p.popup).map(p => p.id)

        BarItem {
            id: extra

            required property string modelData
            readonly property var main: Plugins.running[modelData] ?? null

            vertical: root.vertical
            button: true
            pad: 6
            active: root.open === "plugin:" + modelData
            onClicked: root.toggled("plugin:" + modelData)

            Icon {
                Layout.alignment: Qt.AlignCenter
                name: extra.main?.barIcon ?? "package"
                size: 18
                color: extra.main?.barLit ? Theme.accent : Theme.text
            }
            Label {
                Layout.alignment: Qt.AlignCenter
                visible: text !== ""
                text: extra.main?.barText ?? ""
                size: root.vertical ? 12 : 15
                color: extra.main?.barLit ? Theme.accent : Theme.text
            }
        }
    }
    function pluginItem(id: string): Item {
        for (let i = 0; i < extras.count; i++) {
            const item = extras.itemAt(i);
            if (item?.modelData === id)
                return item;
        }
        return root;
    }

    BarItem {
        id: tray

        visible: Config.bar.tray && Tray.items.length > 0 && !icons.used
        vertical: root.vertical
        button: true
        active: root.open === "tray"
        onClicked: root.toggled("tray")

        Icon {
            id: drawer

            Layout.alignment: Qt.AlignCenter
            name: "tray"
            size: 18

            Rectangle {
                visible: Tray.calls
                x: drawer.width - width + Theme.px(1)
                width: Theme.px(8)
                height: width
                radius: width / 2
                color: Theme.alert
            }
        }
    }
    Repeater {
        id: icons

        readonly property bool used: Config.bar.tray && Config.bar.trayAs === "icons"

        model: used ? Tray.items : []

        BarItem {
            id: resident

            required property var modelData

            vertical: root.vertical
            button: true
            pad: 5
            onClicked: {
                if (modelData.onlyMenu && !Tray.windowOf(modelData) && !Tray.entryOf(modelData))
                    menuAsked();
                else
                    Tray.start(modelData);
            }
            onMenuAsked: {
                const closed = root.open !== "tray";
                Tray.asked = modelData; // an open one answers at once
                if (closed)
                    root.toggled("tray");
            }

            IconImage {
                id: face

                Layout.alignment: Qt.AlignCenter
                implicitSize: Theme.px(18)
                source: resident.modelData.icon

                Rectangle {
                    visible: Tray.calling(resident.modelData)
                    x: face.width - width + Theme.px(1)
                    width: Theme.px(8)
                    height: width
                    radius: width / 2
                    color: Theme.alert
                }
            }
        }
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
