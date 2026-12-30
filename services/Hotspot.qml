pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Shares the internet over Wi-Fi. The card does one thing at a time, so its own
// Wi-Fi connection ends, and what is shared comes from a cable or a phone.
Singleton {
    id: root

    readonly property string profile: "Green Hour hotspot"
    property bool watching: false
    property bool on: false
    property bool busy: false
    property bool made: false
    property string ssid: "Green Hour"
    property string password: ""
    property string error: ""
    property string code: "" // a picture to scan, as a data address
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property bool possible: Connectivity.wifi !== null

    onWatchingChanged: if (watching)
        refresh()

    function refresh(): void {
        read.running = true;
    }

    function start(name: string, pass: string): void {
        if (busy || !possible)
            return;
        busy = true;
        error = "";
        // 2.4 GHz: this card may not start a network of its own on most of 5 GHz.
        change.command = ["sh", "-c", `
            nmcli -g connection.uuid connection show "$1" > /dev/null 2>&1 || nmcli connection add type wifi ifname "$2" con-name "$1" autoconnect no ssid "$3" > /dev/null || exit 1
            nmcli connection modify "$1" connection.interface-name "$2" 802-11-wireless.ssid "$3" 802-11-wireless.mode ap 802-11-wireless.band bg 802-11-wireless-security.key-mgmt wpa-psk 802-11-wireless-security.psk "$4" ipv4.method shared ipv6.method ignore || exit 1
            nmcli radio wifi on
            nmcli --wait 25 connection up "$1" > /dev/null`, "sh", profile, Connectivity.wifi.name, name, pass];
        change.running = true;
    }

    // NetworkManager then goes back to the Wi-Fi it knows by itself.
    function stop(): void {
        if (busy)
            return;
        busy = true;
        error = "";
        change.command = ["nmcli", "--wait", "15", "connection", "down", profile];
        change.running = true;
    }

    // Easy to read out loud: no letters that look alike.
    function invent(): string {
        const letters = "abcdefghjkmnpqrstuvwxyz23456789";
        return Array.from({ length: 10 }, () => letters[Math.floor(Math.random() * letters.length)]).join("");
    }

    function draw(): void {
        const safe = t => t.replace(/([\\;,:"])/g, "\\$1");
        picture.words = `WIFI:T:WPA;S:${safe(ssid)};P:${safe(password)};;`;
        picture.running = true;
    }

    Process {
        id: read

        command: ["sh", "-c", `nmcli -t -f NAME connection show --active | grep -qxF "$1" && echo yes || echo no
            nmcli -s -e no -g 802-11-wireless.ssid,802-11-wireless-security.psk connection show "$1" 2>/dev/null`, "sh", root.profile]
        stdout: StdioCollector {
            onStreamFinished: {
                const [on, ssid, password] = text.split("\n");
                root.on = on === "yes";
                root.made = !!ssid;
                if (ssid) {
                    root.ssid = ssid;
                    root.password = password ?? "";
                } else if (!root.password) {
                    root.password = root.invent();
                }
                if (root.on)
                    root.draw();
            }
        }
    }
    Process {
        id: change

        onExited: code => {
            root.busy = false;
            if (code !== 0)
                root.error = "Could not start it";
            root.refresh();
        }
    }
    Process {
        id: picture

        property string words: ""

        command: ["qrencode", "-t", "SVG", "-m", "2", "-o", "-"]
        stdinEnabled: true
        onStarted: {
            write(words);
            stdinEnabled = false; // the end of the text
        }
        onExited: stdinEnabled = true
        stdout: StdioCollector {
            onStreamFinished: root.code = text ? "data:image/svg+xml;utf8," + encodeURIComponent(text) : ""
        }
    }
    Timer {
        interval: 4000
        repeat: true
        running: root.watching && !root.busy
        onTriggered: root.refresh()
    }
}
