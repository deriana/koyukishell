pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool available: false
    property int percent: 100
    property int wanted: -1

    function refresh(): void {
        read.running = true;
    }

    // One brightnessctl at a time; while it runs, only the newest value is kept.
    function set(value: int): void {
        percent = Math.max(10, Math.min(100, value));
        wanted = percent;
        if (!write.running)
            flush();
    }

    function nudge(step: int): void {
        set(percent + step);
    }

    function flush(): void {
        write.command = ["brightnessctl", "-q", "-c", "backlight", "set", wanted + "%"];
        wanted = -1;
        write.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: read

        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const value = parseInt(text.split("\n")[0].split(",")[3]);
                root.available = !isNaN(value);
                if (root.available)
                    root.percent = value;
            }
        }
    }

    Process {
        id: write

        onExited: {
            own.restart();
            if (root.wanted >= 0)
                root.flush();
        }
    }

    // The kernel tells when anything else changed it, such as another program's keys.
    Timer {
        id: own

        interval: 300
    }
    Timer {
        id: soon

        interval: 40
        onTriggered: root.refresh()
    }
    Process {
        running: true
        stdinEnabled: true // closes with the shell, and ends it
        command: ["sh", "-c", "udevadm monitor --kernel --subsystem-match=backlight & cat > /dev/null; kill $!"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("backlight") && !write.running && !own.running)
                    soon.restart();
            }
        }
    }
}
