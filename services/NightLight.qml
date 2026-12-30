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

    Process {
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
