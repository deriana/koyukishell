import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.modules.bar.popups

PanelWindow {
    id: root

    readonly property string position: ["bottom", "left", "right"].includes(Config.bar.position) ? Config.bar.position : "top"
    readonly property bool vertical: position === "left" || position === "right"
    readonly property int thickness: Theme.px(vertical ? 38 : 30)
    readonly property int margin: Theme.px(11)

    WlrLayershell.namespace: "green-hour-bar"
    color: "transparent"
    implicitWidth: thickness + margin
    implicitHeight: thickness + margin
    exclusiveZone: thickness + margin
    anchors {
        top: root.position !== "bottom"
        bottom: root.position !== "top"
        left: root.position !== "right"
        right: root.position !== "left"
    }

    // Only the pills take clicks; the space between them belongs to what is below.
    mask: Region {
        item: start

        Region {
            item: middle
        }
        Region {
            item: end
        }
    }

    Item {
        id: lane

        x: root.vertical ? (root.position === "left" ? root.margin : 0) : Theme.px(20)
        y: root.vertical ? Theme.px(20) : (root.position === "top" ? root.margin : 0)
        width: root.vertical ? root.thickness : root.width - Theme.px(40)
        height: root.vertical ? root.height - Theme.px(40) : root.thickness

        StartPill {
            id: start

            vertical: root.vertical
        }

        MiddlePill {
            id: middle

            vertical: root.vertical
            x: root.vertical ? 0 : Math.round((lane.width - width) / 2)
            y: root.vertical ? Math.round((lane.height - height) / 2) : 0
        }

        EndPill {
            id: end

            vertical: root.vertical
            x: root.vertical ? 0 : lane.width - width
            y: root.vertical ? lane.height - height : 0
        }
    }

    WorkspacePopup {
        pill: start
        position: root.position
    }
}
