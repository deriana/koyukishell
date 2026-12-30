pragma Singleton

import Quickshell
import Quickshell.Hyprland
import qs.config

Singleton {
    id: root

    readonly property int active: Hyprland.focusedWorkspace?.id ?? 1
    // The first few, then any others in use. Without showEmpty, only those in use.
    readonly property list<int> shown: {
        const used = Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0);
        const last = Math.max(Config.workspaces.count, active, ...used);
        return Array.from({ length: last }, (_, i) => i + 1).filter(id => id === active || Config.workspaces.showEmpty && id <= Config.workspaces.count || windowsOn(id).length > 0);
    }

    function windowsOn(id: int): list<var> {
        return Hyprland.toplevels.values.filter(w => w.workspace?.id === id);
    }

    function go(id: int): void {
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = ${id} })` : `workspace ${id}`);
    }

    // Leaves the view where it is.
    function moveWindow(address: string, id: int): void {
        const target = `address:0x${address}`;
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.window.move({ workspace = ${id}, follow = false, window = "${target}" })` : `movetoworkspacesilent ${id},${target}`);
    }

    function focusWindow(address: string): void {
        const target = `address:0x${address}`;
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ window = "${target}" })` : `focuswindow ${target}`);
    }
}
