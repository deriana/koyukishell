pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// NetBird, and the OpenVPN and WireGuard profiles NetworkManager knows.
Singleton {
    id: root

    property bool watching: false // on screen, so keep it up to date
    property list<var> profiles: [] // { id, name, kind, on }
    property var bird: null // NetBird: { on, note }, or null when it is not there
    readonly property list<var> all: [...(bird ? [{ id: "netbird", name: "NetBird", kind: "NetBird", on: bird.on, note: bird.note }] : []), ...profiles]
    readonly property var active: all.find(v => v.on) ?? null
    property string busy: "" // the id that is being switched
    property string failed: "" // the id that could not, and why
    property string error: ""
    property bool asks: false // it failed for want of a name and password

    onWatchingChanged: if (watching)
        refresh()

    function refresh(): void {
        list.running = true;
        birdList.running = true;
    }

    // On picks the one used last.
    function toggle(): void {
        if (busy)
            return;
        if (active)
            set(active, false);
        else if (all.length > 0)
            set(all.find(v => v.id === store.last) ?? all[0], true);
    }

    function set(vpn: var, on: bool): void {
        if (busy)
            return;
        busy = vpn.id;
        failed = error = "";
        asks = false;
        if (on) {
            store.last = vpn.id;
            file.writeAdapter();
        }
        change.command = vpn.id === "netbird" ? ["timeout", "60", "netbird", on ? "up" : "down"] : ["nmcli", "--wait", "40", "connection", on ? "up" : "down", "uuid", vpn.id];
        change.running = true;
    }

    // Kept by NetworkManager with the profile, where only the system can read it.
    function signIn(vpn: var, user: string, password: string): void {
        if (busy)
            return;
        busy = vpn.id;
        keep.vpn = vpn;
        keep.words = `set vpn.user-name ${user}\nset vpn.secrets password=${password}\nsave\nquit\n`;
        // Imported profiles are marked to ask every time; this one is to be kept.
        keep.command = ["sh", "-c", 'nmcli connection modify uuid "$1" +vpn.data password-flags=0; exec nmcli connection edit uuid "$1"', "sh", vpn.id];
        keep.running = true;
    }

    function forget(vpn: var): void {
        remove.command = ["nmcli", "connection", "delete", "uuid", vpn.id];
        remove.running = true;
    }

    // Asks for an .ovpn or WireGuard .conf file. WireGuard would connect right
    // after it was added, so that is turned off again.
    function add(): void {
        if (!pick.running)
            pick.running = true;
    }

    // nmcli writes a colon inside a name as \:
    function fields(line: string): list<string> {
        return line.replace(/\\\\/g, "\u0001").replace(/\\:/g, "\u0002").split(":").map(f => f.replace(/\u0002/g, ":").replace(/\u0001/g, "\\"));
    }

    Process {
        id: list

        command: ["sh", "-c", "nmcli -t -f DEVICE,STATE device | grep externally; echo --; nmcli -t -f UUID,TYPE,ACTIVE,DEVICE,NAME connection show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").map(l => root.fields(l));
                const cut = lines.findIndex(l => l[0] === "--");
                // Made by another program, such as NetBird's own.
                const foreign = lines.slice(0, cut).map(l => l[0]);
                root.profiles = lines.slice(cut + 1).filter(l => ["vpn", "wireguard"].includes(l[1]) && !foreign.includes(l[3])).map(l => ({ id: l[0], name: l[4], kind: l[1] === "vpn" ? "OpenVPN" : "WireGuard", on: l[2] === "yes", note: "" })).sort((a, b) => a.name.localeCompare(b.name));
            }
        }
    }
    Process {
        id: birdList

        command: ["sh", "-c", "command -v netbird > /dev/null && timeout 5 netbird status --json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const now = JSON.parse(text);
                    const on = now.daemonStatus === "Connected";
                    root.bird = { on: on, note: on ? `Connected, ${now.peers.connected} of ${now.peers.total} devices online` : now.daemonStatus === "NeedsLogin" ? "Needs to log in" : "" };
                } catch (e) {
                    root.bird = null;
                }
            }
        }
    }
    Process {
        id: change

        stdout: SplitParser {
            // NetBird gives an address to log in at when it has to.
            onRead: line => {
                const url = line.match(/https:\/\/\S+/)?.[0];
                if (url && root.busy === "netbird")
                    Quickshell.execDetached(["xdg-open", url]);
            }
        }
        stderr: StdioCollector {
            id: complaint
        }
        onExited: code => {
            if (code !== 0) {
                root.failed = root.busy;
                root.asks = /secrets|password/i.test(complaint.text);
                root.error = root.asks ? "Needs a name and password" : code === 124 ? "Took too long" : "Could not switch it";
            }
            root.busy = "";
            root.refresh();
        }
    }
    Process {
        id: keep

        property var vpn: null
        property string words: ""

        stdinEnabled: true
        onStarted: {
            write(words);
            words = "";
        }
        onExited: {
            const it = vpn;
            root.busy = "";
            root.set(it, true);
        }
    }
    Process {
        id: remove

        onExited: root.refresh()
    }
    Process {
        id: pick

        command: ["sh", "-c", `file=$(zenity --file-selection --title="Add a VPN" --file-filter="VPN files | *.ovpn *.conf" 2>/dev/null) || exit 0
            case $file in *.ovpn) type=openvpn ;; *) type=wireguard ;; esac
            made=$(LC_ALL=C nmcli connection import type $type file "$file") || exit 1
            uuid=$(printf %s "$made" | grep -oE '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}')
            nmcli connection modify uuid "$uuid" connection.autoconnect no
            nmcli connection down uuid "$uuid" 2>/dev/null
            printf 'ok %s' "$made"`]
        stdout: StdioCollector {
            id: made
        }
        onExited: code => {
            if (code !== 0)
                Osd.say("Could not read that VPN file");
            else if (made.text.startsWith("ok"))
                Osd.say("VPN added");
            root.refresh();
        }
    }
    Timer {
        interval: 4000
        repeat: true
        running: root.watching && !root.busy
        onTriggered: root.refresh()
    }

    FileView {
        id: file

        path: Quickshell.statePath("vpn.json")
        blockLoading: true
        printErrors: false // missing until the first use

        JsonAdapter {
            id: store

            property string last: ""
        }
    }
}
