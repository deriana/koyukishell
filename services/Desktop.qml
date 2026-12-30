pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// The part of Hyprland's own look and keys that belongs to this shell.
Singleton {
    id: root

    // Started by bin/koyuki, as the shell of the whole desktop.
    readonly property bool whole: Quickshell.env("KOYUKI_DESKTOP") === "1"

    // Only here so that the shell starts it.
    function begin(): void {
        paint.restart();
    }

    // Hyprland wants rgba(rrggbbaa).
    function hex(colour: color): string {
        const two = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return `rgba(${two(colour.r)}${two(colour.g)}${two(colour.b)}${two(colour.a)})`;
    }

    Connections {
        target: Theme
        function onPaletteChanged(): void {
            paint.restart();
        }
    }
    // Reading its config anew brings back the everyday keys.
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "configreloaded")
                return;
            if (root.whole)
                Quickshell.execDetached(["hyprctl", "eval", `dofile("${Quickshell.shellPath("hypr/desktop.lua")}")`]);
            paint.restart();
        }
    }
    Timer {
        id: paint

        interval: 250
        onTriggered: Quickshell.execDetached(["hyprctl", "eval", `hl.config({ general = { col = { active_border = "${root.hex(Theme.palette.accent)}", inactive_border = "${root.hex(Theme.palette.edge)}" } } })`])
    }
}
