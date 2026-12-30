//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.modules.bar
import qs.modules.wallpaper

ShellRoot {
    Variants {
        id: screens

        model: Quickshell.screens

        Scope {
            id: perScreen

            required property ShellScreen modelData
            property alias bar: bar

            Wallpaper {
                screen: perScreen.modelData
            }
            Bar {
                id: bar

                screen: perScreen.modelData
            }
        }
    }

    // Opens a popup on the focused screen: qs -c green-hour ipc call bar toggle calendar
    IpcHandler {
        target: "bar"

        function toggle(name: string): void {
            const focused = screens.instances.find(s => s.modelData.name === Hyprland.focusedMonitor?.name);
            (focused ?? screens.instances[0]).bar.toggle(name);
        }
    }
}
