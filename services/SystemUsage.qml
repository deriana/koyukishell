pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// How busy the computer is. Shares go from 0 to 1. Only what the bar shows is read,
// and everything while the system popup is open.
Singleton {
    id: root

    property real cpu: 0
    property real memory: 0
    property real totalGb: 0
    readonly property real usedGb: memory * totalGb
    property real swap: 0
    property real swapTotalGb: 0
    readonly property real swapGb: swap * swapTotalGb
    property real speed: 0 // GHz, the average of all cores
    property real heat: 0 // degrees Celsius
    readonly property bool hot: heat >= 95
    property int fan: 0 // turns a minute
    property int graphics: 0 // MHz
    property real disk: 0
    property real diskFreeGb: 0
    property real down: 0 // bytes a second
    property real up: 0
    property list<var> busy: [] // { name, cpu, memory in bytes }, in no order

    property var sensors: ({}) // the files that heat, fan and graphics are read from
    readonly property bool hasHeat: !!sensors.heat
    readonly property bool hasFan: !!sensors.fan
    readonly property bool hasGraphics: !!sensors.graphics

    property int watchers: 0
    readonly property bool watched: watchers > 0
    property real lastIdle: 0
    property real lastTotal: 0
    property var lastNet: null
    property var lastTimes: null

    function watch(on: bool): void {
        watchers += on ? 1 : -1;
    }

    // 1.2M, 340K
    function rate(bytes: real): string {
        return bytes >= 1e6 ? (bytes / 1e6).toFixed(1) + "M" : Math.round(bytes / 1e3) + "K";
    }

    onWatchedChanged: {
        lastTimes = null; // a share since the last visit would say nothing about now
        if (watched) {
            tick();
            space.running = true;
        } else {
            busy = [];
        }
    }

    function tick(): void {
        stat.reload();
        meminfo.reload();
        if (watched || Config.bar.cpuAs === "speed")
            clocks.reload();
        if (hasHeat && (watched || Config.bar.temperature))
            heatFile.reload();
        if (hasFan && (watched || Config.bar.fan))
            fanFile.reload();
        if (hasGraphics && (watched || Config.bar.graphics))
            graphicsFile.reload();
        if (watched || Config.bar.network)
            net.reload();
        if (watched)
            programs.running = true;
    }

    Timer {
        // Two looks are needed for a share, so the second one comes soon.
        interval: root.watched && root.busy.length === 0 ? 700 : 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.tick()
    }
    Timer {
        interval: 60000
        running: Config.bar.storage
        repeat: true
        triggeredOnStart: true
        onTriggered: space.running = true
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
            const read = name => Number(data.match(new RegExp(name + ":\\s+(\\d+)"))?.[1] ?? 0);
            const total = read("MemTotal");
            const swap = read("SwapTotal");
            if (total > 0)
                root.memory = 1 - read("MemAvailable") / total;
            root.totalGb = total / 1048576;
            root.swap = swap > 0 ? 1 - read("SwapFree") / swap : 0;
            root.swapTotalGb = swap / 1048576;
        }
    }

    FileView {
        id: clocks

        path: "/proc/cpuinfo"
        onLoaded: {
            const all = (text().match(/^cpu MHz\s*:\s*[\d.]+/gm) ?? []).map(l => Number(l.split(":")[1]));
            if (all.length > 0)
                root.speed = all.reduce((sum, v) => sum + v, 0) / all.length / 1000;
        }
    }

    FileView {
        id: heatFile

        path: root.sensors.heat ?? ""
        printErrors: false
        onLoaded: root.heat = Number(text()) / 1000
    }
    FileView {
        id: fanFile

        path: root.sensors.fan ?? ""
        printErrors: false
        onLoaded: root.fan = Number(text())
    }
    FileView {
        id: graphicsFile

        path: root.sensors.graphics ?? ""
        printErrors: false
        onLoaded: root.graphics = Number(text())
    }

    FileView {
        id: net

        path: "/proc/net/dev"
        onLoaded: {
            // Real adapters only: what a VPN or container sends passes through one of them too.
            const now = { at: Date.now(), down: 0, up: 0 };
            for (const line of text().split("\n")) {
                const parts = line.trim().split(/[:\s]+/);
                if (/^(wl|en|eth|ww|usb)/.test(parts[0])) {
                    now.down += Number(parts[1]);
                    now.up += Number(parts[9]);
                }
            }
            const last = root.lastNet;
            const seconds = last ? (now.at - last.at) / 1000 : 0;
            if (last && seconds < 0.3)
                return;
            // After a long pause the average would be old news.
            root.down = seconds > 0 && seconds < 10 ? Math.max(0, now.down - last.down) / seconds : 0;
            root.up = seconds > 0 && seconds < 10 ? Math.max(0, now.up - last.up) / seconds : 0;
            root.lastNet = now;
        }
    }

    // The numbers of these folders change from one start to the next.
    Process {
        running: true
        command: ["sh", "-c", `
            for want in coretemp k10temp zenpower cpu_thermal acpitz; do
                for h in /sys/class/hwmon/hwmon*; do
                    [ "$(cat "$h/name" 2>/dev/null)" = "$want" ] && [ -r "$h/temp1_input" ] && echo "heat=$h/temp1_input" && break 2
                done
            done
            for f in /sys/class/hwmon/hwmon*/fan1_input; do [ -r "$f" ] && echo "fan=$f" && break; done
            for f in /sys/class/drm/card*/gt_act_freq_mhz; do [ -r "$f" ] && echo "graphics=$f" && break; done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.trim().split("\n")) {
                    const [name, path] = line.split("=");
                    if (path)
                        found[name] = path;
                }
                root.sensors = found;
            }
        }
    }

    Process {
        id: space

        command: ["df", "-B1", "--output=used,avail", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [used, free] = (text.trim().split("\n")[1] ?? "").trim().split(/\s+/).map(Number);
                if (used + free > 0) {
                    root.disk = used / (used + free);
                    root.diskFreeGb = free / 1e9;
                }
            }
        }
    }

    // Everything that runs. The processes of one program count as one.
    Process {
        id: programs

        command: ["sh", "-c", `head -n1 /proc/stat
            cat /proc/[0-9]*/stat 2>/dev/null
            grep -H '^RssAnon' /proc/[0-9]*/status 2>/dev/null
            find /proc -maxdepth 2 -path '/proc/[0-9]*/exe' -printf 'exe %h %l\\n' 2>/dev/null
            exit 0`]
        stdout: StdioCollector {
            onStreamFinished: root.count(text)
        }
    }

    function count(text: string): void {
        const times = {};
        const names = {};
        const sizes = {};
        const files = {};
        let total = 0;
        for (const line of text.split("\n")) {
            let found;
            if (line.startsWith("cpu ")) {
                total = line.trim().split(/\s+/).slice(1, 9).reduce((sum, v) => sum + Number(v), 0);
            } else if (line.startsWith("/proc/")) {
                if ((found = line.match(/^\/proc\/(\d+)\/status:RssAnon:\s+(\d+)/)))
                    sizes[found[1]] = Number(found[2]) * 1024;
            } else if (line.startsWith("exe ")) {
                if ((found = line.match(/^exe \/proc\/(\d+) (\/.+)$/)))
                    files[found[1]] = found[2].replace(/ \(deleted\)$/, "");
            } else if (line.includes(") ")) {
                const pid = line.slice(0, line.indexOf(" "));
                const rest = line.slice(line.lastIndexOf(")") + 2).split(" ");
                times[pid] = Number(rest[11]) + Number(rest[12]);
                // 2 is the parent of all kernel threads.
                names[pid] = pid === "2" || rest[1] === "2" ? "kernel" : line.slice(line.indexOf("(") + 1, line.lastIndexOf(")"));
            }
        }
        const last = lastTimes;
        lastTimes = { total: total, times: times };
        if (!watched || !last || total <= last.total)
            return;
        const groups = {};
        for (const pid of Object.keys(times).sort((a, b) => a - b)) {
            const file = files[pid] ?? "";
            // Scripts share their interpreter without being one program.
            const key = file && !/\/(python|node|bash|fish|zsh|sh|dash|perl|ruby|electron|java)[\d.]*$/.test(file) ? file : names[pid];
            const group = groups[key] ?? (groups[key] = { name: names[pid], cpu: 0, memory: 0 });
            group.cpu += Math.max(0, times[pid] - (last.times[pid] ?? 0)) / (total - last.total);
            group.memory += sizes[pid] ?? 0;
        }
        busy = Object.values(groups);
    }
}
