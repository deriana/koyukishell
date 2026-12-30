pragma Singleton

import QtQuick
import Quickshell

Singleton {
    // In a Hyprland inside another one, lifting the fingers off a touchpad arrives as one
    // more step, always this one, downwards. It threw every list back on the way up.
    readonly property bool nested: Quickshell.env("KOYUKI_DESKTOP") !== "1"

    function lifted(step: point): bool {
        return nested && (step.y === -180 || step.x === -180);
    }
}
