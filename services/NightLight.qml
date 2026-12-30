pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Warm colours through hyprsunset, which runs only while this is on.
Singleton {
    id: root

    property bool installed: false
    property bool on: false

    function toggle(): void {
        if (installed)
            on = !on;
    }

    // Looked for again whenever the quick settings open, in case it was just installed.
    function check(): void {
        if (!installed)
            finder.running = true;
    }

    Process {
        id: finder

        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => root.installed = code === 0
    }

    Process {
        running: root.on
        command: ["hyprsunset", "-t", Config.display.nightTemperature.toString()]
        onExited: root.on = false
    }
}
