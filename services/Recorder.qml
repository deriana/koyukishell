pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config

// Records the screen, or a part of it, to a file. The recorder runs on its own, so
// a restart of the shell does not break the video; the new shell picks it up again.
Singleton {
    id: root

    readonly property string mark: `${Quickshell.env("XDG_RUNTIME_DIR")}/green-hour-recording-${Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")}`
    property bool recording: false
    property bool stopping: false
    property int pid: 0
    property real began: 0
    property string file: ""
    readonly property int seconds: recording ? Math.max(0, Math.floor((now - began) / 1000)) : 0
    property real now: 0
    readonly property string clock: `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`

    // Only here so that the shell starts it.
    function begin(): void {
    }

    // The area is in the compositor's own pixels, across all screens.
    function start(area: rect, sound: bool): void {
        if (recording || starter.running)
            return;
        const region = `${Math.round(area.width)}x${Math.round(area.height)}+${Math.round(area.x)}+${Math.round(area.y)}`;
        const rate = Math.min(60, Math.round(Hyprland.focusedMonitor?.lastIpcObject.refreshRate ?? 60));
        const program = Session.nested ? Quickshell.shellPath("dev/record.sh") : "gpu-screen-recorder";
        const name = `Recording_${Qt.formatDateTime(new Date(), "yyyy-MM-dd_hh.mm.ss")}.mp4`;
        starter.command = ["sh", "-c", `mark=$1; name=$2; shift 2
            dir=$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")/Recordings; mkdir -p "$dir" || exit 1
            setsid "$@" -o "$dir/$name" > /dev/null 2> "$mark.log" &
            printf '%s\\n%s\\n%s\\n' $! "$(date +%s%3N)" "$dir/$name" > "$mark"`, "sh", mark, name, program, "-w", "region", "-region", region, "-f", String(rate), "-c", "mp4", ...(sound ? ["-a", "default_output"] : [])];
        // The panel fades out first, so it is not in the video.
        soon.restart();
    }

    function stop(): void {
        if (!recording || stopping)
            return;
        stopping = true;
        Quickshell.execDetached(["kill", "-INT", String(pid)]);
    }

    function done(saved: bool): void {
        const video = file;
        recording = stopping = false;
        if (!saved) {
            Notifications.say({ title: "Could not record the screen", body: "The recorder stopped by itself.", symbol: "record" });
            return;
        }
        Notifications.say({
            title: "Recording saved",
            body: video.split("/").pop(),
            symbol: "record",
            stay: 8,
            actions: [
                { identifier: "play", text: "Play", invoke: () => Quickshell.execDetached(["xdg-open", video]) },
                { identifier: "folder", text: "Folder", invoke: () => Quickshell.execDetached(["sh", "-c", 'gdbus call --session --dest org.freedesktop.FileManager1 --object-path /org/freedesktop/FileManager1 --method org.freedesktop.FileManager1.ShowItems "[\'file://$1\']" "" || xdg-open "${1%/*}"', "sh", video]) }
            ]
        });
    }

    Timer {
        id: soon

        interval: 300
        onTriggered: starter.running = true
    }
    Process {
        id: starter

        onExited: watch.running = true
    }
    // Tells what is being recorded, then waits until it ends.
    Process {
        id: watch

        running: true
        command: ["sh", "-c", `[ -s "$1" ] || exit 3
            { read -r pid; read -r began; read -r file; } < "$1"
            grep -qa recorder "/proc/$pid/cmdline" 2>/dev/null || grep -qa record.sh "/proc/$pid/cmdline" 2>/dev/null && printf '%s\\n%s\\n%s\\n.\\n' "$pid" "$began" "$file"
            tail --pid="$pid" -f /dev/null > /dev/null
            kill -0 "$pid" 2>/dev/null && exit 3
            rm -f "$1"
            [ -s "$file" ] && exit 0 || exit 4`, "sh", root.mark]
        stdout: SplitParser {
            property list<string> lines: []

            onRead: line => {
                if (line !== ".") {
                    lines = [...lines, line];
                    return;
                }
                root.pid = parseInt(lines[0]);
                root.began = parseFloat(lines[1]);
                root.now = Date.now();
                root.file = lines[2];
                root.recording = true;
                lines = [];
            }
        }
        onExited: code => {
            if (code === 0 || code === 4)
                root.done(code === 0);
        }
    }
    Timer {
        interval: 500
        repeat: true
        running: root.recording
        onTriggered: root.now = Date.now()
    }
}
