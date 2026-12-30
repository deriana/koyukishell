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

    // Outputs and inputs with nothing plugged in, such as empty HDMI ports.
    property list<string> unplugged: []
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio && (n === sink || !unplugged.includes(n.name)))

    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && (n === source || !unplugged.includes(n.name)))
    readonly property var apps: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream && n.audio)

    // Drops the words all outputs of a sound card share, leaving "Speaker".
    function shortName(node: PwNode): string {
        const name = node.description || node.nickname || node.name;
        const others = Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n !== node).map(n => n.description);
        const words = name.split(" ");
        let shared = 0;
        while (shared < words.length - 1 && others.some(o => o.startsWith(words.slice(0, shared + 1).join(" ") + " ")))
            shared++;
        return words.slice(shared).join(" ");
    }

    // The sounds of a media player. An app can have more than one.
    function streamsOf(player: var): var {
        const names = [player?.identity, player?.desktopEntry].map(n => (n ?? "").toLowerCase()).filter(n => n.length > 2);
        return apps.filter(node => {
            const own = [node.properties["application.name"], node.properties["application.process.binary"], node.name].map(n => (n ?? "").toLowerCase()).filter(n => n.length > 2);
            return own.some(o => names.some(n => o.includes(n) || n.includes(o)));
        });
    }

    function setStreams(nodes: var, value: real): void {
        for (const node of nodes.filter(n => n.audio)) {
            node.audio.muted = false;
            node.audio.volume = Math.max(0, Math.min(1, value));
        }
    }

    function use(node: PwNode): void {
        Pipewire.preferredDefaultAudioSink = node;
    }

    function useSource(node: PwNode): void {
        Pipewire.preferredDefaultAudioSource = node;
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

    function toggleMic(): void {
        if (source?.audio)
            source.audio.muted = !source.audio.muted;
    }

    PwObjectTracker {
        objects: Pipewire.nodes.values.filter(n => n.audio)
    }

    Process {
        id: ports

        running: true
        command: ["pactl", "-f", "json", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const all = JSON.parse(text);
                    root.unplugged = [...all.sinks, ...all.sources].filter(s => s.ports.length > 0 && s.ports.every(p => p.availability === "not available")).map(s => s.name);
                } catch (e) {
                    root.unplugged = [];
                }
            }
        }
    }
}
