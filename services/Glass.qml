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
        if (Theme.frosted || Config.hyprland.blur)
            parts.push(`hl.config({ decoration = { blur = { enabled = true, passes = 3, size = ${Math.max(1, Math.round(strength / 4))} } } })`);
        // What hangs off the bar cannot ask for blur itself, so that takes a rule.
        parts.push(`koyuki_popups = koyuki_popups or hl.layer_rule({ name = "koyuki-popups", match = { namespace = "koyuki-bar" }, blur_popups = true, ignore_alpha = 0.5 })`);
        parts.push(`koyuki_popups:set_enabled(${Theme.frosted})`);
        parts.push(`if koyuki_plain then koyuki_plain:set_enabled(${!Config.hyprland.blur}) end`);
        const sheer = Math.max(0.6, Math.min(1, Config.hyprland.opacity)).toFixed(2);
        // Updates the rule of that name in hypr/windows.lua, in its place.
        parts.push(`if koyuki_own then hl.window_rule({ name = "koyuki-sheer", match = { class = "negative:" .. koyuki_terminals }, opacity = "${sheer} override ${sheer} override 1 override" }) end`);
        Quickshell.execDetached(["hyprctl", "eval", parts.join("; ")]);
        whole.restart();
    }

    // Hyprland draws only what changes, and a window would get its blur in patches.
    Timer {
        id: whole

        interval: 150
        onTriggered: Quickshell.execDetached(["sh", "-c", 'hyprctl eval "hl.config({ debug = { damage_tracking = 0 } })"; sleep 0.2; hyprctl eval "hl.config({ debug = { damage_tracking = 2 } })"'])
    }

    onStrengthChanged: soon.restart()

    Connections {
        target: Theme
        function onFrostedChanged(): void {
            soon.restart();
        }
    }
    Connections {
        target: Config.hyprland
        function onBlurChanged(): void {
            soon.restart();
        }
        function onOpacityChanged(): void {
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
