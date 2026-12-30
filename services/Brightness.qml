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

        onExited: if (root.wanted >= 0)
            root.flush()
    }
}
