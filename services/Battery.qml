pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config

// Warns when the battery runs low, and can stop charging early to spare it.
Singleton {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool present: device?.isLaptopBattery ?? false
    readonly property int percent: Math.round((device?.percentage ?? 0) * 100)
    readonly property bool draining: present && UPower.onBattery
    readonly property bool low: draining && percent <= Config.battery.low
    readonly property int step: !draining || percent <= 0 ? 0 : percent <= 5 ? 3 : percent <= 10 ? 2 : low ? 1 : 0
    property int warned: 0 // the last step told about, since it was plugged in
    property var note: null

    // The limit is kept by the system, also after a restart.
    property bool limitable: false
    property bool limited: false
    property int limit: 80

    // Only here so that the shell starts it.
    function begin(): void {
    }

    onStepChanged: tell()
    onDrainingChanged: if (!draining) {
        warned = 0;
        settle();
    }

    function settle(): void {
        if (note)
            Notifications.dismiss(note);
        note = null;
    }

    function tell(): void {
        if (step <= warned)
            return;
        warned = step;
        settle();
        const left = device.timeToEmpty > 0 ? `About ${Math.max(1, Math.round(device.timeToEmpty / 60))} minutes left. ` : "";
        note = Notifications.say({
            title: step === 3 ? `Battery almost empty, ${percent}%` : `Battery low, ${percent}%`,
            body: left + (step === 3 ? "Plug in now or save your work." : "Plug in the charger."),
            symbol: "battery",
            urgent: step > 1,
            stay: step > 1 ? -1 : 10
        });
    }

    function setLimited(on: bool): void {
        call.command = ["sh", "-c", 'exec busctl --system call org.freedesktop.UPower "$(upower -e | grep -m1 battery_)" org.freedesktop.UPower.Device EnableChargeThreshold b "$1"', "sh", on ? "true" : "false"];
        call.running = true;
    }

    function refresh(): void {
        read.running = true;
    }

    Process {
        id: call

        onExited: root.refresh()
    }
    Process {
        id: read

        running: true
        command: ["sh", "-c", 'p=$(upower -e | grep -m1 battery_) && for n in ChargeThresholdSupported ChargeThresholdEnabled ChargeEndThreshold; do busctl --system get-property org.freedesktop.UPower "$p" org.freedesktop.UPower.Device "$n" | cut -d" " -f2; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const [able, on, end] = text.trim().split("\n");
                root.limitable = able === "true";
                root.limited = on === "true";
                root.limit = parseInt(end) || 80;
            }
        }
    }
}
