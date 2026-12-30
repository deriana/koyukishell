pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Other programs in the shell's colours. Only when Koyuki is the desktop for good, so
// that a visit with "koyuki on" leaves another shell's colours as they are.
Singleton {
    id: root

    readonly property bool own: Quickshell.env("KOYUKI_OWN") === "1"
    readonly property bool on: own && Config.theme.apps
    readonly property list<string> colours: {
        const all = Object.assign({}, Theme.homePalette, Theme.terminal, { mode: Theme.dark ? "dark" : "light" });
        return Object.entries(all).map(([name, value]) => `${name}=${value}`);
    }

    // Only here so that the shell starts it.
    function begin(): void {
        soon.restart();
    }

    onColoursChanged: soon.restart()
    onOnChanged: soon.restart()

    Timer {
        id: soon

        interval: 900
        onTriggered: {
            if (!root.on)
                return;
            if (send.running) {
                restart();
                return;
            }
            send.command = ["sh", Quickshell.shellPath("colours/apply.sh"), ...root.colours];
            send.running = true;
        }
    }
    IpcHandler {
        target: "colours"

        function apply(): void {
            soon.restart();
        }
    }
    Process {
        id: send

        stderr: StdioCollector {
            onStreamFinished: if (text.trim())
                console.warn("Colours for apps:", text.trim())
        }
    }
}
