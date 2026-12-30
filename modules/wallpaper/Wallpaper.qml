import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

PanelWindow {
    id: root

    // Two pictures take turns: the new one loads out of sight, then fades over.
    readonly property string wanted: Wallpapers.source
    property bool upperShown: false
    // A full screen window hides this one, and only here.
    readonly property bool covered: Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false

    function turn(): void {
        const next = upperShown ? lower : upper;
        if (next.source.toString() === wanted && next.status === Image.Ready)
            upperShown = !upperShown;
        else
            next.source = wanted;
    }

    WlrLayershell.namespace: "koyuki-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    color: Theme.base
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onWantedChanged: turn()
    Component.onCompleted: lower.source = wanted

    component Picture: Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        // The design keeps the top of this tall picture in view.
        verticalAlignment: source.toString().endsWith("/stairs.png") ? Image.AlignTop : Image.AlignVCenter
        sourceSize.width: root.width * root.devicePixelRatio
        asynchronous: true
        cache: false
    }

    Picture {
        id: lower

        onStatusChanged: if (status === Image.Ready && root.upperShown && source.toString() === root.wanted)
            root.upperShown = false
    }
    Picture {
        id: upper

        opacity: root.upperShown ? 1 : 0
        onStatusChanged: if (status === Image.Ready && !root.upperShown && source.toString() === root.wanted)
            root.upperShown = true

        Behavior on opacity {
            NumberAnimation {
                duration: 420
                easing.type: Easing.InOutQuad
            }
        }
    }

    MovingPicture {
        anchors.fill: parent
        source: Wallpapers.video
        playing: Wallpapers.awake && !root.covered && !Lock.locked
    }

    Loader {
        anchors.fill: parent
        active: Config.home.clock
        sourceComponent: HomeClock {}
    }
}
