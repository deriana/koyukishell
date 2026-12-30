pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Apps that open after a login. Only where Koyuki is the desktop for good: at a
// "koyuki on" the login was long ago.
Singleton {
    id: root

    readonly property list<string> chosen: [...Config.apps.login]

    function has(id: string): bool {
        return chosen.includes(id);
    }

    function set(id: string, on: bool): void {
        const rest = chosen.filter(c => c !== id);
        Config.apps.login = on ? [...rest, id] : rest;
        Config.saveSoon();
    }

    function begin(): void {
        if (Quickshell.env("KOYUKI_OWN") === "1" && !Quickshell.env("KOYUKI_TRIAL"))
            first.running = true;
    }

    // Making a folder works once, so a restart of the shell opens nothing again.
    Process {
        id: first

        command: ["sh", "-c", 'mkdir "$XDG_RUNTIME_DIR/koyuki-login-$HYPRLAND_INSTANCE_SIGNATURE" 2> /dev/null']
        onExited: code => {
            if (code === 0)
                open.start();
        }
    }

    // A moment for the list of apps to load, and for the desktop to settle.
    Timer {
        id: open

        interval: 1500
        onTriggered: {
            for (const id of root.chosen) {
                const app = DesktopEntries.byId(id);
                if (app)
                    Apps.run(app);
            }
        }
    }
}
