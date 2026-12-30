pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.config

// Twenty sound levels from cava, from 0 to 1. Cava only runs while music plays.
Singleton {
    id: root

    readonly property int bars: 20
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    property list<real> levels: []

    Process {
        running: root.playing && Config.bar.visualizer
        command: ["cava", "-p", Quickshell.shellPath("assets/cava.conf")]
        onRunningChanged: if (!running)
            root.levels = []
        stdout: SplitParser {
            onRead: line => root.levels = line.split(";", root.bars).map(v => Number(v) / 100)
        }
    }
}
