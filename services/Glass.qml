pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// The panels ask for blur themselves; Hyprland only has one strength for all of
// it. That is set from here, and again after its config was loaded anew.
Singleton {
    id: root

    readonly property int strength: Math.max(4, Math.min(32, Config.theme.blurBy))

    // Only here so that the shell starts it.
    function begin(): void {
        apply();
    }

    function apply(): void {
        const parts = [];
        if (Theme.frosted)
            parts.push(`hl.config({ decoration = { blur = { enabled = true, passes = 3, size = ${Math.max(1, Math.round(strength / 4))} } } })`);
        // What hangs off the bar cannot ask for blur itself, so that takes a rule.
        parts.push(`green_hour_popups = green_hour_popups or hl.layer_rule({ name = "green-hour-popups", match = { namespace = "green-hour-bar" }, blur_popups = true, ignore_alpha = 0.5 })`);
        parts.push(`green_hour_popups:set_enabled(${Theme.frosted})`);
        Quickshell.execDetached(["hyprctl", "eval", parts.join("; ")]);
    }

    onStrengthChanged: soon.restart()

    Connections {
        target: Theme
        function onFrostedChanged(): void {
            soon.restart();
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "configreloaded")
                soon.restart();
        }
    }
    Timer {
        id: soon

        interval: 100
        onTriggered: root.apply()
    }
}
