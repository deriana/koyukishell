pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property int volume: Math.round((sink?.audio?.volume ?? 0) * 100)
    readonly property bool muted: sink?.audio?.muted ?? true
    readonly property bool micMuted: source?.audio?.muted ?? true
    readonly property bool headphones: /head(phone|set)|bluez/i.test((sink?.name ?? "") + " " + (sink?.description ?? "") + " " + (sink?.properties["device.icon-name"] ?? sink?.properties["device.icon_name"] ?? ""))

    // Sinks with nothing plugged in, such as empty HDMI ports.
    property list<string> unplugged: []
    readonly property list<PwNode> sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio && (n === sink || !unplugged.includes(n.name)))

    // Drops the words all outputs of a sound card share, leaving "Speaker".
    function shortName(node: PwNode): string {
        const name = node.description || node.nickname || node.name;
        const others = Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n !== node).map(n => n.description);
        const words = name.split(" ");
        let shared = 0;
        while (shared < words.length - 1 && others.some(o => o.startsWith(words.slice(0, shared + 1).join(" ") + " ")))
            shared++;
        return words.slice(shared).join(" ");
    }

    function use(node: PwNode): void {
        Pipewire.preferredDefaultAudioSink = node;
    }

    function refreshPorts(): void {
        ports.running = true;
    }

    function setVolume(value: int): void {
        if (!sink?.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(100, value)) / 100;
    }

    function nudge(step: int): void {
        setVolume(volume + step);
    }

    function toggleMute(): void {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    Process {
        id: ports

        running: true
        command: ["pactl", "-f", "json", "list", "sinks"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.unplugged = JSON.parse(text).filter(s => s.ports.length > 0 && s.ports.every(p => p.availability === "not available")).map(s => s.name);
                } catch (e) {
                    root.unplugged = [];
                }
            }
        }
    }
}
