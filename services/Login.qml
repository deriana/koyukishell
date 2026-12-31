pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Keeps the login screen looking like the lock screen. SDDM cannot look into a home
// folder, so what it shows is copied to one that "koyuki login on" made for it.
Singleton {
    id: root

    readonly property string folder: Quickshell.env("KOYUKI_LOGIN_DIR") || "/var/lib/koyuki"
    property bool installed: false
    readonly property string look: {
        const values = { rounding: Config.theme.rounding, font: Theme.font, clock: Config.bar.clock === "12h" ? "h:mm" : "HH:mm", size: Config.lock.size, date: Config.lock.date ? 1 : 0, blur: Config.lock.blur ? 1 : 0 };
        for (const name of ["solid", "field", "accent", "ink", "text", "sub", "alert", "base"])
            values[name] = Theme.lockPalette[name];
        values.shade = Theme.paletteFor(Theme.lockChoice, true, Theme.lockTone).ink;
        return "[General]\n" + Object.entries(values).map(([k, v]) => `${k}="${v}"`).join("\n");
    }
    readonly property string picture: decodeURIComponent(Wallpapers.lockSource.replace(/^file:\/\//, ""))
    readonly property string video: Config.theme.motionAtLogin && Wallpapers.moves(Wallpapers.locked) ? Wallpapers.locked : ""

    // Only here so that the shell starts it.
    function begin(): void {
        soon.restart();
    }

    onLookChanged: soon.restart()
    onPictureChanged: soon.restart()
    onVideoChanged: soon.restart()

    Timer {
        id: soon

        interval: 1500
        onTriggered: {
            if (send.running) {
                restart();
            } else if (root.picture) {
                send.command = ["sh", Quickshell.shellPath("sddm/sync.sh"), root.folder, root.look, root.picture, root.video];
                send.running = true;
            }
        }
    }
    Process {
        id: send

        onExited: code => root.installed = code === 0
    }
}
