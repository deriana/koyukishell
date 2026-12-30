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

    // By the clock, but a change by hand holds until the next turn.
    readonly property bool late: clock.hours >= 18 || clock.hours < 6
    readonly property bool due: installed && Config.display.nightAuto && late

    onDueChanged: if (installed && (due || Config.display.nightAuto))
        on = due

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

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

    // A new warmth is told to the one that runs already.
    Connections {
        target: Config.display
        function onNightTemperatureChanged(): void {
            if (light.running)
                warm.restart();
        }
    }
    Timer {
        id: warm

        interval: 80
        onTriggered: Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", Config.display.nightTemperature.toString()])
    }
    Process {
        id: light

        running: root.on
        onRunningChanged: if (!running)
            root.on = false
        Component.onCompleted: command = ["hyprsunset", "-t", Config.display.nightTemperature.toString()]
        onStarted: warm.restart()
    }
}
