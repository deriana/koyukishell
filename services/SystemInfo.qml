pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// For the About page and the font list; read when those are looked at.
Singleton {
    id: root

    property var facts: ({})
    property list<string> fonts: []
    property string updates: "" // what the last check said
    readonly property bool checking: check.running

    function refresh(): void {
        read.running = true;
    }

    function listFonts(): void {
        if (fonts.length === 0)
            families.running = true;
    }

    function checkUpdates(): void {
        updates = "";
        check.running = true;
    }

    Process {
        id: read

        command: ["sh", "-c", `. /etc/os-release
            echo "system=$PRETTY_NAME"
            echo "kernel=$(uname -r)"
            echo "desktop=Hyprland $(hyprctl version -j | grep -m1 -oE '"tag": *"[^"]*' | cut -d'"' -f4)"
            echo "shell=$(basename "$(getent passwd "$(id -un)" | cut -d: -f7)")"
            echo "who=$(id -un)@$(uname -n)"
            echo "model=$(cat /sys/class/dmi/id/product_family 2>/dev/null)"
            echo "chip=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//; s/(R)//g; s/(TM)//g; s/ CPU.*//')"
            echo "up=$(cut -d. -f1 /proc/uptime)"
            echo "disk=$(df -B1 --output=used,size / | tail -1)"
            echo "version=$(git -C "$1" log -1 --format='%h, %cs' 2>/dev/null)"`, "sh", Quickshell.shellDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = {};
                for (const line of text.split("\n")) {
                    const at = line.indexOf("=");
                    if (at > 0)
                        now[line.slice(0, at)] = line.slice(at + 1).trim();
                }
                root.facts = now;
            }
        }
    }
    Process {
        id: families

        command: ["sh", "-c", "fc-list :spacing=100 family | cut -d, -f1 | sort -u"]
        stdout: StdioCollector {
            // The narrower "Mono" and "NL" twins of a Nerd Font add nothing here.
            onStreamFinished: root.fonts = text.trim().split("\n").filter(f => f && !/Nerd Font (Mono|Propo)$|NL Nerd Font|Emoji/.test(f))
        }
    }
    Process {
        id: check

        command: ["sh", "-c", "command -v checkupdates > /dev/null || exit 9; timeout 60 checkupdates | wc -l; exit 0"]
        stdout: StdioCollector {
            id: counted
        }
        onExited: code => {
            const n = parseInt(counted.text);
            root.updates = code !== 0 || isNaN(n) ? "Could not check" : n === 0 ? "Up to date" : n === 1 ? "1 update" : `${n} updates`;
        }
    }
}
