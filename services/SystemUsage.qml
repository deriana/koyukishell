pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Processor and memory use, from 0 to 1.
Singleton {
    id: root

    property real cpu: 0
    property real memory: 0
    property real totalGb: 0
    readonly property real usedGb: memory * totalGb
    property real lastIdle: 0
    property real lastTotal: 0

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
        }
    }

    FileView {
        id: stat

        path: "/proc/stat"
        onLoaded: {
            const ticks = text().split("\n", 1)[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const idle = ticks[3] + ticks[4];
            const total = ticks.reduce((sum, v) => sum + v, 0);
            if (root.lastTotal > 0 && total > root.lastTotal)
                root.cpu = 1 - (idle - root.lastIdle) / (total - root.lastTotal);
            root.lastIdle = idle;
            root.lastTotal = total;
        }
    }

    FileView {
        id: meminfo

        path: "/proc/meminfo"
        onLoaded: {
            const data = text();
            const total = Number(data.match(/MemTotal:\s+(\d+)/)?.[1] ?? 0);
            const free = Number(data.match(/MemAvailable:\s+(\d+)/)?.[1] ?? 0);
            if (total > 0)
                root.memory = 1 - free / total;
            root.totalGb = total / 1048576;
        }
    }
}
