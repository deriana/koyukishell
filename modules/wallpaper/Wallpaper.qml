import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

PanelWindow {
    id: root

    readonly property string choice: Config.theme.wallpaper
    readonly property var files: ({
            "stairs": "stairs.png",
            "torii-lake": "torii-lake.webp",
            "sea-at-dusk": "sea-at-dusk.webp",
            "autumn-field": "autumn-field.webp"
        })

    WlrLayershell.namespace: "green-hour-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    color: Theme.base
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Image {
        anchors.fill: parent
        source: root.files[root.choice] ? Qt.resolvedUrl("../../assets/wallpapers/" + root.files[root.choice]) : "file://" + root.choice
        fillMode: Image.PreserveAspectCrop
        // The design keeps the top of this tall picture in view.
        verticalAlignment: root.choice === "stairs" ? Image.AlignTop : Image.AlignVCenter
        sourceSize.width: root.width * root.devicePixelRatio
        asynchronous: true
    }
}
