pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.config

// Twenty sound levels from cava, from 0 to 1. Cava only runs while music plays;
// without sound a slow wave goes through the bars.
Singleton {
    id: root

    readonly property int bars: 20
    property int viewers: 0 // panels that show it besides the bar
    readonly property bool wanted: Config.bar.visualizer || viewers > 0
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    property list<real> levels: []
    readonly property bool sounding: playing && levels.some(v => v > 0.02)
    property real calm: sounding ? 0 : 1 // how much of the wave shows
    property real time: 0 // of the wave, in seconds

    // Short pauses in a song are not worth a wave.
    Behavior on calm {
        SequentialAnimation {
            PauseAnimation {
                duration: root.sounding ? 0 : 500
            }
            NumberAnimation {
                duration: root.sounding ? 250 : 900
                easing.type: Easing.InOutQuad
            }
        }
    }

    function level(i: int): real {
        const sound = levels[i] ?? 0;
        if (calm === 0)
            return sound;
        const wave = 0.28 + 0.18 * Math.sin(i * 0.55 - time * 1.7) + 0.08 * Math.sin(i * 0.23 + time * 0.9);
        return sound * (1 - calm) + wave * calm;
    }

    Timer {
        interval: 50
        repeat: true
        running: root.calm > 0 && root.wanted && !Lock.locked
        onTriggered: root.time += interval / 1000
    }

    Process {
        running: root.playing && root.wanted
        command: ["cava", "-p", Quickshell.shellPath("assets/cava.conf")]
        stdout: SplitParser {
            onRead: line => root.levels = line.split(";", root.bars).map(v => Number(v) / 100)
        }
    }
}
