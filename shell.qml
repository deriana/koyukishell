//@ pragma UseQApplication
import QtQuick
import Quickshell
import qs.modules.bar
import qs.modules.wallpaper

ShellRoot {
    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen

            required property ShellScreen modelData

            Wallpaper {
                screen: perScreen.modelData
            }
            Bar {
                screen: perScreen.modelData
            }
        }
    }
}
