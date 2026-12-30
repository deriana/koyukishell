pragma Singleton

import Quickshell
import Quickshell.Hyprland

// The large panels. One is open at a time, on the screen that had focus.
Singleton {
    id: root

    property string open: ""
    property ShellScreen screen: Quickshell.screens[0] ?? null

    function show(name: string): void {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        open = name;
    }

    function close(): void {
        open = "";
    }

    function toggle(name: string): void {
        if (open === name)
            close();
        else
            show(name);
    }
}
