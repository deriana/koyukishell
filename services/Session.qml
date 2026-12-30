pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Power actions. In the nested test window only "log out" is real, and it ends
// just that window; the rest would hit the whole computer, so they do nothing.
Singleton {
    id: root

    readonly property bool nested: Hyprland.monitors.values.some(m => /^WAYLAND-/.test(m.name))

    function run(command: list<string>): void {
        if (nested)
            console.info("Test session, not running:", command.join(" "));
        else
            Quickshell.execDetached(command);
    }

    function lock(): void {
        run(["loginctl", "lock-session"]);
    }

    function sleep(): void {
        run(["systemctl", "suspend"]);
    }

    function restart(): void {
        run(["systemctl", "reboot"]);
    }

    function shutDown(): void {
        run(["systemctl", "poweroff"]);
    }

    function logOut(): void {
        Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.exit()" : "exit");
    }
}
