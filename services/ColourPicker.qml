pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Click anywhere on the screen to copy the colour there.
Singleton {
    id: root

    function start(): void {
        if (!picker.running)
            soon.restart();
    }

    // Panels fade out first, so they are not in the picture.
    Timer {
        id: soon

        interval: 350
        onTriggered: picker.running = true
    }
    Process {
        id: picker

        command: ["hyprpicker", "--format=hex", "--no-fancy"]
        stdout: StdioCollector {
            onStreamFinished: {
                const hex = text.match(/#[0-9a-f]{6}/i)?.[0].toUpperCase();
                if (!hex)
                    return; // cancelled
                Quickshell.execDetached(["wl-copy", "--", hex]);
                Osd.say(`${hex}  Copied`, hex);
            }
        }
    }
}
