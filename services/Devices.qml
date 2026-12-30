pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config

// Says so, on the small card or for USB as a notification, when something is plugged in, connected, or gone.
Singleton {
    id: root

    property bool ready: false // what was there from the start is not news
    property var jacks: ({}) // headphone sockets, by name: in use or not
    property list<string> builtIn: [] // USB devices inside the laptop, by path

    // Only here so that the shell starts it.
    function begin(): void {
    }

    function tell(icon: string, text: string): void {
        if (ready && Config.notifications.devices)
            Osd.say(text, "", icon);
    }

    // A notification, so that it can be read later too. Only for what arrives.
    function note(title: string, text: string, icon = "drive-removable-media-usb"): void {
        if (ready && Config.notifications.devices)
            Quickshell.execDetached(["notify-send", "-a", "Devices", "-i", icon, "--", title, text]);
    }

    function iconFor(kind: string): string {
        return /head|audio/.test(kind) ? "headphones" : /keyboard/.test(kind) ? "keyboard" : /mouse|tablet/.test(kind) ? "mouse" : /gaming/.test(kind) ? "gamepad" : /phone/.test(kind) ? "phone" : "bluetooth";
    }

    function usb(event: var): void {
        const path = event.DEVPATH ?? "";
        // Hubs come along with a dock or another device, and are not worth a word.
        if (!path || /:0900/.test(event.ID_USB_INTERFACES ?? "") || builtIn.some(b => path.endsWith("/" + b)))
            return;
        const name = (event.ID_MODEL || event.ID_MODEL_FROM_DATABASE || "USB device").replace(/_/g, " ").trim();
        if (event.ACTION === "add")
            note(name, "USB device connected");
        else if (event.ACTION === "remove")
            tell("usb", `${name} removed`);
    }

    Timer {
        interval: 3000
        running: true
        onTriggered: root.ready = true
    }

    // The charger.
    Connections {
        target: UPower
        function onOnBatteryChanged(): void {
            if (Battery.present)
                root.tell(UPower.onBattery ? "battery" : "bolt", UPower.onBattery ? `On battery, ${Battery.percent}%` : `Plugged in, ${Battery.percent}%`);
        }
    }

    // Bluetooth.
    Variants {
        model: Bluetooth.devices.values

        QtObject {
            id: watch

            required property var modelData
            readonly property bool connected: modelData?.connected ?? false

            onConnectedChanged: if (modelData?.name)
                root.tell(root.iconFor(modelData.icon), `${modelData.name} ${connected ? "connected" : "disconnected"}`)
        }
    }

    // The headphone socket.
    Process {
        running: true
        command: ["pactl", "subscribe"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("on card"))
                    soon.restart();
            }
        }
    }
    Timer {
        id: soon

        interval: 150
        onTriggered: cards.running = true
    }
    Process {
        id: cards

        running: true
        command: ["pactl", "-f", "json", "list", "cards"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list;
                try {
                    list = JSON.parse(text);
                } catch (e) {
                    return;
                }
                const now = {};
                for (const card of list)
                    for (const [name, port] of Object.entries(card.ports ?? {}))
                        if (/^head(phones|set)$/i.test(port.type) && port.availability !== "availability unknown")
                            now[card.name + name] = port.availability === "available";
                const before = root.jacks;
                root.jacks = now;
                const changed = Object.keys(now).find(k => k in before && before[k] !== now[k]);
                if (changed)
                    root.tell("headphones", now[changed] ? "Headphones plugged in" : "Headphones unplugged");
                Audio.refreshPorts();
            }
        }
    }

    // USB.
    Process {
        running: true
        command: ["sh", "-c", 'cd /sys/bus/usb/devices && grep -l fixed */removable | cut -d/ -f1']
        stdout: StdioCollector {
            onStreamFinished: root.builtIn = text.trim().split("\n").filter(d => d)
        }
    }
    Process {
        running: true
        command: ["udevadm", "monitor", "--udev", "--property", "--subsystem-match=usb/usb_device"]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("UDEV ")) {
                    whole.flush();
                    return;
                }
                const at = line.indexOf("=");
                if (at > 0)
                    whole.event[line.slice(0, at)] = line.slice(at + 1);
                whole.restart();
            }
        }
    }
    // An event is a few lines at once; the empty one that ends it is not passed on.
    Timer {
        id: whole

        property var event: ({})

        function flush(): void {
            const done = event;
            event = {};
            if (done.ACTION)
                root.usb(done);
        }

        interval: 60
        onTriggered: flush()
    }
}
